class_name SettlementCity
extends RefCounted
## The plan of a settlement above the hamlet: villages of the Chronicle's plan, towns, cities, capitals
## (docs/slice/b1/SETTLEMENTS.md section 21). SettlementPlanner.plan_one hands over here when the place's tier has rules in
## `data/world/settlement_rules.json` "tiers"; hamlets keep their own path.
##
## In order (pure: the design, the data and RealmRng; only + - * / sqrt floor, so Linux and Windows agree):
##   1 outline    a star-shaped outline round the centre whose area holds the homes (tiers.lot_m2 a building), drawn by the
##                layout's style (rules "styles": noise, aspect along the main road), cut back at rivers and at the map's rim;
##   2 mains      the real roads through it, and streets of its own where the roads leave more than half of it unserved;
##   3 grounds    the square, then the compounds (rules "compounds": a castle ward with its own wall, a palace court, a temple
##                close, a cloister, small well yards), each on its district's ground with a lane round it;
##   4 streets    blocks: the ground between the mains is cut again and again (organic, compact, huddled, terraced), or laid
##                as a lattice (grid), or as rings and spokes (radial, rings); every cut is a street, wide first, alleys last;
##   5 plots      the works in their districts, then homes along both sides of every street from the heart outward,
##                wall to wall in the middle and apart at the edge; what is left goes outside the gates along the roads;
##   6 wall       a polygon round what was built (never a rectangle, never on the grid): a gatehouse square to every main
##                street, a tower at every turn, runs stretched to meet; a second, older ring where the plan says so;
##   7 history    the old core in its first looks, the boom quarter in newer ones, the sacked quarter rebuilt, with a few
##                shells still black; fields, a mill and the gallows outside.

const GREAT_SHARE := 0.6               # a realm with so many of the places the largest one has is a great realm,
const GREAT_HOUSES := [222, 258]       # ... and its capital has so many houses, its works among them
const EDGE_T := 0.74                   # so far out of its middle (of 1.0) a town is low and has its gardens
const WALL_STEP := 0.75               # m, from one piece of a wall to the next (SettlementAudit takes 0.8 as a fault)
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")
const _HamletTheme := preload("res://world/hamlet/hamlet_theme.gd")
const CELL := 16.0

static var tool_no_verge := false      # for the test that plants the fault: hamlets' houses close to the lane, whatever way it runs

enum { C_OUT = 61, C_CUT, C_MAIN, C_PLACE, C_HOME, C_LOOK, C_WALL, C_FIELD }


## One town's working state over SettlementPlanner._Ctx: spatial hashes for streets and for what is taken.
class Ground:
	extends RefCounted
	var cx: SettlementPlanner._Ctx
	var c := Vector2.ZERO
	var dirs: Array[Vector2] = []           # the outline's 24 directions
	var out_r := PackedFloat64Array()        # and its radius in each
	var segs: Array = []                     # [a, b, half width, street index]
	var seg_cells := {}
	var taken_cells := {}
	var taken: Array[Rect2] = []
	var owner := PackedStringArray()         # whose each is: a row of houses' ("street/side"), or nobody's in particular
	var taker := ""
	var lie := {}                            # what the ground offers a village (VillageShape.lie), with keep_at where its keep goes

	func radius_at(p: Vector2) -> float:
		# The outline's radius in p's direction, between the two nearest of its directions.
		var v := p - c
		var l := v.length()
		if l < 0.01:
			return out_r[0]
		v /= l
		var b1 := -2.0
		var b2 := -2.0
		var i1 := 0
		var i2 := 0
		for i in dirs.size():
			var d := dirs[i].dot(v)
			if d > b1:
				b2 = b1
				i2 = i1
				b1 = d
				i1 = i
			elif d > b2:
				b2 = d
				i2 = i
		var w1 := sqrt(maxf(1.0 - b2, 0.0))
		var w2 := sqrt(maxf(1.0 - b1, 0.0))
		return (out_r[i1] * w1 + out_r[i2] * w2) / maxf(w1 + w2, 0.0001)

	## The outline goes out as far as `m` metres past the rectangle, in the directions it lies in.
	func take_in(rc: Rect2, m: float) -> void:
		for k in 25:
			var q := rc.position + Vector2(rc.size.x * float(k % 5) / 4.0, rc.size.y * floorf(float(k) / 5.0) / 4.0)
			var v := q - c
			for i in dirs.size():
				if dirs[i].dot(v.normalized()) > 0.93:
					out_r[i] = maxf(out_r[i], v.length() + m)

	func inside(p: Vector2, m := 0.0) -> bool:
		return p.distance_to(c) <= radius_at(p) - m

	func inside_rect(rc: Rect2, m := 0.0) -> bool:
		return inside(rc.position, m) and inside(rc.end, m) and inside(Vector2(rc.position.x, rc.end.y), m) and inside(Vector2(rc.end.x, rc.position.y), m)

	func add_seg(a: Vector2, b: Vector2, hw: float, si: int) -> void:
		var id := segs.size()
		segs.append([a, b, hw, si])
		var g := hw + 1.0
		for i in range(int(floor((minf(a.x, b.x) - g) / CELL)), int(floor((maxf(a.x, b.x) + g) / CELL)) + 1):
			for j in range(int(floor((minf(a.y, b.y) - g) / CELL)), int(floor((maxf(a.y, b.y) + g) / CELL)) + 1):
				var k := Vector2i(i, j)
				if not seg_cells.has(k):
					seg_cells[k] = []
				(seg_cells[k] as Array).append(id)

	func add_street(st: Dictionary, si: int) -> void:
		var pts: PackedVector2Array = st["points"]
		for i in range(1, pts.size()):
			add_seg(pts[i - 1], pts[i], float(st["half_width"]), si)

	## Is a street within `m` of the rectangle?
	func street_hit(rc: Rect2, m: float) -> bool:
		var g := rc.grow(m + 4.0)
		var seen := {}
		for i in range(int(floor(g.position.x / CELL)), int(floor(g.end.x / CELL)) + 1):
			for j in range(int(floor(g.position.y / CELL)), int(floor(g.end.y / CELL)) + 1):
				for id: int in seg_cells.get(Vector2i(i, j), []):
					if seen.has(id):
						continue
					seen[id] = true
					var s: Array = segs[id]
					# the region's own roads and the mains keep a verge
					if SettlementCity.rect_seg_dist(rc, s[0], s[1]) < float(s[2]) + (m if int(s[3]) >= 0 or cx.rows else maxf(m, 0.7)):
						return true
		return false

	## The same for a turned house, measured in its own frame: how near its walls come, not the boxes round them.
	func street_hit_turned(pos: Vector2, dir: Vector2, hl: Vector2, m: float) -> bool:
		var x := Vector2(dir.y, -dir.x)
		var r := hl.length() + m + 4.0
		var own := Rect2(-hl, hl * 2.0)
		var seen := {}
		for i in range(int(floor((pos.x - r) / CELL)), int(floor((pos.x + r) / CELL)) + 1):
			for j in range(int(floor((pos.y - r) / CELL)), int(floor((pos.y + r) / CELL)) + 1):
				for id: int in seg_cells.get(Vector2i(i, j), []):
					if seen.has(id):
						continue
					seen[id] = true
					var a: Vector2 = segs[id][0] - pos
					var b: Vector2 = segs[id][1] - pos
					if SettlementCity.rect_seg_dist(own, Vector2(a.dot(x), a.dot(dir)), Vector2(b.dot(x), b.dot(dir))) < float(segs[id][2]) + m:
						return true
		return false

	## Is one of the region's roads (or a main street) within `m` of the point?
	func road_near(p: Vector2, m: float) -> bool:
		for i in range(int(floor((p.x - m) / CELL)), int(floor((p.x + m) / CELL)) + 1):
			for j in range(int(floor((p.y - m) / CELL)), int(floor((p.y + m) / CELL)) + 1):
				for id: int in seg_cells.get(Vector2i(i, j), []):
					if int(segs[id][3]) < 0 and SettlementPlanner.seg_dist(p, segs[id][0], segs[id][1]) < float(segs[id][2]) + m:
						return true
		return false

	func region_road_near(p: Vector2, m: float) -> bool:
		for i in range(int(floor((p.x - m) / CELL)), int(floor((p.x + m) / CELL)) + 1):
			for j in range(int(floor((p.y - m) / CELL)), int(floor((p.y + m) / CELL)) + 1):
				for id: int in seg_cells.get(Vector2i(i, j), []):
					if int(segs[id][3]) == -1 and SettlementPlanner.seg_dist(p, segs[id][0], segs[id][1]) < float(segs[id][2]) + m:
						return true
		return false

	func take_all(rcs: Array[Rect2]) -> void:
		for rc in rcs:
			take(rc)

	## Free ground? A house of a row may touch its row (`row`): those are measured house against house (Build.fits).
	func all_free(rcs: Array[Rect2], row := "") -> bool:
		for rc in rcs:
			if not is_free(rc, row):
				return false
		return true

	func take(rc: Rect2) -> void:
		var id := taken.size()
		taken.append(rc)
		owner.append(taker)
		cx.occupied.append(rc)
		for i in range(int(floor(rc.position.x / CELL)), int(floor(rc.end.x / CELL)) + 1):
			for j in range(int(floor(rc.position.y / CELL)), int(floor(rc.end.y / CELL)) + 1):
				var k := Vector2i(i, j)
				if not taken_cells.has(k):
					taken_cells[k] = []
				(taken_cells[k] as Array).append(id)

	func is_free(rc: Rect2, row := "") -> bool:
		for i in range(int(floor(rc.position.x / CELL)), int(floor(rc.end.x / CELL)) + 1):
			for j in range(int(floor(rc.position.y / CELL)), int(floor(rc.end.y / CELL)) + 1):
				for id: int in taken_cells.get(Vector2i(i, j), []):
					if taken[id].intersects(rc) and (row == "" or owner[id] != row):
						return false
		return true


# ------------------------------------------------------------------ geometry

## The ground under a turned rectangle (centre, half sizes in its own frame, the way its front looks) as a few upright
## rectangles, `grow` metres larger all round.
static func foot_rects(pos: Vector2, half: Vector2, dir: Vector2, grow := 0.0) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var h := half + Vector2(grow, grow)
	if maxf(absf(dir.x), absf(dir.y)) > 0.999:
		var ah := h if absf(dir.y) > 0.5 else Vector2(h.y, h.x)
		out.append(Rect2(pos - ah, ah * 2.0))
		return out
	var x := Vector2(dir.y, -dir.x)
	var nx := maxi(2, int(ceil(h.x / 1.1)))
	var ny := maxi(2, int(ceil(h.y / 1.1)))
	var cell := Vector2(h.x / float(nx), h.y / float(ny))
	var bb := Vector2(absf(x.x) * cell.x + absf(dir.x) * cell.y, absf(x.y) * cell.x + absf(dir.y) * cell.y)
	for i in nx:
		for j in ny:
			if i > 0 and i < nx - 1 and j > 0 and j < ny - 1:
				continue                                    # the rim is enough: nothing else is smaller than the middle
			var c := pos + x * (float(2 * i + 1) - float(nx)) * cell.x + dir * (float(2 * j + 1) - float(ny)) * cell.y
			out.append(Rect2(c - bb, bb * 2.0))
	return out


static func foot_of(b: Dictionary, grow := 0.0) -> Array[Rect2]:
	return foot_rects(b["pos"], SettlementPlanner.own_half(b), SettlementPlanner.in_world(b, Vector2(0, 1)), grow)


## Do two buildings stand on one another's ground (`apart` metres between them wanted)?
static func overlap(a: Dictionary, b: Dictionary, apart := 0.0) -> bool:
	if String(a.get("row", "")) != "" and a["row"] == b.get("row", ""):
		return crosses(a["pos"], a["dir"], a["wall_l"], b["pos"], b["dir"], b["wall_l"], minf(apart, 0.0) - 0.1)       # one row: wall to wall
	return crosses(a["pos"], SettlementPlanner.in_world(a, Vector2(0, 1)), SettlementPlanner.own_half(a),
			b["pos"], SettlementPlanner.in_world(b, Vector2(0, 1)), SettlementPlanner.own_half(b), apart)


## Do two turned rectangles (centre, the way the front looks, half sizes in their own frames) cross, grown by `apart`?
static func crosses(pa: Vector2, da: Vector2, ha: Vector2, pb: Vector2, db: Vector2, hb: Vector2, apart := 0.0) -> bool:
	var v := pb - pa
	for ax: Vector2 in [da, Vector2(da.y, -da.x), db, Vector2(db.y, -db.x)]:
		var ra := absf(da.dot(ax)) * ha.y + absf(da.cross(ax)) * ha.x
		var rb := absf(db.dot(ax)) * hb.y + absf(db.cross(ax)) * hb.x
		if absf(v.dot(ax)) >= ra + rb + apart:
			return false
	return true


static func rect_pt_dist(rc: Rect2, p: Vector2) -> float:
	var dx := maxf(maxf(rc.position.x - p.x, p.x - rc.end.x), 0.0)
	var dy := maxf(maxf(rc.position.y - p.y, p.y - rc.end.y), 0.0)
	return sqrt(dx * dx + dy * dy)


## Where the segment a-b lies inside `rc`: [t0, t1], or [] when it misses it.
static func seg_in_rect(rc: Rect2, a: Vector2, b: Vector2) -> Array:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for ax in 2:
		var lo := rc.position[ax]
		var hi := rc.end[ax]
		if absf(d[ax]) < 0.00001:
			if a[ax] < lo or a[ax] > hi:
				return []
			continue
		var u := (lo - a[ax]) / d[ax]
		var v := (hi - a[ax]) / d[ax]
		t0 = maxf(t0, minf(u, v))
		t1 = minf(t1, maxf(u, v))
	return [t0, t1] if t0 <= t1 else []


static func rect_seg_dist(rc: Rect2, a: Vector2, b: Vector2) -> float:
	if not seg_in_rect(rc, a, b).is_empty():
		return 0.0
	var best := minf(rect_pt_dist(rc, a), rect_pt_dist(rc, b))
	for q: Vector2 in [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y)]:
		best = minf(best, SettlementPlanner.seg_dist(q, a, b))
	return best


## The pieces of a polyline outside `rc`, each at least `min_m` long.
static func clip_out(pts: PackedVector2Array, rc: Rect2, min_m: float) -> Array:
	var out: Array = []
	var cur := PackedVector2Array([pts[0]]) if not rc.has_point(pts[0]) else PackedVector2Array()
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var h := seg_in_rect(rc, a, b)
		if h.is_empty():
			if cur.is_empty():
				cur.append(a)
			cur.append(b)
			continue
		if float(h[0]) > 0.0:
			if cur.is_empty():
				cur.append(a)
			cur.append(a.lerp(b, float(h[0])))
		if cur.size() >= 2 and SettlementPlanner.poly_len(cur) >= min_m:
			out.append(cur)
		cur = PackedVector2Array()
		if float(h[1]) < 1.0:
			cur = PackedVector2Array([a.lerp(b, float(h[1])), b])
	if cur.size() >= 2 and SettlementPlanner.poly_len(cur) >= min_m:
		out.append(cur)
	return out


static func poly_area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].x * p[(i + 1) % p.size()].y - p[(i + 1) % p.size()].x * p[i].y
	return absf(a) * 0.5


static func poly_mid(p: PackedVector2Array) -> Vector2:
	var m := Vector2.ZERO
	for q in p:
		m += q
	return m / float(maxi(p.size(), 1))


## `poly` cut by the line through `at` along `dir`: [one side, the other, the cut (2 points)], [] when it misses.
static func split_poly(poly: PackedVector2Array, at: Vector2, dir: Vector2) -> Array:
	var n := Vector2(-dir.y, dir.x)
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	var cut: Array[Vector2] = []
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var da := (a - at).dot(n)
		var db := (b - at).dot(n)
		if da >= 0.0:
			l.append(a)
		else:
			r.append(a)
		if (da >= 0.0) != (db >= 0.0):
			var x := a + (b - a) * (da / (da - db))
			l.append(x)
			r.append(x)
			cut.append(x)
	if cut.size() < 2 or l.size() < 3 or r.size() < 3:
		return []
	var e0 := cut[0]
	var e1 := cut[0]
	for q in cut:
		if (q - at).dot(dir) < (e0 - at).dot(dir):
			e0 = q
		if (q - at).dot(dir) > (e1 - at).dot(dir):
			e1 = q
	return [l, r, PackedVector2Array([e0, e1])]


## The 24 directions of a regular 24-gon (sqrt only).
static func round24() -> Array[Vector2]:
	var d := SettlementPlanner.dodecagon()
	var out: Array[Vector2] = []
	for i in 12:
		out.append(d[i])
		out.append((d[i] + d[(i + 1) % 12]).normalized())
	return out


# ------------------------------------------------------------------ 1 the outline

static func _wet(design: RegionDesign, p: Vector2, m: float, to_the_bank := false) -> bool:
	var e := design._query_river_info(p.x, p.y).x
	if to_the_bank and e < 12.0:                              # water_at answers for the river's banks as well, 12 m of them
		return e < m
	return design.water_at(p.x, p.y) > RegionDesign.NO_WATER or e < m


static func _by_river(design: RegionDesign, p: Vector2) -> bool:
	return design._query_river_info(p.x, p.y).x < 20.0


## Water a wall ends at: the river's, a lake's or a great water's. A pool or a mire is no end of a wall, it is built through it.
static func _open_water(design: RegionDesign, p: Vector2, m: float) -> bool:
	if design._query_river_info(p.x, p.y).x < m:
		return true
	if design.water_at(p.x, p.y) <= RegionDesign.NO_WATER:
		return false
	for l in range(0, design._lakes.size(), RegionDesign.LAKE_N):
		if p.distance_to(Vector2(design._lakes[l], design._lakes[l + 1])) < design._lakes[l + 2] * 1.3:
			return true
	return false


static func outline(g: Ground, style: Dictionary, area: float, first: Vector2, s: int, ent: int) -> void:
	var design := g.cx.design
	var gy := float(g.cx.hm["ground_y"])
	g.dirs = round24()
	var noise := float(style.get("noise", 0.12))
	var aspect := float(style.get("aspect", 1.0))
	var square := bool(style.get("square", false))
	var shape := PackedFloat64Array()
	var u := first
	if square or bool(style.get("snap_axis", false)):
		u = Vector2(1, 0) if absf(first.x) >= absf(first.y) else Vector2(0, 1)
	var v := Vector2(-u.y, u.x)
	var sq := sqrt(aspect)
	# Two or three broad lobes, not a jitter a direction: a town's outline swells along its roads.
	for i in 24:
		var d := g.dirs[i]
		var a := absf(d.dot(u)) / sq
		var b := absf(d.dot(v)) * sq
		var r := 1.0 / maxf(a, b) if square else 1.0 / sqrt(a * a + b * b)
		var n0 := RealmRng.draw_f01(s, ent, C_OUT, i / 4)
		var n1 := RealmRng.draw_f01(s, ent, C_OUT, (i / 4 + 1) % 6)
		var t := float(i % 4) / 4.0
		r *= 1.0 + noise * 2.0 * (lerpf(n0, n1, t) - 0.5)
		shape.append(r)
	# How far each direction may go: to the river's bank, to ground too far above or below, to the map's rim.
	var lim := PackedFloat64Array()
	var bank := bool(style.get("bank", false))               # a village on the water comes down to it
	var wet_m := 5.0 if bank else 13.0
	var climb := float(style.get("climb_m", 9.0))
	var pace := 2.0 if bank else 6.0
	for i2 in 24:
		var L := 24.0 if bank else 30.0
		while L < 260.0:
			var p := g.c + g.dirs[i2] * L
			if _wet(design, p, wet_m, bank) or absf(design.sample_height(p.x, p.y) - gy) > climb + L * 0.03 \
					or not RegionSites.pad_allowed(design, PackedFloat64Array([p.x, p.y, 14.0, gy, -1.0, 0.0, 0.0, 2.0])) or not g.is_free(Rect2(p - Vector2(3, 3), Vector2(6, 6))):
				break
			L += pace
		lim.append(L - pace)
	var k := sqrt(area / PI)
	g.out_r.resize(24)
	for _it in 5:
		var got := 0.0
		for i3 in 24:
			g.out_r[i3] = maxf(minf(shape[i3] * k, lim[i3]), 22.0)
		for i4 in 24:
			got += 0.5 * g.out_r[i4] * g.out_r[(i4 + 1) % 24] * 0.2588      # sin 15 degrees
		k *= sqrt(clampf(area / maxf(got, 1.0), 0.8, 1.5))
	if bank:
		var to_w := ((g.lie["water_at"] as Vector2) - g.c).normalized()
		for i5 in 24:
			if g.dirs[i5].dot(to_w) > 0.2 and lim[i5] < 96.0:
				g.out_r[i5] = maxf(lim[i5], 16.0)
			elif absf(g.dirs[i5].dot(to_w)) < 0.62:            # and lies along it, both ways, a row of houses deep
				g.out_r[i5] = maxf(g.out_r[i5], minf(lim[i5], 74.0))
	if g.lie.has("keep_at"):                                  # and the hill its keep stands on is its own ground
		var to_k: Vector2 = (g.lie["keep_at"] as Vector2) - g.c
		for i6 in 24:
			if g.dirs[i6].dot(to_k.normalized()) > 0.85:
				g.out_r[i6] = maxf(g.out_r[i6], minf(lim[i6], to_k.length() + 18.0))


static func _over_water(design: RegionDesign, a: Vector2, b: Vector2) -> bool:
	for i in range(1, 9):
		var p := a.lerp(b, float(i) / 8.0)
		if design._query_river_info(p.x, p.y).x < 1.0:
			return true
	return false


static func outline_poly(g: Ground) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 24:
		p.append(g.c + g.dirs[i] * g.out_r[i])
	return p


# ------------------------------------------------------------------ 2 the main streets

static func _lane(pts: PackedVector2Array, hw: float, level: int) -> Dictionary:
	return {"points": pts, "half_width": hw, "real": false, "ring": false, "lane": true, "from_m": 0.0, "level": level}


## The mains: the real roads up to the outline, and streets of the town's own wherever two mains stand more than
## `max_gap` apart (as a cosine). Returns [{points, half_width, real, dir, exit}], outward from the centre.
static func mains(g: Ground, style: Dictionary, tr: Dictionary, arms: Array, s: int, ent: int) -> Array:
	var out: Array = []
	for a: Dictionary in arms:
		var pts: PackedVector2Array = a["points"]
		var cut := PackedVector2Array([g.c])
		var acc := 0.0
		for i in range(1, pts.size()):
			var n := maxi(1, int(ceil(pts[i - 1].distance_to(pts[i]) / 2.0)))
			var done := false
			for q in range(1, n + 1):
				var p := pts[i - 1].lerp(pts[i], float(q) / float(n))
				if not g.inside(p) and acc > float(tr.get("road_m", 12.0)):
					cut.append(p)
					done = true
					break
				acc += pts[i - 1].distance_to(pts[i]) / float(n)
			if done:
				break
			cut.append(pts[i])
		if cut.size() < 2:
			continue
		var ex := cut[cut.size() - 1]
		out.append({"points": cut, "half_width": float(a["half_width"]), "real": true, "dir": (ex - g.c).normalized(), "exit": ex, "road": a["id"]})
	var want: Array[Vector2] = []
	var first := (out[0]["dir"] as Vector2) if not out.is_empty() else Vector2(1, 0)
	if bool(style.get("square", false)):
		var u := Vector2(1, 0) if absf(first.x) >= absf(first.y) else Vector2(0, 1)
		want = [u, -u, Vector2(-u.y, u.x), Vector2(u.y, -u.x)]
	elif float(style.get("aspect", 1.0)) > 1.6:
		want = [-first]
	else:
		var turn := (RealmRng.draw_f01(s, ent, C_MAIN, 1) - 0.5) * 0.7
		var side := Vector2(-first.y, first.x)
		want = [(-first + side * turn).normalized(), (side + first * turn).normalized(), (-side + first * turn * 0.6).normalized()]
		var most := int(style.get("mains", tr.get("mains", 4)))
		if most < 4:
			want.resize(maxi(most - 1, 0 if style.has("mains") else 1))
	if style.has("to"):                                       # one of its streets leads there: to the water, to the keep
		want.push_front(((g.lie["water_at" if String(style["to"]) == "water" else "keep_at"] as Vector2) - g.c).normalized())
	var k := 0
	for d: Vector2 in want:
		k += 1
		var covered := false
		for m: Dictionary in out:
			covered = covered or (m["dir"] as Vector2).dot(d) > 0.76
		if covered:
			continue
		var r := g.radius_at(g.c + d * 50.0)
		if r < 32.0:
			continue
		var nd := Vector2(-d.y, d.x)
		var bend := float(style.get("bend", 0.06)) * r * (RealmRng.draw_f01(s, ent, C_MAIN, 10 + k) - 0.5) * 2.0
		var pts2 := PackedVector2Array([g.c, g.c + d * r * 0.45 + nd * bend, g.c + d * r])
		out.append({"points": pts2, "half_width": float(tr.get("main_half_m", 2.4)), "real": false, "dir": d, "exit": g.c + d * r, "road": ""})
	return out


# ------------------------------------------------------------------ 4 the streets between

static func _dry_poly(design: RegionDesign, pts: PackedVector2Array, min_m: float) -> Array:
	var out: Array = []
	var cur := PackedVector2Array()
	for i in range(1, pts.size()):
		var runs := SettlementTown._dry_runs(design, pts[i - 1], pts[i], 2.0)
		for r: PackedVector2Array in runs:
			if cur.is_empty() or cur[cur.size() - 1].distance_to(r[0]) > 0.5:
				if cur.size() >= 2 and SettlementPlanner.poly_len(cur) >= min_m:
					out.append(cur)
				cur = PackedVector2Array([r[0]])
			cur.append(r[1])
	if cur.size() >= 2 and SettlementPlanner.poly_len(cur) >= min_m:
		out.append(cur)
	return out


static func block_streets(g: Ground, style: Dictionary, tr: Dictionary, ms: Array, first: Vector2, s: int, ent: int) -> Array:
	var out: Array = []
	var hws: Array = tr.get("street_half_m", [1.9, 1.6, 1.25])
	var narrow := float(style.get("narrow", 1.0))
	var hw_of := func(level: int) -> float: return maxf(float(hws[mini(level, hws.size() - 1)]) * narrow, 1.0)
	var area := float(tr.get("block_m2", 1500.0)) * float(style.get("block", 1.0))
	if style.get("streets") is Array:                        # a village's shape names its streets, one kind or more
		for kind: String in style["streets"]:
			if kind == "blocks":
				out.append_array(block_streets(g, style.merged({"streets": "blocks"}, true), tr, ms, first, s, ent))
			else:
				out.append_array(VillageShape.lanes(kind, g, style.merged({"first": first}), tr, g.lie, s, ent))
		return out
	match String(style.get("streets", "blocks")):
		"lattice":
			var u := Vector2(1, 0) if absf(first.x) >= absf(first.y) else Vector2(0, 1)
			var v := Vector2(-u.y, u.x)
			var wide := 0.0 if VillageShape.on(g.cx.r) else INF
			for r1 in g.out_r:
				wide += r1 / 24.0
			var bw := minf(sqrt(area / 1.35), wide * 0.55)       # a hamlet's blocks are small enough that it has a street beside its main one
			var steps := [bw * 1.35, bw]                # insulae, longer along the main street
			for ax in 2:
				var along := u if ax == 0 else v
				var across := v if ax == 0 else u
				var step := float(steps[1 - ax])
				var n := int(ceil(260.0 / step))
				for k in range(-n, n + 1):
					if k == 0:
						continue                          # the mains are the axes
					var a := g.c + across * float(k) * step
					var lo := INF
					var hi := -INF
					var t := -260.0
					while t <= 260.0:
						if g.inside(a + along * t, 3.0):
							lo = minf(lo, t)
							hi = maxf(hi, t)
						t += 3.0
					if hi - lo < step * 0.8:
						continue
					var lane := _lane(PackedVector2Array([a + along * lo, a + along * hi]), hw_of.call(0 if absi(k) % 2 == 0 else 1), 1 if absi(k) % 2 == 0 else 2)
					out.append(lane)
		"rings":
			var gap := float(style.get("ring_m", 34.0))
			var mean := 0.0
			for r0 in g.out_r:
				mean += r0 / 24.0
			var n_r := maxi(1, int(floor((mean - float(tr.get("square_m", 12.0))) / gap)))
			var prev := float(tr.get("square_m", 12.0)) / mean
			for ri in range(1, n_r + 1):
				var f := (float(tr.get("square_m", 12.0)) + gap * float(ri) - 6.0) / mean
				var pts := PackedVector2Array()
				for i in 25:
					pts.append(g.c + g.dirs[i % 24] * g.out_r[i % 24] * f)
				if f < 0.8:                          # the outermost ring would only shadow the wall
					var ring := _lane(pts, hw_of.call(0), 1)
					ring["ring_arc"] = true
					out.append(ring)
				# Cross ways to the next ring, more of them farther out, each set off from the last.
				var n_s := int(style.get("spokes", 6)) * ri
				var turn := int(RealmRng.draw_f01(s, ent, C_CUT, 40 + ri) * 24.0)
				for q in n_s:
					var di := (turn + int(floor(float(q) * 24.0 / float(n_s)))) % 24
					var d := g.dirs[di]
					if ms.any(func(m: Dictionary) -> bool: return (m["dir"] as Vector2).dot(d) > 1.0 - 0.02 * 34.0 / (gap * float(ri))):
						continue
					if RealmRng.draw_f01(s, ent, C_CUT, 60 + ri * 40 + q) < float(style.get("drop", 0.15)):
						continue
					out.append(_lane(PackedVector2Array([g.c + d * g.out_r[di] * prev, g.c + d * g.out_r[di] * minf(f, 0.97)]), hw_of.call(1), 2))
				prev = f
		_:
			# Sectors between the mains, then cuts across the longest way until a block is small enough.
			var poly := outline_poly(g)
			var parts: Array = [[poly, 0]]
			for m: Dictionary in ms:
				var nxt: Array = []
				var d: Vector2 = m["dir"]
				for pr: Array in parts:
					var sp := split_poly(pr[0], g.c, d)
					# the half line only: a part the other half crosses stays whole when a main does not leave it that way
					if sp.is_empty() or (poly_mid(sp[2]) - g.c).dot(d) < -0.5:
						nxt.append(pr)
					else:
						nxt.append([sp[0], 0])
						nxt.append([sp[1], 0])
				parts = nxt
			var jit := float(style.get("jitter", 0.25))
			var draw := 0
			while not parts.is_empty():
				var pt: Array = parts.pop_back()
				var pl: PackedVector2Array = pt[0]
				var lv := int(pt[1])
				var a2 := poly_area(pl)
				var mid := poly_mid(pl)
				# Blocks are smaller at the heart, larger at the rim.
				var t2 := clampf(mid.distance_to(g.c) / maxf(g.radius_at(mid), 1.0), 0.0, 1.0)
				var lim := area * lerpf(0.75, 1.3, t2)
				draw += 1
				if a2 < lim * (1.25 + 0.5 * RealmRng.draw_f01(s, ent, C_CUT, 1000 + draw)):
					continue
				# the longest extent of the part, over 12 directions
				var best := -1.0
				var ax2 := Vector2(1, 0)
				var bc := 0.0
				for dd in g.dirs.slice(0, 12):
					var lo2 := INF
					var hi2 := -INF
					for q2 in pl:
						lo2 = minf(lo2, (q2 - g.c).dot(dd))
						hi2 = maxf(hi2, (q2 - g.c).dot(dd))
					if hi2 - lo2 > best:
						best = hi2 - lo2
						ax2 = dd
						bc = (lo2 + hi2) * 0.5
				var pos := bc + best * float(style.get("off", 0.16)) * (RealmRng.draw_f01(s, ent, C_CUT, 3000 + draw) - 0.5) * 2.0
				var at := g.c + ax2 * pos + Vector2(-ax2.y, ax2.x) * (mid - g.c).dot(Vector2(-ax2.y, ax2.x))
				var cutd := Vector2(-ax2.y, ax2.x)
				if bool(style.get("contour", false)) and lv < 3:
					# along the slope: streets keep their height, short stairs climb between them
					var gx := g.cx.design.sample_height(at.x + 12.0, at.y) - g.cx.design.sample_height(at.x - 12.0, at.y)
					var gz := g.cx.design.sample_height(at.x, at.y + 12.0) - g.cx.design.sample_height(at.x, at.y - 12.0)
					if gx * gx + gz * gz > 0.6 and best < sqrt(a2) * 1.7:
						cutd = Vector2(-gz, gx).normalized()
				cutd = (cutd + Vector2(-cutd.y, cutd.x) * jit * (RealmRng.draw_f01(s, ent, C_CUT, 5000 + draw) - 0.5) * 2.0).normalized()
				var sp2 := split_poly(pl, at, cutd)
				if sp2.is_empty():
					continue
				var seg: PackedVector2Array = sp2[2]
				if seg[0].distance_to(seg[1]) < 14.0:
					continue
				var L := seg[0].distance_to(seg[1])
				if L > 40.0 and float(style.get("bend", 0.06)) > 0.0:
					# One bend: an old way never ran straight.
					var nn := Vector2(-cutd.y, cutd.x)
					var mp := seg[0].lerp(seg[1], 0.35 + 0.3 * RealmRng.draw_f01(s, ent, C_CUT, 7000 + draw)) + nn * L * float(style.get("bend", 0.06)) * (RealmRng.draw_f01(s, ent, C_CUT, 9000 + draw) - 0.5) * 1.4
					seg = PackedVector2Array([seg[0], mp, seg[1]])
				# From the end nearer the centre outward, so the houses fill from the heart.
				if seg[seg.size() - 1].distance_to(g.c) < seg[0].distance_to(g.c):
					seg.reverse()
				out.append(_lane(seg, hw_of.call(mini(lv, 2)), mini(lv + 1, 3)))
				parts.append([sp2[0], lv + 1])
				parts.append([sp2[1], lv + 1])
	return out


# ------------------------------------------------------------------ the whole plan

## A town's plan: {record, sites, town, target, built} as SettlementPlanner.plan_one returns. `cx` is the planner's
## context (occupied holds the sites already standing), `tr` the tier's rules, `plan` the Chronicle's ({} on a classic world).
static func plan(cx: SettlementPlanner._Ctx, pf: Dictionary, knobs: Dictionary, r: Dictionary, cplan: Dictionary, tier: String, tr: Dictionary) -> Dictionary:
	cx.lap("between places")
	var design := cx.design
	var hm := cx.hm
	var c: Vector2 = hm["pos"]
	var gy := float(hm["ground_y"])
	var wealth := int(pf["wealth"])
	var culture := String(pf["culture"])
	var cr := culture_rules(r, culture, tier)
	var s := cx.s
	var ent := cx.ent
	var sid := "settlement_%s" % String(hm["id"])
	var spread := clampf(float(knobs.get("rural_spread", 1.0)), 0.5, 2.0)
	var size_k := clampf(float(knobs.get("size", 1.0)), 0.5, 1.5)
	var trade: Dictionary = pf["trade_rec"]
	var plots: Dictionary = r["plots"]
	var lanes: Dictionary = r["lanes"]
	var is_town := not ["farmstead", "hamlet", "village"].has(tier)
	var small := ["farmstead", "hamlet"].has(tier)
	r = SettlementPlanner.with_footprints(r, _types_used(r, tr, cr))
	if is_town:
		# Within walls a building stands on its own body, not on a lot with a lawn round it (rules "bodies": half sizes as grown).
		var feet: Dictionary = (r["footprints"] as Dictionary).duplicate()
		for bt: String in r.get("bodies", {}):
			if feet.has(bt):
				feet[bt] = r["bodies"][bt]
		r = r.duplicate()
		r["footprints"] = feet
	var seat := SeatPlan.here(r, tier, culture, bool((pf.get("facts", {}) as Dictionary).get("seat", false)))            # cloud CT: a realm's seat has its people's own ground, not the common ward
	if seat == "great" and String((pf["hamlet"] as Dictionary).get("ruled_by", "")) == "governor":
		seat = "small"                         # a governor's court, in however large a city
	if seat == "small" and not is_town:
		r = SeatPlan.on_bodies(r, culture)
	cx.r = r
	cx.smooth = not small or not Quarter.rule(r, tier).is_empty()      # one ground, its own streets; a quarter follows its land whatever its size
	if not Quarter.rule(r, tier).is_empty():
		cx.land_m = Quarter.LAND_M
	cx.rows = is_town                          # houses wall to wall
	var g := Ground.new()
	g.cx = cx
	g.c = c
	for o0 in cx.occupied.duplicate():
		if o0.get_center().distance_to(c) < 330.0:
			g.take(o0)
	var b := Build.new()
	b.g = g
	b.r = r
	b.cr = cr
	b.tier_rules = tr
	b.sid = sid
	b.wealth = wealth
	b.lk = knobs.get("look", {})
	b.plots = plots
	b.style = {"culture": culture, "biome": String(hm.get("biome", "")), "wealth": wealth}
	if design.country_rev >= RegionSwitch.GROUNDED:
		b.style["eaves"] = 1
	if design.country_rev >= RegionSwitch.QUARTERED:
		b.style["grain"] = 1
	cx.lap("ready")
	# ---- what it holds: the plan's works, the trade's, a landmark, an inn; and its homes.
	var pwork: Array = SettlementPlanner.plan_work(cplan, r) if not cplan.is_empty() else []
	b.pwork = pwork
	var work: Array = _works(r, tr, cplan, pwork, pf, tier, wealth, s, ent)
	var hr: Array = SettlementPlanner.PLAN_HOMES.get(tier, [16, 34])
	var homes_n := SettlementPlanner.plan_homes(cplan) if not cplan.is_empty() else int(round((float(hr[0]) + float(hr[1])) * 0.5))
	if small and cplan.is_empty():
		# A classic world's hamlet: by its wealth (plots.count, its works among them) and its people.
		var counts: Array = plots["count"]
		homes_n = int(counts[mini(wealth, counts.size() - 1)])
		var pop := int(hm.get("population", 0))
		if pop > 0:
			homes_n = int(round(float(homes_n) * clampf(float(pop) / 100.0, 0.6, 1.4)))
		homes_n = maxi(homes_n - work.size(), 4)
	if seat == "great" and float(hm.get("realm_share", 0.0)) >= GREAT_SHARE:      # the capital of one of the great realms
		homes_n = maxi(homes_n, int(lerpf(float(GREAT_HOUSES[0]), float(GREAT_HOUSES[1]), clampf((float(hm["realm_share"]) - GREAT_SHARE) / (1.0 - GREAT_SHARE), 0.0, 1.0))) - work.size())
	homes_n = maxi(4 if small else 6, int(round(float(homes_n) * size_k)))
	var qr := Quarter.rule(r, tier)              # a place that is one quarter: few houses, all round one common thing
	var qk := {}
	if not qr.is_empty():
		var lie0 := VillageShape.lie(design, c)
		var wet_m := float(lie0["water"])
		qk = Quarter.hamlet_kind(r, pf, culture, lie0, s, ent)
		if String(qk.get("lives_by", "")) != "":      # its village does that already: it lives by what its own work is
			pf = Quarter.live_by(r, pf, String(qk["lives_by"]))
			trade = pf["trade_rec"]
		if tier == "village":
			qk = Quarter.village_kind(r, qr, qk, culture, s, ent)
			tr = tr.duplicate()
			tr["road_m"] = Quarter.CORE_ROAD_M         # its row stands along the road, which no outline cuts off
		var own := Quarter.houses(r, qr, qk, homes_n, pf, work, wet_m, s, ent)
		work = own["works"]
		homes_n = int(own["homes"])
	else:
		# What a people, a trade and a purse add takes the place of homes: no place grows by it (the owner, TOWNS_PLAN.md).
		homes_n = maxi(mini(homes_n, 4 if small else 6), homes_n - work.filter(func(x: Dictionary) -> bool: return bool(x.get("own", false))).size())
	var tqs: Array = []                          # a town of quarters (TownQuarters): which it has, and the houses they are not without
	if TownQuarters.on(design, r, tier):
		tqs = TownQuarters.pick(r, pf, tier, seat, culture, VillageShape.lie(design, c), TownQuarters.why(pf), homes_n + work.size(), s, ent)
		var more := TownQuarters.lacking(r, tqs, work)
		work.append_array(more)
		homes_n = maxi(homes_n - more.size(), homes_n / 2)
		tr = tr.duplicate()
		tr["compounds"] = (tr.get("compounds", []) as Array).filter(func(x: Variant) -> bool: return String(x) != "well_yard")      # every quarter has a well or a tree of its own
	var target := homes_n + work.size()
	cx.lap("what it holds")
	# ---- the layout and its style
	var cl: Dictionary = (SettlementPlanner.culture_rec(culture).get("settlement", {}) as Dictionary).get("layout", {})
	var town := SettlementTown.layout_of(r, cplan, cl, tier, s, ent)
	var style: Dictionary = (r.get("styles", {}) as Dictionary).get(String(town["net"]), {})
	var first := Vector2(1, 0)
	var arms := SettlementPlanner.road_arms(design, hm)
	if not arms.is_empty():
		first = (SettlementPlanner.poly_at(arms[0]["points"], 30.0)[0] - c).normalized()
	var reach_k := clampf(float(knobs.get("_town_reach_k", 1.0)), 1.0, 2.0)
	var sq: Array = tr.get("square", [12.0, 10.0])
	# ---- a village's shape: what its ground offers and its people like
	var sh := {}
	if tier == "village" and qr.is_empty():
		g.lie = VillageShape.lie(design, c)
		var shape := VillageShape.pick(r, cr, g.lie, String(hm.get("shape", pf.get("shape", ""))), s, ent)
		town["shape"] = shape
		sh = ((r.get("village_shapes", {}) as Dictionary).get("shapes", {}) as Dictionary).get(shape, {})
		if sh.has("style"):
			style = ((r.get("styles", {}) as Dictionary)["organic"] as Dictionary).merged(sh["style"], true)
		sq = sh.get("square", sq)
		if (style.get("streets") is Array) and (style["streets"] as Array).has("round"):
			style["round_m"] = VillageShape.ring_r(target)
		if sh.has("keep"):
			g.lie["keep_at"] = g.lie["knoll_at"] if String(sh["keep"]) == "knoll" else c - first * 62.0
			var keeps: Dictionary = r["village_shapes"]["keeps"]
			work.push_front({"type": String(keeps.get(culture, keeps["default"])), "role": "landmark"})
			target += 1
			tr = tr.duplicate()
			tr["compounds"] = (tr.get("compounds", []) as Array) + ["keep"]
	if small:
		var cr0 := float((r["centres"][String(pf["centre"])] as Dictionary).get("radius", 9.0))
		sq = [cr0, cr0 * 0.8]                      # its green, well or yard, as large as what stands on it
	var rank := "capital" if target >= TownQuarters.GREAT_N else tier      # no town of a country is planned as its capital: the great ones are known by their size
	if seat != "":
		tr = tr.duplicate()
		tr["compounds"] = (tr.get("compounds", []) as Array).filter(func(x: Variant) -> bool: return not ["castle", "palace_court"].has(String(x)))      # theme-lint: ok (ids of the rules)
	var comp: Array = [SeatPlan.compound(r, culture, work, seat == "small", not tqs.is_empty(), SeatPlan.tower_of(culture, rank) if design.country_rev >= RegionSwitch.TOWNED and not tqs.is_empty() else "")] if seat != "" else []
	comp.append_array(_compounds(r, tr, cplan, work, cr, tier, homes_n))
	TownQuarters.assign(tqs, work)
	if is_town and tqs.is_empty() and float((cr.get("gap_m", [0.4]) as Array)[0]) >= 1.0:
		tr = tr.duplicate()                        # a people whose houses stand apart
		tr["lot_m2"] = float(tr["lot_m2"]) * 1.5
		tr["block_m2"] = float(tr["block_m2"]) * 1.4
	if not tqs.is_empty():
		style = style.duplicate()                  # a town at a crossing of roads is long, one in a pass longer
		style["aspect"] = float((r["town_whys"].get(TownQuarters.why(pf), {}) as Dictionary).get("aspect", style.get("aspect", 1.0)))
	var area := float(target) * float(tr.get("lot_m2", 260.0)) * float(style.get("lot", 1.0)) * spread * spread * reach_k * reach_k + float(sq[0]) * float(sq[1]) * 4.0
	for cp: Dictionary in comp:
		var ch: Array = cp["rule"]["half"]
		var about := 9.0 if is_town and float(ch[0]) > 10.0 else 4.0          # its lane, and a row of houses between it and the next street
		area += (float(ch[0]) + about) * (float(ch[1]) + about) * (8.0 if String(cp["id"]) == SeatPlan.ID and tier != "capital" and tqs.is_empty() else 4.0)      # the ways that cross a small place leave little whole ground: it is as large as its seat needs
	area += TownQuarters.area(r, tqs)
	if style.has("round_m"):
		# what the ring cannot seat stands along short lanes that leave it like spokes, never in a row down the road
		var rest := maxi(target - int(TAU * float(style["round_m"]) / 10.5 * 0.8), 0)
		var spokes := clampi(int(ceil(float(rest) / 5.0)) - 1, 1, 4) if rest > 2 else 0
		var spoke_m := ceilf(float(rest) / float(spokes + 1) * 0.5) * 10.5 + 4.0 if rest > 0 else 0.0
		style["spokes"] = spokes
		var out_m := float(style["round_m"]) + 15.0 + spoke_m
		area = maxf(area, PI * out_m * out_m)
	cx.lap("shape")
	outline(g, style, area, first, s, ent)
	if not tqs.is_empty() and ["ford", "harbour"].has(TownQuarters.why(pf)):
		TownQuarters.to_water(g)
		if ((r["town_whys"][TownQuarters.why(pf)] as Dictionary).get("over", []) as Array).has(tier):
			TownQuarters.over_bridge(g, arms)
	var reach := 0.0
	for rr in g.out_r:
		reach += rr / 24.0
	var ms := mains(g, style, tr, arms, s, ent)
	if not qr.is_empty() and ms.any(func(m2: Dictionary) -> bool: return bool(m2["real"])):
		ms = ms.filter(func(m2: Dictionary) -> bool: return bool(m2["real"]))      # it has the roads that meet there and the lane round its green
	cx.lap("outline, mains")
	# ---- the region's roads near it (not only its own arms): nothing is built on them.
	for rd: Dictionary in design.plan.get("roads", []):
		var rp: PackedVector2Array = rd["points"]
		for i in range(1, rp.size()):
			if SettlementPlanner.seg_dist(c, rp[i - 1], rp[i]) < 300.0:
				g.add_seg(rp[i - 1], rp[i], float(rd["half_width"]), -1)
	# ---- the square
	var crot := SitePlan.quarter(first if String(sh.get("faces", "")) != "water" else (g.lie["water_at"] as Vector2) - c)
	var sqh := Vector2(float(sq[0]), float(sq[1])) if (crot & 1) == 0 else Vector2(float(sq[1]), float(sq[0]))
	var sq_rect := Rect2(c - sqh, sqh * 2.0)
	var cen: Dictionary = r["centres"][String(pf["centre"])]
	var sq_mat := String(cen.get("ground", "")) if small else String(sh.get("ground", cr.get("square_ground", cen.get("ground", ""))))
	if sq_mat == "" and is_town:
		sq_mat = "COBBLE"
	var cmat := int(F.Mat.get(sq_mat, -1)) if sq_mat != "" else -1
	var lev := minf(maxf(cx.level_r, 9.0), 12.0) if sh.has("square") else INF       # a long green follows the land, only its heart is level
	var place := {}                              # the space its houses leave (MarketPlace), in a country whose villages have shapes
	if r.has("squares") and not MarketPlace.tool_off:
		place = MarketPlace.space(g, tier, sh, r, ms, first, s, ent) if qr.is_empty() \
			else Quarter.lay(g, r, qr, tier, qk, homes_n + work.size(), work.map(func(w4: Dictionary) -> String: return String(w4["type"])), ms, first, s, ent, knobs.get("_not_lying", []))
		sq_rect = place["rect"]
		if not qk.is_empty():
			place["common"] = qk["common"]
			place["keep_off"] = Quarter.keep_off(design, hm, pf.get("kin_places", []))
			place["ground"] = qk["ground"]
			var mid4 := poly_mid(place["poly"])
			if mid4.distance_to(c) > cx.level_r + 5.0:      # past the level the plan keeps for it, it lies as the land there does
				gy = snappedf(design.sample_height(mid4.x, mid4.y), 0.25)
		MarketPlace.ground(b, place, tier, wealth, String(cr.get("square_ground", "")), gy, cr.get("paving", ["DIRT", "DIRT", "GRAVEL", "COBBLE"]))
		MarketPlace.take(g, place)
	else:
		SettlementPlanner._pad(cx, "c", PackedFloat64Array([c.x, c.y, 0.0, gy, float(cmat), minf(sqh.x, lev), minf(sqh.y, lev), 2.0]))
		g.take(sq_rect)
	if style.has("round_m"):                     # nobody builds on the green inside the ring
		var ri := float(style["round_m"])
		g.take(Rect2(c - Vector2(ri, ri) * 0.68, Vector2(ri, ri) * 1.36))
		g.take(Rect2(c - Vector2(ri * 0.9, ri * 0.36), Vector2(ri * 1.8, ri * 0.72)))
		g.take(Rect2(c - Vector2(ri * 0.36, ri * 0.9), Vector2(ri * 0.72, ri * 1.8)))
	cx.lap("square")
	# ---- streets: mains, the lane round the square, compounds with theirs, then the blocks'
	var streets: Array = []
	for m: Dictionary in ms:
		streets.append({"points": m["points"], "half_width": m["half_width"], "real": m["real"], "ring": false, "lane": not bool(m["real"]), "from_m": 0.0, "level": 0, "main": true, "dir": m["dir"], "exit": m["exit"]})
		if m["real"]:
			streets[streets.size() - 1]["road"] = m["road"]
	if not small:
		# A road of the region that only passes through is a main street too: paved, and houses front it.
		var had := ms.filter(func(m0: Dictionary) -> bool: return bool(m0["real"])).map(func(m1: Dictionary) -> String: return String(m1.get("road", "")))
		for prd: Dictionary in design.plan.get("roads", []):
			if had.has(String(prd["id"])) or SettlementPlanner.poly_dist(c, prd["points"]) > reach * 0.95:
				continue
			var inn := PackedVector2Array()
			var way: PackedVector2Array = prd["points"]
			for wp in SettlementPlanner.poly_steps(way, 4.0):
				if g.inside(wp, -6.0):
					inn.append(wp)
				elif not inn.is_empty():
					break
			if inn.size() > 5:
				streets.append({"points": inn, "half_width": float(prd["half_width"]), "real": true, "ring": false, "lane": false, "from_m": 0.0, "level": 0, "main": true, "road": String(prd["id"]), "passing": true})
	var districts := SettlementTown.districts(design, c, cplan, tier, tr, reach, arms, first, s, ent)
	town["districts"] = districts
	b.districts = districts
	b.pull = float(tr.get("market_pull", 1.4))
	var rim_hw := 1.75
	streets.append(_ring_street(sq_rect.grow(rim_hw), rim_hw, "square") if place.is_empty() else MarketPlace.lane(place))
	for own4: String in ["way", "row"]:              # a quarter's own: from the road's end to its ground, and up its hill
		if place.has(own4):
			streets.append(_lane(place[own4], MarketPlace.LANE_HALF, 1).merged({"whole": own4 == "way", "main": own4 == "way", "row": own4 == "row"}, true))
	for st0: Dictionary in streets:
		if bool(st0.get("main", false)):
			g.add_street(st0, -2)                # so a compound finds ground clear of the mains
	cx.lap("roads through")
	var placed: Array = []
	for cp2: Dictionary in comp:
		if design.country_rev >= RegionSwitch.TOWNED and not tqs.is_empty() and String(cp2["id"]) == SeatPlan.WARD:
			cp2["rule"] = SeatPlan.ward(r, cp2, SeatPlan.tower_of(culture, rank))
		var rule0: Dictionary = cp2["rule"]
		var mound := SeatPlan.mound_m(rule0, rank) if design.country_rev >= RegionSwitch.TOWNED and not tqs.is_empty() and [SeatPlan.ID, SeatPlan.WARD].has(String(cp2["id"])) else 0.0
		if mound > 0.0:
			cp2["rule"] = SeatPlan.with_room(rule0, mound)
		var at := _place_compound(g, cp2, districts, sq_rect, s, ent)
		for more: Variant in cp2["rule"].get("reliefs", []) if at.is_empty() else []:      # no realm is without its seat for a little slope: every yard is looked at then
			at = _place_compound(g, cp2, districts, sq_rect, s, ent, float(more), 2.0)
			if at.is_empty() and mound <= 0.0:         # then it stands at the edge, and a town's own ground and wall go out round it
				at = _place_compound(g, cp2, districts, sq_rect, s, ent, float(more), 3.0, true)
				if not at.is_empty() and is_town:
					g.take_in(at["rect"], 10.0)
			if not at.is_empty():
				break
		if mound > 0.0:
			if at.is_empty():                              # made ground evens out more of a slope than a yard may have
				at = _place_compound(g, cp2, districts, sq_rect, s, ent, float(rule0.get("relief_m", 2.5)) + mound, 2.0)
				if at.is_empty():                          # or it is a lower one: where the houses stand close it need not be looked for so far up
					mound *= MOUND_LESS
					cp2["rule"] = SeatPlan.with_room(rule0, mound)
					at = _place_compound(g, cp2, districts, sq_rect, s, ent, float(rule0.get("relief_m", 2.5)) + mound, 2.0)
				if at.is_empty():                          # or it stands at the edge, and the town's ground and wall go out round it
					at = _place_compound(g, cp2, districts, sq_rect, s, ent, float(rule0.get("relief_m", 2.5)) + mound, 3.0, true)
					if at.is_empty():                      # ... on a slope too: one side of it is higher then
						at = _place_compound(g, cp2, districts, sq_rect, s, ent, float(rule0.get("relief_m", 2.5)) + mound * 2.0, 3.0, true)
					if not at.is_empty():
						g.take_in(at["rect"], 10.0)
			cp2["rule"] = rule0
			if at.is_empty():                              # no room for it here: on the town's own level then
				cx.miss("mound")
				mound = 0.0
				for more2: Variant in rule0.get("reliefs", [rule0.get("relief_m", 2.5)]):
					at = _place_compound(g, cp2, districts, sq_rect, s, ent, float(more2), 2.0)
					if not at.is_empty():
						break
			else:
				var own_wh := SettlementPlanner._world_half(Vector2(float(rule0["half"][0]), float(rule0["half"][1])), int(at["rot"]))
				at["rect"] = Rect2((at["pos"] as Vector2) - own_wh, own_wh * 2.0)
		if at.is_empty():
			cx.miss("compound_" + String(cp2["id"]))
			for w0: Dictionary in cp2["uses"]:
				work.append(w0)
			continue
		cp2.merge(at)
		placed.append(cp2)
		if cx.smooth:
			var fy: Variant = cx.level((cp2["rect"] as Rect2).grow(1.0), float(cp2["rule"].get("relief_m", 2.5)))
			cp2["y"] = snappedf(cx.lay_y((cp2["rect"] as Rect2).get_center()), 0.25) if fy != null else 0.0
			if mound > 0.0:
				var foot := SeatPlan.foot_of(SeatPlan.mound(rule0, cp2["pos"], int(cp2["rot"]), 0.0, mound))
				var round_it := 0.0
				for f1 in foot:
					round_it += cx.lay_y(f1) / float(foot.size())
				var top := maxf(cx.lay_y(cp2["pos"]), round_it) + mound      # over what lies round it, also where it fills a hollow
				var short := mound * SeatPlan.MOUND_WAY
				var climb := SeatPlan.MOUND_RISE / SeatPlan.MOUND_WAY
				var longs: Array = []
				for w1: Array in SeatPlan.mound(rule0, cp2["pos"], int(cp2["rot"]), 0.0, mound)["ways"]:      # on a slope no higher over the foot of its ways than a horse climbs
					var long := short
					while long < short + SeatPlan.WAY_MORE:      # as long as there is room for it before the gate
						var on1 := (w1[0] as Vector2) + (w1[1] as Vector2) * (SeatPlan.WAY_FLAT + long + 1.0)
						var on_rc := Rect2(on1 - Vector2(3, 3), Vector2(6, 6))
						if not g.is_free(on_rc) or g.street_hit(on_rc, 0.5) or _open_water(design, on1, 5.0):
							break
						long += 1.0
					longs.append(long)
					top = minf(top, cx.lay_y((w1[0] as Vector2) + (w1[1] as Vector2) * (SeatPlan.WAY_FLAT + long)) + long * climb)
				cp2["y"] = snappedf(top, 0.25)
				cp2["mound"] = SeatPlan.mound(rule0, cp2["pos"], int(cp2["rot"]), float(cp2["y"]), mound)
				for w1b: Array in cp2["mound"]["ways"]:      # each way as long as its own foot asks
					w1b.append(clampf((float(cp2["y"]) - cx.lay_y((w1b[0] as Vector2) + (w1b[1] as Vector2) * (SeatPlan.WAY_FLAT + short))) / climb, short, longs.pop_front()))
				cp2["rank"] = rank
				cx.mounds.append(cp2["mound"])
			else:
				cx.flats.append([cp2["rect"], cp2["y"]])
			cx._lay.clear()
		for dw: Dictionary in districts:             # the quarter gathers round its own ground: the temple's round the close
			if (cp2["rule"].get("district", []) as Array).has(String(dw["id"])):
				dw["anchor"] = cp2["pos"]
				break
		if seat == "great" and String(cp2["id"]) == SeatPlan.ID:
			SeatPlan.gather(r, districts, design, cp2["pos"], minf(float(cp2["rule"]["half"][0]), float(cp2["rule"]["half"][1])), c, reach, first)
		var rc: Rect2 = cp2["rect"]
		if not tqs.is_empty() and cp2["rule"].has("ring"):      # the town's houses follow the line of its wall, not the box round it
			cp2["rim"] = TownQuarters.rim_of(cp2)
			MarketPlace.take(g, {"poly": cp2["rim"]})
			streets.append(TownQuarters.lane_round(cp2["rim"], String(cp2["id"])))
			if cp2.has("mound"):
				var way_up := TownQuarters.way_up(g, cp2)
				if not way_up.is_empty():
					streets.append(way_up)
					g.add_street(way_up, -2)
			continue
		g.take(rc)
		streets.append(_ring_street(rc.grow(1.5), 1.5, String(cp2["id"])))
	cx.lap("compounds' places")
	var links: Array = []
	if not tqs.is_empty():
		var laid := {"square": sq_rect}
		for cp5: Dictionary in placed:
			laid[String(cp5["id"])] = cp5["rect"]
		TownQuarters.lay(b, tqs, laid, districts, reach, arms, first, wealth, culture, tier, s, ent)
		var tw := TownQuarters.ways(b, tqs, sq_rect)
		streets.append_array(tw[0])
		links = tw[1]
		cx.lap("quarters' grounds")
	var cut_rects: Array[Rect2] = []
	if place.is_empty():
		cut_rects.append(sq_rect.grow(rim_hw))
	for cp3: Dictionary in placed:
		if not cp3.has("rim"):
			cut_rects.append((cp3["rect"] as Rect2).grow(1.5))
	var cut_yards := TownQuarters.rims(tqs)
	for cp6: Dictionary in placed:
		if cp6.has("rim"):
			cut_yards.append(TownQuarters.grown(cp6["rim"], 1.5))
	var lanes_new: Array = block_streets(g, style, tr, ms, first, s, ent) if qr.is_empty() and tqs.is_empty() else []
	lanes_new.append_array(links)
	for ln: Dictionary in lanes_new:
		var pcs: Array = [ln["points"]]
		for cr0 in cut_rects:
			var np: Array = []
			for pc0: PackedVector2Array in pcs:
				np.append_array(clip_out(pc0, cr0, 7.0))
			pcs = np
		for yard: PackedVector2Array in cut_yards:
			var np3: Array = []
			for pc3: PackedVector2Array in pcs:
				for bit3: PackedVector2Array in Geometry2D.clip_polyline_with_polygon(pc3, yard):
					if SettlementPlanner.poly_len(bit3) >= (2.0 if ln.has("leads") else 7.0):
						np3.append(bit3)
			pcs = np3
		if not place.is_empty():                 # a lane ends at the square, it does not cross it
			var np2: Array = []
			for pc2: PackedVector2Array in pcs:
				for bit: PackedVector2Array in Geometry2D.clip_polyline_with_polygon(pc2, place["poly"]):
					if SettlementPlanner.poly_len(bit) >= 7.0:
						np2.append(bit)
			pcs = np2
		for pc1: PackedVector2Array in pcs:
			for dp: PackedVector2Array in ([pc1] if String(ln.get("round", "")) == "bank" else _dry_poly(design, pc1, 3.0 if ln.has("leads") else 8.0)):      # the street on the bank was laid at its own distance from the water
				if _beside_road(g, dp) and not ln.has("leads"):
					continue
				var l2 := ln.duplicate()
				l2["points"] = dp
				streets.append(l2)
	for si in streets.size():
		g.add_street(streets[si], si)
	cx.streets = streets
	cx.lap("block streets")
	var pieces: Array = [] if not place.is_empty() else _square(b, cr, crot, sqh, gy, is_town, cen["pieces"] if small else sh.get("pieces", []))
	b.streets = streets
	b.space = place
	b.reach = maxf(reach, 1.0)
	b.close = not tqs.is_empty()
	cx.streets = streets
	# ---- compounds' own buildings
	for cp4: Dictionary in placed:
		b.compound(cp4)
	TownQuarters.jetties(b, tqs, gy)
	b.yards = TownQuarters.within(b, tqs)
	var old_line := PackedVector2Array()         # a great capital has two walls: the first round its heart, with the ways through it
	if target >= TownQuarters.GREAT_N and not tqs.is_empty():
		old_line = TownQuarters.old_line(b, tqs, placed, sq_rect, reach)
		if not old_line.is_empty() and design.country_rev >= RegionSwitch.TOWNED:
			# Beside each gate it turns square to the way through, off that line: this ground is kept free too, or houses stand in it and the wall has holes there.
			var of_type := String(cr.get("walls", "")) if String(cr.get("walls", "")) != "" else String((cplan.get("walls", {}) as Dictionary).get("type", ""))
			var turned: Array = ring_corners(g, old_line, (tr.get("walls", {}) as Dictionary).get(of_type, {}), ms)[0]
			TownQuarters.keep_line(g, PackedVector2Array(turned.map(func(co: Array) -> Vector2: return co[0])))
	# ---- the looks of the place, and its quarters by age
	b.setup_looks(pf, tr, cplan, s, ent)
	b.few = small
	var arrival := SettlementPlanner._arrival(design, hm, c, streets.filter(func(x: Dictionary) -> bool: return bool(x["real"])))
	cx.lap("compounds built")
	# ---- works first, each on its district's frontage
	var first_on: Array = tr.get("on_square", [])       # the halls and the inn choose their places on the square first
	if small or tier == "village":
		b.sight_from = arrival                     # what is worth the ride is seen from where the road comes in
	var in_order: Array = work.filter(func(x: Dictionary) -> bool: return first_on.has(String(x["type"])))
	in_order.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return first_on.find(String(x["type"])) < first_on.find(String(y["type"])))
	in_order.append_array(work.filter(func(x: Dictionary) -> bool: return not first_on.has(String(x["type"]))))
	var wet_works: Array = (pf["trade_rec"] as Dictionary).get("work_by_water", [])      # boats and nets choose before all others: by the water
	if (small or tier == "village") and not wet_works.is_empty():
		in_order = in_order.filter(func(x: Dictionary) -> bool: return wet_works.has(String(x["type"]))) \
			+ in_order.filter(func(x: Dictionary) -> bool: return not wet_works.has(String(x["type"])))
	var ringed := -1
	if not qr.is_empty():
		ringed = Quarter.build(b, place, qk, in_order, homes_n, trade, first, gy)
		homes_n = ringed                          # who finds no front on the green is not strung along the road
		in_order = in_order.filter(func(x: Dictionary) -> bool: return bool(x.get("out", false)) and String(x["role"]) != "work")
	for w: Dictionary in in_order:
		if (is_town or not place.is_empty()) and ringed < 0 and not first_on.has(String(w["type"])):
			ringed = b.fill_homes(mini(homes_n / 4, 16), trade, spread, "square")      # the market's own ring of fronts, before the workshops
		# What the place is known by stands on the road outside rather than nowhere.
		if not b.place_work(w, pf) and not (String(w["role"]) == "landmark" and VillageShape.on(r) and b.place_work(w, pf, true)):
			cx.miss("dropped_" + String(w["type"]))
	if not b.buildings.any(func(x: Dictionary) -> bool: return String(x["role"]) == "work"):
		# a place lives by its trade: its one workplace stands on the square, in the view or at the road outside rather than nowhere
		b.sight_to.clear()
		for w2: Dictionary in in_order:
			if String(w2["role"]) == "work" and b.place_work(w2, pf, true):
				break
	for fr0: Array in sh.get("front", []):         # its own front first: round the green, in the ring, along the water
		ringed = maxi(ringed, 0) + b.fill_homes(int(ceil(float(homes_n) * float(fr0[1]))), trade, spread, String(fr0[0]))
	if not tqs.is_empty():
		ringed = maxi(ringed, 0)
		ringed += TownQuarters.homes(b, tqs, maxi(homes_n - ringed, 0), trade, spread)
	cx.lap("works, first ring")
	# ---- homes, from the heart outward; a share is kept for the road outside the walls
	var wspec: Dictionary = cplan.get("walls", {}) if not cplan.is_empty() else ((r["tiers"] as Dictionary).get("classic_walls", {}) as Dictionary).get(tier, {})
	if String(cr.get("walls", "")) != "" and String(wspec.get("type", "none")) != "none":
		wspec = wspec.duplicate()
		wspec["type"] = String(cr["walls"])
	var rim_kind := TownQuarters.edge_kind(tier, seat, wealth, s, ent) if not tqs.is_empty() else "wall"
	if rim_kind != "wall":                         # a small town without a lord need not keep one up: TownQuarters.edge
		wspec = {}
	var walled: bool = qr.is_empty() and String(wspec.get("type", "none")) != "none" and not (tr.get("walls", {}) as Dictionary).get(String(wspec.get("type", "none")), {}).is_empty()
	var suburb := int(round(float(homes_n) * float(tr.get("suburb", 0.08)))) if walled else 0
	ringed = maxi(ringed, 0)
	var made := ringed + b.fill_homes(homes_n - suburb - ringed, trade, spread)
	if made * 4 < homes_n * 3 and not b.sight_to.is_empty():
		b.sight_to.clear()                        # a hamlet short of its homes builds in the view after all
		made += b.fill_homes(homes_n - suburb - made, trade, spread)
	while (small or not sh.is_empty()) and made < homes_n and not b.sight_to.is_empty():
		b.sight_to.pop_back()                     # one home short is in the view too, not down the road: the inn's first, the landmark's last
		made += b.fill_homes(homes_n - made, trade, spread)
	var paved := outline_poly(g)                 # as far as its own streets were drawn; past that the road is the region's still
	for _wider in 3:
		if not (small or not sh.is_empty()) or made >= homes_n:
			break
		# still one short: its ground reaches as much further out as that home needs, and it stands at a lane's end
		for i9 in g.out_r.size():
			g.out_r[i9] = float(g.out_r[i9]) * 1.12
		if not small:
			b.longer(1.12)
		made += b.fill_homes(homes_n - made, trade, minf(spread, 1.0))
	for _more in 3:
		if sh.is_empty() or made >= homes_n - 3 or not b.new_lane():
			break
		made += b.fill_homes(homes_n - made, trade, minf(spread, 1.0))
	# (a shaped village that has all but three of its homes is a village: the shape is worth more than the last cottage down the road)
	if made < homes_n and (small or not sh.is_empty() and made < homes_n - 3):
		# No room left in its own ground: the rest stand along the road in and out of it, as such places grow.
		b.wall_poly = outline_poly(g)
		b.suburbs(homes_n - made, ms, spread, 3.0)
		b.wall_poly = PackedVector2Array()        # it has no wall: that was only where the road leaves its ground
	cx.lap("homes")
	# ---- the wall
	var wall_recs: Array = []
	if walled:
		wall_recs = build_wall(b, wspec, tr, ms, s, ent)
		b.wall_recs = wall_recs
		if not old_line.is_empty():
			var wr1 := ((tr["walls"] as Dictionary)[String(wspec["type"])] as Dictionary).duplicate()
			wr1["segment_m"] = 4.0
			for w5: Dictionary in _ring_of(b, old_line, wr1, ms, 0.0, 700, 5000):
				w5["ring"] = 2
				w5["side"] = "ward"                    # (as a seat's own wall is told: no gate of the town, no edge of it)
				wall_recs.append(w5)
		b.suburbs(suburb, ms, spread)
	cx.lap("wall, suburbs")
	# ---- the streets that serve something are laid; the rest never were
	if walled:
		# A road's street runs on to its gate: where the ring stands farther out than the town's own ground, the road between is the town's.
		for st1: Dictionary in (b.streets if VillageShape.on(r) else []):
			if not bool(st1.get("main", false)) or not bool(st1["real"]) or bool(st1.get("passing", false)):
				continue
			for a1: Dictionary in arms:
				if String(a1["id"]) != String(st1.get("road", "")):
					continue
				var ap: PackedVector2Array = a1["points"]
				var have: PackedVector2Array = (st1["points"] as PackedVector2Array).duplicate()
				var end1 := have[have.size() - 1]
				var x1 := _crossing(b.wall_poly, ap)
				if x1.is_empty() or SettlementPlanner.poly_dist(end1, ap) > 1.0 or not Geometry2D.is_point_in_polygon(end1, b.wall_poly):
					continue
				var k1 := Build._along(ap, end1) + 2.0
				var to1 := Build._along(ap, x1[0]) + 3.0
				while k1 < to1:
					have.append(SettlementPlanner.poly_at(ap, k1)[0])
					k1 += 2.0
				st1["points"] = have
				break
		# The traveller arrives inside the gate of the road that brought them, on the main street, clear of the gatehouse.
		for wg: Dictionary in wall_recs:
			if bool(wg["gate"]) and String(wg["side"]) == "gate" and not arms.is_empty() and SettlementPlanner.poly_dist(wg["pos"], arms[0]["points"]) < 2.0:
				var way0: PackedVector2Array = arms[0]["points"]
				arrival = SettlementPlanner.poly_at(way0, maxf(Build._along(way0, wg["pos"]) - 11.0, 0.0))[0]
	if not small:
		b.own_ground = b.wall_poly if walled else paved
		# Every road of the region that comes onto the town's ground is given up to it (RegionDesign.give_ground): each has its street.
		var known := {}
		for ks: Dictionary in b.streets:
			if bool(ks["real"]) and not ks.has("suburb"):
				known[String(ks.get("road", ""))] = true
		for ar: Dictionary in ms:
			if bool(ar["real"]):
				known[String(ar.get("road", ""))] = true
		for rd3: Dictionary in design.plan.get("roads", []):
			if known.has(String(rd3["id"])):
				continue
			var on := false
			for rp3 in SettlementPlanner.poly_steps(rd3["points"], 3.0):
				on = Geometry2D.is_point_in_polygon(rp3, b.own_ground)
				if on:
					break
			if on:
				b.streets.append({"points": rd3["points"], "half_width": float(rd3["half_width"]), "real": true, "ring": false, "lane": false, "from_m": 0.0, "level": 0, "main": true, "road": String(rd3["id"]), "passing": true})
		var again: Array = []
		for ps: Dictionary in b.streets:                  # a road that passes through is the town's as far as its own ground goes
			if not bool(ps.get("passing", false)):
				continue
			for prd2: Dictionary in design.plan["roads"]:
				if String(prd2["id"]) != String(ps["road"]):
					continue
				var in2 := PackedVector2Array()
				for q2 in SettlementPlanner.poly_steps(prd2["points"], 2.0):
					if Geometry2D.is_point_in_polygon(q2, b.own_ground):
						in2.append(q2)
					elif in2.size() > 5:
						if design.country_rev < RegionSwitch.GROUNDED:
							break
						again.append([ps, in2])           # it cuts a corner of the town, goes out and comes in again: a street each time.
						in2 = PackedVector2Array()        # Only the first was laid, and past the second gate the road ended in grass between the houses
					elif design.country_rev >= RegionSwitch.GROUNDED:
						in2 = PackedVector2Array()
				if in2.size() > 5:
					again.append([ps, in2])
		var told := {}
		for run: Array in again:
			var of: Dictionary = run[0]
			if told.has(String(of["road"])):
				var was := b.streets.find(of)
				of = of.duplicate()
				b.streets.append(of)
				of["points"] = run[1]
				for hb: Dictionary in b.buildings:               # the houses along it front it, not the first stretch far off
					if int(hb["street"]) == was and SettlementPlanner.poly_dist(hb["door"], run[1]) < SettlementPlanner.poly_dist(hb["door"], b.streets[was]["points"]):
						hb["street"] = b.streets.size() - 1
			told[String(of["road"])] = true
			of["points"] = run[1]
	for ms2: Dictionary in b.streets:                    # main streets were drawn on to their gates: nothing is set down on those stretches
		if bool(ms2.get("main", false)):
			g.add_street(ms2, -2)
	cx.lap("own ground")
	if not place.is_empty():
		pieces = MarketPlace.furnish(b, place, tier, pf, cr, sh, wealth, gy)
	TownQuarters.furnish(b, tqs, pieces, gy)
	cx.lap("square furnished")
	b.trim_streets(ms)
	b.lay_streets(tr, lanes, wealth, cr, is_town)
	if not qr.is_empty():
		Quarter.worn(b, place, pieces)
	if not tqs.is_empty():
		b.drill(pieces)
	if walled:
		b.pockets()
	cx.lap("streets laid")
	if qr.is_empty():                            # (a quarter's fields are laid with its houses: Quarter.acres)
		b.outside(tr, trade, ms, s, ent, walled)
	b.lamps_on(plots, wealth)
	cx.lap("fields, lamps")
	var town_qs := TownQuarters.record(b, tqs, pf)      # (and every house learns its quarter)
	var town_edge := TownQuarters.edge(b, ms, rim_kind, tqs) if not tqs.is_empty() and not walled else {}
	var garden_line: PackedVector2Array = b.wall_poly if walled else town_edge.get("poly", b.wall_poly)      # no garden reaches over the town's edge
	var made_of := SettlementPlanner.finish_place(cx, pf, r, cplan, {"sid": sid, "tier": tier, "own_houses": PlaceWorks.on(r), "layout": town["layout"], "net": town["net"], "districts": districts,
		"walls": wall_recs, "town": true, "target": target, "wealth": wealth, "buildings": b.buildings, "pieces": pieces, "lamps": b.lamps,
		"fields": b.fields, "arrival": arrival, "compounds": placed.map(b.seat_row),
		"square": sq_rect, TownQuarters.KEY: town_qs, "yard": b.yard(pieces), "town_edge": town_edge, "gardens": TownQuarters.beds(b, TownQuarters.gardens(b, tqs, garden_line)) if not tqs.is_empty() else [], "own_ground": b.own_ground, "shape": String(town.get("shape", "")), "space": place,
		"quarters": [Quarter.record(b, place, pieces, qk, pf, qr)] if not qr.is_empty() else []})
	cx.lap("put into sites")
	return made_of


## Every structure type the town rules may raise (they need a footprint).
static func _types_used(r: Dictionary, tr: Dictionary, cr: Dictionary) -> Array:
	var out: Array = (r.get("crafts", []) as Array).duplicate()
	out.append_array(tr.get("classic_works", []))
	out.append_array(tr.get("tier_works", []))
	out.append_array(PlaceWorks.types(r))
	out.append_array(SeatPlan.types(r))
	for duty: Array in tr.get("duties", []):
		out.append(String(duty[0]))
	var rows: Array = (cr.get("homes", []) as Array).duplicate()
	rows.append_array((cr.get("district_homes", {}) as Dictionary).values())
	for row: Array in rows:
		for h: Array in row:
			out.append(String(h[0]))
	out.append_array(Quarter.types(r))
	out.append_array((cr.get("swap", {}) as Dictionary).values())
	out.append_array(((r.get("village_shapes", {}) as Dictionary).get("keeps", {}) as Dictionary).values())
	for cid: String in (r.get("compounds", {}) as Dictionary):
		if r["compounds"][cid] is Dictionary:
			for it: Array in (r["compounds"][cid] as Dictionary).get("items", []):
				out.append_array(String(it[0]).split("|"))
	return out


## The town rules of a culture (rules "town_cultures"): its own over "default".
## With a `tier`, "swap_from" {tier: {type: form}} too: the forms this people gives a type from that size on (a basilica, no village's court).
static func culture_rules(r: Dictionary, culture: String, tier := "") -> Dictionary:
	var tc: Dictionary = r.get("town_cultures", {})
	var out: Dictionary = (tc.get("default", {}) as Dictionary).duplicate(true)
	out.merge(tc.get(culture, {}) as Dictionary, true)
	for what: String in ["swap", "wall_swap", "district_homes"]:
		var order: Array = (r["tiers"] as Dictionary)["order"] if out.has(what + "_from") and tier != "" else []
		for t: String in order:
			if order.find(t) <= order.find(tier) and (out[what + "_from"] as Dictionary).has(t):
				out[what] = (out.get(what, {}) as Dictionary).merged(out[what + "_from"][t], true)
	return out


static func _ring_street(rc: Rect2, hw: float, what: String) -> Dictionary:
	var pts := PackedVector2Array([rc.position, Vector2(rc.end.x, rc.position.y), rc.end, Vector2(rc.position.x, rc.end.y), rc.position])
	var st := _lane(pts, hw, 1)
	st["ring_arc"] = true
	st["round"] = what
	return st


## A lane that runs beside a real road for most of its way is left to the road.
static func _beside_road(g: Ground, pts: PackedVector2Array) -> bool:
	var L := SettlementPlanner.poly_len(pts)
	var near := 0
	var n := 0
	var k := 1.0
	while k < L:
		var p: Vector2 = SettlementPlanner.poly_at(pts, k)[0]
		n += 1
		if g.road_near(p, 8.0):
			near += 1
		k += 4.0
	return n > 0 and near * 10 > n * 6


## The works of a place, most important first: [{type, role, since?, fate?, near}].
static func _works(r: Dictionary, tr: Dictionary, cplan: Dictionary, pwork: Array, pf: Dictionary, tier: String, wealth: int, s: int, ent: int) -> Array:
	var out: Array = []
	var fps: Dictionary = r["footprints"]
	var trade: Dictionary = pf["trade_rec"]
	var lodging := _HamletTheme.settlement_lodging_type()
	var lodging_kinds := _HamletTheme.settlement_types("lodging_kinds")
	var lm := String(pf.get("landmark", ""))
	if lm != "":
		out.append({"type": lm, "role": "landmark"})
	var has := {lm: true}
	var cross_out := SettlementPlanner.plan_has_market(cplan) and String(pf["centre"]) == "market"
	var list: Array = pwork.duplicate()
	var own: Array = tr.get("classic_works", []) if cplan.is_empty() else tr.get("tier_works", [])
	for t: Variant in own:
		# "everything at city tier" of a capital's plan names no types: the tier's own list, less what the plan has
		if list.filter(func(x: Dictionary) -> bool: return String(x["type"]) == String(t)).size() < own.count(t):
			list.append({"type": String(t)})
	for w: Dictionary in list:
		var t2 := String(w["type"])
		if t2 == "market_cross" and cross_out:
			cross_out = false                    # the square's own cross is it
			continue
		if not fps.has(t2):
			continue
		has[t2] = true
		var row := w.duplicate()
		row["role"] = "inn" if (t2 == lodging or lodging_kinds.has(t2)) else "work"   # theme-lint: ok (the building role every planner writes)
		out.append(row)
	if lodging != "" and not has.has(lodging) and not out.any(func(x: Dictionary) -> bool: return x["role"] == "inn"):   # theme-lint: ok (the building role every planner writes)
		out.insert(mini(1, out.size()), {"type": lodging, "role": "inn"})   # theme-lint: ok (the building role every planner writes)
	for t3: Variant in trade.get("work", []):
		if not has.has(String(t3)) and String(t3) != lodging:
			has[String(t3)] = true
			out.append({"type": String(t3), "role": "work"})
	# What no place of its size is without (rules "duties"): a smith, a house of the gods, a watch, a stable. The plan's own
	# building of the kind is it; if it has none the first of the row is built, before the workshops.
	for duty: Array in tr.get("duties", []):
		if not out.any(func(x: Dictionary) -> bool: return duty.has(x["type"])):
			out.append({"type": String(duty[0]), "role": "work", "duty": true})
	# "craft x11" of a plan names no trade: the workshops of the craft quarter, each trade once before any twice.
	var crafts := int(tr.get("crafts", 0))
	for st: Variant in cplan.get("structures", []):
		if String((st as Dictionary).get("type", "")) == "craft":
			crafts = maxi(crafts, int((st as Dictionary).get("count", 0)))
	var shops: Array = (r.get("crafts", []) as Array).filter(func(x: Variant) -> bool: return fps.has(String(x)))
	if not shops.is_empty():
		var at := int(RealmRng.draw_f01(s, ent, C_PLACE, 77) * shops.size())
		for q in crafts:
			out.append({"type": String(shops[(at + q) % shops.size()]), "role": "work", "district": "craft"})
	if PlaceWorks.on(r):                         # cloud CT: this people's own houses, its trade's and its purse's
		return PlaceWorks.apply(out, r, String(pf["culture"]), tier, String(pf["trade"]), wealth, s, ent)
	return out


## The compounds of a place (rules "compounds"), taking what they hold out of `work`: [{id, rule, items, uses}].
static func _compounds(r: Dictionary, tr: Dictionary, cplan: Dictionary, work: Array, cr: Dictionary, tier: String, homes: int) -> Array:
	var out: Array = []
	var all: Dictionary = r.get("compounds", {})
	var want: Array = (tr.get("compounds", []) as Array).duplicate()
	for id: Variant in want:
		var rule: Dictionary = all.get(String(id), {})
		if rule.is_empty():
			continue
		var n := 1
		if rule.has("per_homes"):
			n = int(floor(float(homes) / float(rule["per_homes"])))
		for _k in n:
			var uses: Array = []
			var items: Array = []
			var ok := true
			for it: Array in rule.get("items", []):
				var got := {}
				for alt: String in String(it[0]).split("|"):
					for w: Dictionary in work:
						if String(w["type"]) == alt and not uses.has(w):
							got = w
							break
					if not got.is_empty():
						break
				if got.is_empty():
					if String(it[4]) == "need":
						ok = false
						break
					if String(it[4]) == "add" and (r["footprints"] as Dictionary).has(String(it[0]).get_slice("|", 0)):
						items.append([{"type": String(it[0]).get_slice("|", 0), "role": "work"}, it])
					continue
				uses.append(got)
				items.append([got, it])
			if not ok:
				break
			for u: Dictionary in uses:
				work.erase(u)
			out.append({"id": String(id), "rule": rule, "items": items, "uses": uses, "n": out.size()})
	return out


## Ground for a compound: the clear place nearest its district's anchor, its front to the nearest main street.
static func _place_compound(g: Ground, cp: Dictionary, districts: Array, sq_rect: Rect2, s: int, ent: int, relief := 0.0, step := 5.0, rim := false) -> Dictionary:
	var rule: Dictionary = cp["rule"]
	if relief <= 0.0:
		relief = float(rule["reliefs"][0]) if rule.has("reliefs") else float(rule.get("relief_m", 2.5))
	if bool(rule.get("high", false)):
		return VillageShape.high_ground(g, rule, g.lie["keep_at"], sq_rect)
	var h: Array = rule["half"]
	var aim := g.c
	for d: Dictionary in districts:
		if (rule.get("district", []) as Array).has(String(d["id"])):
			aim = d["anchor"]
			break
	var near := float(rule.get("near", 0.0))          # a share of the reach to keep off the centre
	if aim == g.c and near > 0.0:
		aim = g.c + g.dirs[int(RealmRng.draw_f01(s, ent, C_PLACE, 5 + int(cp.get("n", 0))) * 24.0) % 24] * near * g.out_r[0]
	var best := INF
	var out := {}
	var wider := rim and rule.has("made")
	var far := int((110.0 if not wider else 150.0) / step)
	for dx in range(-far, far + 1):
		for dz in range(-far, far + 1):
			var p := g.c + Vector2(float(dx), float(dz)) * step
			var cost := p.distance_to(aim)
			if cost >= best:
				continue
			var hm := minf(float(h[0]), float(h[1]))
			var core := Rect2(p - Vector2(hm, hm), Vector2(hm, hm) * 2.0)
			if not g.inside(p, hm if not rim else -hm - (6.0 if not wider else 26.0)) or core.intersects(sq_rect) or not g.is_free(core) or g.street_hit(core, 3.2):
				continue
			var fr := g.c - p
			# its front looks to the nearest main street
			var bd := INF
			for sg: Array in g.segs:
				if int(sg[3]) == -2:
					var q := _near_pt(p, sg[0], sg[1])
					if q.distance_to(p) < bd:
						bd = q.distance_to(p)
						fr = q - p
			var rot := SitePlan.quarter(fr)
			var wh := Vector2(float(h[0]), float(h[1])) if (rot & 1) == 0 else Vector2(float(h[1]), float(h[0]))
			var rc := Rect2(p - wh, wh * 2.0)
			var rg := rc.grow(3.2)
			if not rim and not g.inside_rect(rc, 4.0) or rim and not (_off_water(g.cx.design, rc.grow(8.0)) if rule.has("made") else g.cx.dry(rc)) or not g.is_free(rg) or rg.intersects(sq_rect.grow(3.5)) or g.street_hit(rc, 3.2):
				continue
			if g.cx.rows:
				# A row of houses fits between it and the square, and between it and a main street it does not front.
				cost += 60.0 if rc.intersects(sq_rect.grow(ROW_M + 6.5)) else 0.0
				cost += 25.0 if g.street_hit(rc, ROW_M + 3.2) and not g.street_hit(rc, 5.0) else 0.0
				cost += 25.0 if not g.is_free(rc.grow(ROW_M + 3.2)) and g.is_free(rc.grow(5.0)) else 0.0
				if cost >= best:
					continue
			if rule.has("land"):
				cost += SeatPlan.lies(rule, g.cx.design, p, float(g.cx.hm["ground_y"]))
				if cost >= best:
					continue
			if rule.has("made") and not _off_water(g.cx.design, rc.grow(3.0)):      # (its corners may lie on both banks)
				continue
			if g.cx.level(rc.grow(1.0), relief) == null:
				continue
			if rule.has("made"):                            # the flatter the ground, the more of its height is seen
				for tier0: float in [0.35, 0.65]:
					cost += 30.0 if g.cx.level(rc.grow(1.0), relief * tier0) == null else 0.0
				if cost >= best:
					continue
			best = cost
			out = {"rect": rc, "rot": rot, "pos": p}
	return out


static func _off_water(design: RegionDesign, rc: Rect2) -> bool:
	var n := Vector2i((rc.size / 6.0).ceil())
	for i in n.x + 1:
		for j in n.y + 1:
			if _open_water(design, rc.position + rc.size * Vector2(float(i) / float(n.x), float(j) / float(n.y)), 2.0):
				return false
	return true


const MOUND_LESS := 0.7                 # of its height a mound has at least, where the town leaves no room for a whole one
const ROW_M := 6.0                      # a row of houses and its step, deep


static func _near_pt(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab := b - a
	var l2 := ab.dot(ab)
	return a if l2 <= 0.0 else a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0)


## The square: the people's own piece by its middle, beside the ways that cross there (a well, a fountain, a fire), seats turned to it, two rows of stalls along
## its long sides with their counters to the market between them, the notice board on its edge, a lamp in each corner. What
## would stand in a main street's way through it is left out.
static func _square(b: Build, cr: Dictionary, crot: int, half: Vector2, gy: float, is_town: bool, own: Array = []) -> Array:
	var cx := b.g.cx
	var lh := half if (crot & 1) == 0 else Vector2(half.y, half.x)
	var rows: Array = [[String(cr.get("square_centre", "village_well")), 0.0, 0.0, 0, true]]
	for pr: Array in cr.get("square_round", []):
		rows.append([String(pr[0]), float(pr[1]), float(pr[2]), int(pr[3]) if pr.size() > 3 else 0, absf(float(pr[1])) + absf(float(pr[2])) < 3.5])
	if not own.is_empty():
		# a hamlet's middle is its trade's: a green, a fold, a forge yard (rules "centres"), each piece with its own turn
		rows = own.map(func(pc: Array) -> Array: return [String(pc[0]), float(pc[1]), float(pc[2]), int(pc[3]) if pc.size() > 3 else 0, absf(float(pc[1])) + absf(float(pc[2])) < 3.5])
	var n := int(floor((lh.x - 3.0) / 4.6)) if own.is_empty() else -1
	if is_town:
		# The market: a row down each long side facing the middle, and a second before it.
		for side2: float in [1.0, -1.0]:
			for k3 in range(-n, n + 1):
				if absi(k3) > 0 and RealmRng.draw_f01(cx.s, cx.ent, C_PLACE, 260 + k3 * 2 + int(side2)) < float(cr.get("stalls", 0.6)):
					rows.append(["market_stall", float(k3) * 4.6, side2 * (lh.y - 5.6), 2 if side2 > 0.0 else 0, false])
	for side: float in [1.0, -1.0]:
		for k in range(-n, n + 1):
			if is_town or absi(k) == n:
				if RealmRng.draw_f01(cx.s, cx.ent, C_PLACE, 200 + k * 2 + int(side)) < float(cr.get("stalls", 0.6)) + 0.3:
					rows.append(["market_stall", float(k) * 4.6, side * (lh.y - 2.0), 2 if side > 0.0 else 0, false])
	if own.is_empty():
		rows.append(["notice_board", lh.x - 1.0, lh.y * 0.35, 3, false])
	var lamp := String(cr.get("lamp", "lamp_post"))
	for q: Vector2 in ([Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)] if own.is_empty() else []):
		rows.append([lamp, q.x * (lh.x - 0.75), q.y * (lh.y - 0.75), 3 if q.x > 0.0 else 1, false])
	var ways: Array = []                                # every way through the square: the main streets and the region's roads
	for st: Dictionary in cx.streets:
		if bool(st.get("main", false)):
			ways.append([st["points"], float(st["half_width"]) + 0.25])
	for rd: Dictionary in cx.design.plan.get("roads", []):
		if SettlementPlanner.poly_dist(b.g.c, rd["points"]) < lh.length() + 4.0:
			ways.append([rd["points"], float(rd["half_width"]) + 0.25])
	var mid := _beside_ways(b.g.c, rows, crot, lh, ways, 0.5)
	if not is_finite(mid.x):                            # a fold or a camp as large as its green: it lies at the green's edge
		mid = _beside_ways(b.g.c, rows, crot, lh, ways, 6.0)
	# No room between the ways for it at all: a smaller one takes its place, so that no hamlet has an empty middle.
	for small: String in [String(cr.get("square_centre", "village_well")), "roadside_well"]:
		if is_finite(mid.x):
			break
		rows = rows.filter(func(r: Array) -> bool: return not bool(r[4]))
		rows.push_front([small, 0.0, 0.0, 0, true])
		for over: float in [0.5, 3.0]:
			if not is_finite(mid.x):
				mid = _beside_ways(b.g.c, rows, crot, lh, ways, over)
	if is_finite(mid.x):
		for row0: Array in rows:                        # the seats turned to it go along with it
			if bool(row0[4]) or (String(row0[0]) != "market_stall" and Vector2(float(row0[1]), float(row0[2])).length() < 5.0):
				row0[1] = float(row0[1]) + mid.x
				row0[2] = float(row0[2]) + mid.y
	else:
		cx.miss("square_middle")
	var pieces: Array = []
	var stood: Array[Rect2] = []
	var i := 0
	for row: Array in rows:
		var type := String(row[0])
		var rot := (crot + int(row[3])) & 3
		var h := _square_half(type, rot)
		var wp := Vector2.INF
		var rc := Rect2()
		# What would stand in a way through the square is moved aside along it, or left out; stalls and lamps keep their rows.
		var aside: Array = [0.0] if bool(row[4]) or type in ["market_stall", "notice_board", lamp] else [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5]
		for by: float in aside:
			var at0 := Vector2(float(row[1]), float(row[2]))
			var tryp := SettlementPlanner._snap(b.g.c + SitePlan.turn(crot, at0 + at0.normalized().orthogonal() * by))
			var tr0 := Rect2(tryp - h, h * 2.0)
			if not bool(row[4]):
				if stood.any(func(o: Rect2) -> bool: return o.intersects(tr0)):
					continue
				var barred := false
				for wy: Array in ways:
					var pts: PackedVector2Array = wy[0]
					for k2 in range(1, pts.size()):
						barred = barred or rect_seg_dist(tr0, pts[k2 - 1], pts[k2]) < float(wy[1])
				if barred:
					continue
			wp = tryp
			rc = tr0
			break
		if not is_finite(wp.x):
			continue
		stood.append(rc.grow(0.2))
		var py := gy if not cx.smooth or not VillageShape.on(b.r) or wp.distance_to(b.g.c) < cx.level_r else snappedf(cx.lay_y(wp), 0.25)
		if py != gy or not Rect2(b.g.c - half, half * 2.0).grow(0.6).encloses(rc):         # over the edge: ground of its own, and no house there
			SettlementPlanner._pad(cx, "c", PackedFloat64Array([wp.x, wp.y, 0.0, py, -1.0, h.x, h.y, 3.0]))
			b.g.take(rc.grow(0.5))
		var kind := "structure" if (b.r["footprints"] as Dictionary).has(type) else "prop"
		var part := SettlementPlanner._part(cx, "c", "%s_c%d" % [b.sid, i], kind, type, wp, rot, 31 + i * 7 + cx.s % 97, py, b.style)
		part["of"] = "square"
		pieces.append({"type": type, "pos": wp, "rot": rot})
		i += 1
	return pieces


## Half the ground a piece of the square takes, turned `rot`.
static func _square_half(type: String, rot: int) -> Vector2:
	for of: String in ["square_bodies", "bodies"]:
		var fp: Dictionary = SettlementPlanner.rules()[of]
		if fp.has(type):
			var a: Array = fp[type]
			return Vector2(float(a[0]), float(a[1])) if (rot & 1) == 0 else Vector2(float(a[1]), float(a[0]))
	return SettlementAudit.half_of(type, rot)


const RIDE_BY_M := 0.6                  # what stands in a square's middle leaves this much beside a way, over the way's own width

## How far (in the square's own axes) its middle piece is set from the point where the ways meet, so that every way through the
## square is free from end to end: the least that does, and rather where no stall stands. INF: nowhere on this square.
## `over`: how far it may stand out over the square's edge.
static func _beside_ways(c: Vector2, rows: Array, crot: int, lh: Vector2, ways: Array, over: float) -> Vector2:
	var tight := rows.filter(func(r: Array) -> bool: return bool(r[4]))
	var still: Array[Rect2] = []
	for r2: Array in rows:
		if not bool(r2[4]) and (String(r2[0]) == "market_stall" or Vector2(float(r2[1]), float(r2[2])).length() >= 5.0):
			var hs := _square_half(String(r2[0]), int(r2[3]))
			still.append(Rect2(Vector2(float(r2[1]), float(r2[2])) - hs, hs * 2.0))
	var segs: Array = []                                # the stretches of way on the square, [from, to, half width]
	for wy: Array in ways:
		var pts: PackedVector2Array = wy[0]
		for k in range(1, pts.size()):
			if SettlementPlanner.seg_dist(c, pts[k - 1], pts[k]) < lh.length() + 6.0:
				segs.append([pts[k - 1], pts[k], float(wy[1])])
	var best := Vector2.INF
	var least := INF
	var ni := int((lh.x + over) * 2.0)
	var nj := int((lh.y + over) * 2.0)
	for i in range(-ni, ni + 1):
		for j in range(-nj, nj + 1):
			var o := Vector2(i, j) * 0.5
			var cost := o.length()
			if cost >= least:
				continue
			var ok := true
			for r: Array in tight:
				var at := Vector2(float(r[1]), float(r[2])) + o
				var h := _square_half(String(r[0]), int(r[3]))
				if absf(at.x) + h.x > lh.x + over or absf(at.y) + h.y > lh.y + over or absf(at.x) > lh.x - 0.75 or absf(at.y) > lh.y - 0.75:
					ok = false
					break
				for s: Rect2 in still:
					cost += 4.0 if s.intersects(Rect2(at - h, h * 2.0)) else 0.0
				var wh := _square_half(String(r[0]), crot + int(r[3]))
				var wr := Rect2(SettlementPlanner._snap(c + SitePlan.turn(crot, at)) - wh, wh * 2.0)
				for sg: Array in segs:
					if rect_seg_dist(wr, sg[0], sg[1]) < float(sg[2]) + RIDE_BY_M:
						ok = false
						break
				if not ok:
					break
			if ok and cost < least:
				least = cost
				best = o
	return best


# ------------------------------------------------------------------ 6 the wall

## The wall of the plan's `walls` round what stands inside `core` (the buildings and yards): records [{type, pos, rot, y,
## gate, side, half, dir, sx}], the parts and pads laid. A second ring (rings 2) is the older wall, half gone.
static func build_wall(b: Build, walls: Dictionary, tr: Dictionary, ms: Array, s: int, ent: int) -> Array:
	var wr: Dictionary = (tr.get("walls", {}) as Dictionary).get(String(walls.get("type", "none")), {})
	var g := b.g
	var pts := PackedVector2Array()
	pts.append_array(_house_points(b))
	for rc: Rect2 in b.grounds:
		for v2: Vector2 in [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y)]:
			pts.append(v2)
	pts.append_array(b.yards)
	if g.cx.design.country_rev >= RegionSwitch.TOWNED:
		# A home close upon a road that only passes leaves no room for the wall between: it lay on the road, and stopped for it.
		var close_by: Array = []
		for rd5: Dictionary in g.cx.design.plan.get("roads", []):
			if SettlementPlanner.poly_dist(g.c, rd5["points"]) <= 25.0:
				continue
			for q5: Dictionary in b.buildings:
				if String(q5["role"]) == "home" and not close_by.has(q5) and (q5["pos"] as Vector2).distance_to(g.c) < 260.0 \
						and SettlementPlanner.poly_dist(q5["pos"], rd5["points"]) < float(rd5["half_width"]) + 12.0:
					close_by.append(q5)
		if close_by.size() <= KEEP_SIDE_HOMES:
			for q6: Dictionary in close_by:
				b.buildings.erase(q6)
			pts = _house_points(b)
			for rc5: Rect2 in b.grounds:
				for v5: Vector2 in [rc5.position, rc5.end, Vector2(rc5.position.x, rc5.end.y), Vector2(rc5.end.x, rc5.position.y)]:
					pts.append(v5)
			pts.append_array(b.yards)
	# A street of its own that ends before a house has no way out: a gate there stood in the wall with nothing behind it.
	var first_ring := hull(g, pts, float(wr.get("margin_m", 7.0)))
	ms = ms.filter(func(m: Dictionary) -> bool:
		if bool(m["real"]):
			return true
		var way: PackedVector2Array = m["points"]
		var end := way[way.size() - 1]
		var out_at := _crossing(first_ring, PackedVector2Array([end, end + (m["dir"] as Vector2) * 60.0]))
		return out_at.is_empty() or not b.house_on(end, out_at[0], float(m["half_width"])))
	var forks: Array = _forks(b, first_ring) if g.cx.design.country_rev >= RegionSwitch.TOWNED else []
	if not forks.is_empty():
		for fk: Array in forks:                    # a croft or two beyond it is not built
			for q4: Dictionary in fk[2]:
				b.buildings.erase(q4)
		pts = _house_points(b)
		for rc4: Rect2 in b.grounds:
			for v4: Vector2 in [rc4.position, rc4.end, Vector2(rc4.position.x, rc4.end.y), Vector2(rc4.end.x, rc4.position.y)]:
				pts.append(v4)
		pts.append_array(b.yards)
	# The wall stands off every house: where a gate's straight wings would cut one, the whole ring steps out.
	var poly := PackedVector2Array()
	# First on the town's side of the roads that pass (keep_side); if no such ring clears the houses, the plain one.
	var in_way: Array = []
	for tries: Array in [[0.0, true], [3.0, true], [0.0, false], [3.0, false], [6.0, false], [10.0, false]]:
		in_way.clear()
		poly = hull(g, pts, float(wr.get("margin_m", 7.0)) + float(tries[0]))
		if bool(tries[1]):
			poly = keep_side(g, poly, pts)
			if g.cx.design.country_rev >= RegionSwitch.TOWNED:
				poly = keep_off(g, poly, pts)
		for fk2: Array in forks:
			var parts := split_poly(poly, fk2[0], Vector2(-(fk2[1] as Vector2).y, (fk2[1] as Vector2).x))
			if not parts.is_empty():
				poly = parts[0] if Geometry2D.is_point_in_polygon(g.c, parts[0]) else parts[1]
		var ring: Array = ring_corners(g, poly, wr, ms, works_of(b))[0]
		var clear := true
		for i in ring.size():
			for q2: Dictionary in b.buildings:
				if (q2["pos"] as Vector2).distance_to(g.c) + 12.0 < minf((ring[i][0] as Vector2).distance_to(g.c), (ring[(i + 1) % ring.size()][0] as Vector2).distance_to(g.c)) * 0.8:
					continue
				for fr: Rect2 in foot_of(q2):
					if rect_seg_dist(fr, ring[i][0], ring[(i + 1) % ring.size()][0]) < 1.9:
						clear = false
						if not in_way.has(q2):
							in_way.append(q2)
		if clear:
			break
		if bool(tries[1]) and float(tries[0]) > 0.0 and g.cx.design.country_rev >= RegionSwitch.TOWNED and in_way.size() <= KEEP_SIDE_HOMES and in_way.all(func(q5: Dictionary) -> bool: return String(q5["role"]) == "home"):
			break                                  # rather a few homes fewer than a wall that lies upon the road and stops for it
	# A gate that water holds where it is lets no ring step out there: the home it would have to cut is not built.
	for q3: Dictionary in in_way:
		if String(q3["role"]) == "home" and VillageShape.on(b.r):
			b.buildings.erase(q3)
	b.wall_poly = poly
	var out := _ring_of(b, poly, wr, ms, 0.0, 0)
	if int(walls.get("rings", 1)) > 1:
		# The first wall, outgrown: round the oldest third, a good part of it pulled down for its stone.
		var ds: Array = b.buildings.map(func(x: Dictionary) -> float: return (x["pos"] as Vector2).distance_to(g.c))
		ds.sort()
		b.inner_r = float(ds[int(float(ds.size()) * 0.3)])
	return out


static func _house_points(b: Build) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for q: Dictionary in b.buildings:
		var h := SettlementPlanner.own_half(q)
		var p: Vector2 = q["pos"]
		for v: Vector2 in [Vector2(h.x, h.y), Vector2(-h.x, h.y), Vector2(h.x, -h.y), Vector2(-h.x, -h.y)]:
			pts.append(p + SettlementPlanner.in_world(q, v))
	return pts


const FORK_M := 34.0                   # roads that part so near inside the wall part outside it
const FORK_IN_M := 9.0                 # ... which stands so far to the town's side of where they do
const FORK_HOMES := 3                  # ... if no more homes than these stand beyond

## Where two roads or more part just inside the ring, each to a gate of its own a stone's throw from the next, the wall between them
## is a loose horseshoe. The ring comes in to before the fork instead, to one gate on the one road that leads on into the town:
## [[the place on that road, its way out, the homes that stand beyond]].
static func _forks(b: Build, poly: PackedVector2Array) -> Array:
	var g := b.g
	var out: Array = []
	var seen: Array[Vector2] = []
	var roads: Array = g.cx.design.plan.get("roads", []).filter(func(r: Dictionary) -> bool: return SettlementPlanner.poly_dist(g.c, r["points"]) < 260.0)
	for rd: Dictionary in roads:
		var own: PackedVector2Array = rd["points"]
		for j: Vector2 in [own[0], own[own.size() - 1]]:
			if j.distance_to(g.c) < 45.0 or not Geometry2D.is_point_in_polygon(j, poly) or seen.any(func(s1: Vector2) -> bool: return s1.distance_to(j) < 2.0):
				continue
			seen.append(j)
			var goes_out := 0
			var leads_in: Array[PackedVector2Array] = []
			for rd2: Dictionary in roads:
				var way: PackedVector2Array = rd2["points"]
				if SettlementPlanner.poly_dist(j, way) > 1.0:
					continue
				var k := Build._along(way, j)
				var from := SettlementPlanner._cut(way, k)
				from.reverse()
				var back := way.duplicate()
				back.reverse()
				var on := SettlementPlanner._cut(back, SettlementPlanner.poly_len(way) - k)
				on.reverse()
				for arm: PackedVector2Array in [from, on]:
					if arm.size() < 2 or SettlementPlanner.poly_len(arm) < 6.0:
						continue
					if _crossing(poly, SettlementPlanner._cut(arm, FORK_M)).is_empty():
						leads_in.append(arm)
					else:
						goes_out += 1
			if goes_out < 2 or leads_in.size() != 1:
				continue
			var at: Vector2 = SettlementPlanner.poly_at(leads_in[0], FORK_IN_M)[0]
			var d := -way_dir(leads_in[0], at)
			if d.dot(at - g.c) < 0.0:
				continue
			var beyond: Array = b.buildings.filter(func(q: Dictionary) -> bool:
				var h := SettlementPlanner.own_half(q)
				var reach := ((q["pos"] as Vector2) - at).dot(d) + absf(SettlementPlanner.in_world(q, Vector2(h.x, 0)).dot(d)) + absf(SettlementPlanner.in_world(q, Vector2(0, h.y)).dot(d))
				return reach > -2.4)
			if beyond.size() > FORK_HOMES or beyond.any(func(q2: Dictionary) -> bool: return String(q2["role"]) != "home"):
				continue
			if b.grounds.any(func(rc: Rect2) -> bool: return [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y)].any(func(v: Vector2) -> bool: return (v - at).dot(d) > -2.0)):
				continue
			if Array(b.yards).any(func(v2: Vector2) -> bool: return (v2 - at).dot(d) > -2.0):
				continue
			out.append([at, d, beyond])
	return out


## The same by the road's own line, for a road that runs by at a slant far out, where a bearing from the middle tells little.
static func keep_off(g: Ground, poly0: PackedVector2Array, pts: PackedVector2Array) -> PackedVector2Array:
	var poly := poly0
	var roads: Array = g.cx.design.plan.get("roads", [])
	for rd: Dictionary in roads:
		if SettlementPlanner.poly_dist(g.c, rd["points"]) <= 25.0:
			continue
		var own := PackedVector2Array()            # the longest stretch of it near the town that runs by itself: at a fork it is the other road's gate that counts
		var run := PackedVector2Array()
		for q: Vector2 in SettlementPlanner.poly_steps(rd["points"], 4.0):
			if q.distance_to(g.c) < 300.0 and roads.all(func(o: Dictionary) -> bool: return is_same(o, rd) or SettlementPlanner.poly_dist(q, o["points"]) > 18.0):
				run.append(q)
				if run.size() > own.size():
					own = run.duplicate()
			else:
				run.clear()
		if own.size() < 4:
			continue
		for strip: PackedVector2Array in Geometry2D.offset_polyline(own, float(rd["half_width"]) + 2.6, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT):
			for part: PackedVector2Array in Geometry2D.clip_polygons(poly, strip):
				if Geometry2D.is_polygon_clockwise(part) != Geometry2D.is_polygon_clockwise(poly) or not Geometry2D.is_point_in_polygon(g.c, part):
					continue
				var facets := part.duplicate()
				var again := true
				while again and facets.size() > 8:
					again = false
					for i in facets.size():
						var a := facets[(i + facets.size() - 1) % facets.size()]
						var c := facets[(i + 1) % facets.size()]
						if a.distance_to(c) < 0.1 or absf((facets[i] - a).cross((c - a).normalized())) < 1.1 or facets[i].distance_to(a) < 4.0:
							facets.remove_at(i)
							again = true
							break
				var clear := facets.size() > 2 and crossings(facets, own).is_empty() and not Geometry2D.is_point_in_polygon(own[0], facets) and not Geometry2D.is_point_in_polygon(own[-1], facets)      # a road that leads into the town does not pass it
				for p in pts:                       # nothing of the town is cut off, nor pressed
					clear = clear and Geometry2D.is_point_in_polygon(p, facets)
					for k in facets.size():
						clear = clear and SettlementPlanner.seg_dist(p, facets[k], facets[(k + 1) % facets.size()]) > 1.9
					if not clear:
						break
				if clear:
					poly = facets
	return poly


## A road that only passes by stays outside: where it would run along or through the ring, the ring comes in to the town's side of
## it (never into a house: there the road goes through, by its gates).
static func keep_side(g: Ground, poly: PackedVector2Array, pts: PackedVector2Array) -> PackedVector2Array:
	var passing: Array = []
	for rd: Dictionary in g.cx.design.plan.get("roads", []):
		var dc := SettlementPlanner.poly_dist(g.c, rd["points"])
		if dc > 25.0 and dc < 260.0:
			passing.append(rd)
	if passing.is_empty():
		return poly
	var dirs: Array[Vector2] = []
	for i in g.dirs.size():
		dirs.append(g.dirs[i])
		dirs.append((g.dirs[i] + g.dirs[(i + 1) % g.dirs.size()]).normalized())
	var n := dirs.size()
	var r := PackedFloat64Array()
	var fine := g.cx.design.country_rev >= RegionSwitch.TOWNED      # a road that passes at a slant far out: what lies thirty metres beside a bearing is not on it
	var least := PackedFloat64Array()
	for d in dirs:
		var x := _crossing(poly, PackedVector2Array([g.c, g.c + d * 500.0]))
		r.append((x[0] as Vector2).distance_to(g.c) if not x.is_empty() else 0.0)
		var far := 0.0
		for p in pts:
			var v := p - g.c
			if v.length() > 1.0 and v.normalized().dot(d) > (0.997 if fine else 0.985):
				far = maxf(far, v.length())
		least.append(far + 2.2)
	var moved := false
	for rd2: Dictionary in passing:
		var way: PackedVector2Array = rd2["points"]
		var L := SettlementPlanner.poly_len(way)
		var k := 0.0
		while k <= L:
			var q: Vector2 = SettlementPlanner.poly_at(way, k)[0]
			k += 2.0
			var l := q.distance_to(g.c)
			if l > (200.0 if g.cx.design.country_rev < RegionSwitch.TOWNED else 260.0):
				continue
			var lim := l - float(rd2["half_width"]) - 2.4
			for i2 in n:
				if (q - g.c).dot(dirs[i2]) > l * (0.997 if fine else 0.9914) and r[i2] > lim and lim >= least[i2]:       # about seven degrees either side
					r[i2] = lim
					moved = true
	if not moved:
		return poly
	# The wall comes in by degrees, not by a jog; where that would press a house, it stays as it was.
	for _p in 6:
		for i5 in n:
			r[i5] = minf(r[i5], minf(r[(i5 + 1) % n], r[(i5 + n - 1) % n]) * 1.1 + 1.0)
	for i6 in n:
		if r[i6] < maxf(least[i6], 12.0):
			return poly
	var out := PackedVector2Array()
	for i3 in n:
		out.append(g.c + dirs[i3] * r[i3])
	# facets again: a point that hardly turns the wall goes
	var again := true
	while again and out.size() > 8:
		again = false
		for i4 in out.size():
			var a := out[(i4 + out.size() - 1) % out.size()]
			var b := out[(i4 + 1) % out.size()]
			if absf((out[i4] - a).cross((b - a).normalized())) < 1.1:
				out.remove_at(i4)
				again = true
				break
	for i7 in out.size():
		var a7 := out[i7]
		var b7 := out[(i7 + 1) % out.size()]
		var c7 := out[(i7 + 2) % out.size()]
		if a7.distance_to(b7) < 5.0 or (b7 - a7).normalized().dot((c7 - b7).normalized()) < 0.5:
			return poly                              # a fold or a stub: no wall is built so
		for p7 in pts:
			if SettlementPlanner.seg_dist(p7, a7, b7) < 1.9:
				return poly
	return out


const GATE_SHARE_M := 26.0

## A star-shaped polygon round points (about the centre), `m` outside them: broad facets, no teeth.
static func hull(g: Ground, pts: PackedVector2Array, m: float) -> PackedVector2Array:
	var r := PackedFloat64Array()
	r.resize(24)
	for p in pts:
		var v := p - g.c
		var l := v.length()
		if l < 0.1:
			continue
		v /= l
		for i in 24:
			if v.dot(g.dirs[i]) > 0.978:                # about 12 degrees either side
				r[i] = maxf(r[i], l)
	for _pass in 3:                                     # an empty wedge or a notch takes most of its neighbours' reach
		var q := r.duplicate()
		for i2 in 24:
			q[i2] = maxf(r[i2], 0.9 * minf(maxf(r[(i2 + 1) % 24], r[(i2 + 2) % 24]), maxf(r[(i2 + 23) % 24], r[(i2 + 22) % 24])))
		r = q
	var poly := PackedVector2Array()
	for i3 in 24:
		poly.append(g.c + g.dirs[i3] * (maxf(r[i3], 16.0) + m))
	# every point stays inside every facet
	for _p2 in 4:
		for i4 in 24:
			var a := poly[i4]
			var c := poly[(i4 + 1) % 24]
			var n := Vector2((c - a).y, -(c - a).x).normalized()
			if n.dot(a - g.c) < 0.0:
				n = -n
			var over := 0.0
			for p2 in pts:
				var t := (p2 - a).dot(c - a) / maxf((c - a).length_squared(), 0.01)
				if t > -0.05 and t < 1.05:
					over = maxf(over, (p2 - a).dot(n) + m * 0.8)
			if over > 0.0:
				poly[i4] += g.dirs[i4] * over
				poly[(i4 + 1) % 24] += g.dirs[(i4 + 1) % 24] * over
	# facets: a corner that turns little goes, and so does one that would leave a face shorter than two runs
	var keep := poly
	var changed := true
	while changed and keep.size() > 8:
		changed = false
		for i5 in keep.size():
			var a2 := keep[(i5 + keep.size() - 1) % keep.size()]
			var b2 := keep[i5]
			var c2 := keep[(i5 + 1) % keep.size()]
			var ab := c2 - a2
			var n2 := Vector2(ab.y, -ab.x).normalized()
			if n2.dot(b2 - g.c) < 0.0:
				n2 = -n2
			var off := (b2 - a2).dot(n2)               # how far the corner stands out (+) or in (-)
			var short := b2.distance_to(a2) < 13.0 or b2.distance_to(c2) < 13.0
			if (off <= 0.0 and off > -7.0) or (off > 0.0 and off < 1.2) or (short and off < 0.0):
				var trial := keep.duplicate()
				trial.remove_at(i5)
				if off > 0.0:                            # the wall may not cut in: its neighbours give way
					var j := (i5 + trial.size() - 1) % trial.size()
					trial[j] += (trial[j] - g.c).normalized() * off * 1.2
					trial[i5 % trial.size()] += (trial[i5 % trial.size()] - g.c).normalized() * off * 1.2
				keep = trial
				changed = true
				break
	return keep


## Where a way first leaves the polygon: [point, edge index, direction], [] when it does not.
static func _crossing(poly: PackedVector2Array, way: PackedVector2Array) -> Array:
	var all := crossings(poly, way)
	return [] if all.is_empty() else all[0]


## Every place a way crosses the polygon: [[point, edge index, the way's direction there]], in its order.
static func crossings(poly: PackedVector2Array, way: PackedVector2Array) -> Array:
	var out: Array = []
	for i in range(1, way.size()):
		var here: Array = []
		for k in poly.size():
			var a := poly[k]
			var b := poly[(k + 1) % poly.size()]
			var d := way[i] - way[i - 1]
			var e := b - a
			var den := d.x * e.y - d.y * e.x
			if absf(den) < 0.0001:
				continue
			var t := ((a.x - way[i - 1].x) * e.y - (a.y - way[i - 1].y) * e.x) / den
			var u := ((a.x - way[i - 1].x) * d.y - (a.y - way[i - 1].y) * d.x) / den
			if t >= 0.0 and t < 1.0 and u >= 0.0 and u < 1.0:
				here.append([t, way[i - 1] + d * t, k, d.normalized()])
		here.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		for h: Array in here:
			out.append([h[1], h[2], h[3]])
	return out


## The corners of the ring on `poly0`, in order round it: [point, "" or its gate's mark], and its gates [{pos, dir, side}].
## The ground of every workshop and public house, which no wall runs through (a home in its way is not built).
static func works_of(b: Build) -> Array:
	var out: Array = []
	if b.g.cx.design.country_rev >= RegionSwitch.TOWNED:
		for q: Dictionary in b.buildings:
			if String(q["role"]) != "home":
				out.append_array(foot_of(q))
	return out


## Does this ring somewhere run straight away from the middle, with a gate in it? Then its corners are told by the line, not by their bearing.
static func by_line(g: Ground, gates: Array) -> bool:
	return g.cx.design.country_rev >= RegionSwitch.TOWNED and gates.any(func(gr: Dictionary) -> bool: return absf((gr["side"] as Vector2).dot(((gr["pos"] as Vector2) - g.c).normalized())) > 0.85)


static func ring_corners(g: Ground, poly0: PackedVector2Array, wr: Dictionary, ms: Array, works: Array = []) -> Array:
	var cx := g.cx
	var corners: Array = []
	for p in poly0:
		corners.append([p, ""])
	var gate_w := float(wr.get("gate_m", 7.4))
	var wing := gate_w * 0.5 + float(wr.get("wing_m", 8.0))
	var ways: Array = []
	for m: Dictionary in ms:
		if not m["real"]:
			var way: PackedVector2Array = (m["points"] as PackedVector2Array).duplicate()
			way.append(way[way.size() - 1] + (m["dir"] as Vector2) * 60.0)
			ways.append(way)
	# Every road of the region that crosses the ring goes through a gate, not only those that end here.
	var roads: Array = []
	for rd: Dictionary in cx.design.plan.get("roads", []):
		var rp: PackedVector2Array = rd["points"]
		if SettlementPlanner.poly_dist(g.c, rp) < 260.0:
			roads.append([-float(rd["half_width"]), String(rd["id"]), rp])
	roads.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] if p[0] != q[0] else p[1] < q[1])
	var all: Array = roads.map(func(x: Array) -> PackedVector2Array: return x[2])      # the widest first: it keeps its gate
	all.append_array(ways)
	var gates: Array = []
	for wi in all.size():
		var w: PackedVector2Array = all[wi]
		for x: Array in crossings(poly0, w):
			var at: Vector2 = x[0]
			var at_wing := func(p9: Vector2, d9: Vector2) -> bool:      # no water where the wall leaves the gate on either side: a run and a tower stand there
				for s9: float in [-1.0, -0.6, 0.6, 1.0]:
					if cx.design.country_rev >= RegionSwitch.TOWNED and _open_water(cx.design, p9 + d9.orthogonal() * s9 * (gate_w * 0.5 + 5.0), 3.0):
						return true
				var a9 := p9 - d9.orthogonal() * wing
				var c9 := p9 + d9.orthogonal() * wing
				if cx.design.country_rev >= RegionSwitch.TOWNED:      # nor another road, that parts from this one just there: the wall would stop for it
					for oi in roads.size():
						if oi != wi and SettlementPlanner.poly_dist(p9, roads[oi][2]) > 3.0 and [0.0, 0.1, 0.2, 0.8, 0.9, 1.0].any(func(u9: float) -> bool: return SettlementPlanner.poly_dist(a9.lerp(c9, u9), roads[oi][2]) < -float(roads[oi][0]) + 2.0):
							return true
				return works.any(func(f9: Rect2) -> bool: return rect_seg_dist(f9, p9 - d9.orthogonal() * wing, p9 + d9.orthogonal() * wing) < 1.9)
			if _wet(cx.design, at, 4.0) or at_wing.call(at, way_dir(w, at)):
				# The ring meets the road on its bridge: the gate stands on the town's bank.
				var k0 := Build._along(w, at)
				var first_dry := INF if _wet(cx.design, at, 4.0) else 0.0      # one that is dry where it is moves only to where its wings are clear
				var back := -1.0 if (SettlementPlanner.poly_at(w, maxf(k0 - 6.0, 0.0))[0] as Vector2).distance_to(g.c) < at.distance_to(g.c) else 1.0
				for q0 in range(1, 60):
					var p0: Vector2 = SettlementPlanner.poly_at(w, maxf(k0 + back * float(q0), 0.0))[0]
					if not _wet(cx.design, p0, 7.0):
						if first_dry == INF:
							first_dry = float(q0)
							at = p0
						if not at_wing.call(p0, way_dir(w, p0)):
							at = p0
							break
						if float(q0) > first_dry + 14.0:
							break                           # the river runs along the road: no dry wing is to be had
			var near := INF
			for gq: Dictionary in gates:
				near = minf(near, (gq["pos"] as Vector2).distance_to(at))
			if near < gate_w + 5.0:
				continue
			if wi >= roads.size() and gates.any(func(go: Dictionary) -> bool: return (go["pos"] as Vector2).distance_to(at) < GATE_SHARE_M and ((go["pos"] as Vector2) - g.c).normalized().dot((at - g.c).normalized()) > 0.98):
				continue                                    # a street of the town's own beside a road's gate goes out by that one (_ring_of)
			var half_w := minf(wing, near * 0.5 - 1.0)      # two roads close together: the wall between their gates is shorter
			for gq2: Dictionary in gates:
				if (gq2["pos"] as Vector2).distance_to(at) < wing * 2.0 + 4.0:
					gq2["wing"] = minf(float(gq2["wing"]), half_w)
			var d := way_dir(w, at)
			var in_a := Geometry2D.is_point_in_polygon(at + d * 3.0, poly0)
			if cx.design.country_rev >= RegionSwitch.TOWNED and in_a != Geometry2D.is_point_in_polygon(at - d * 3.0, poly0):
				d = -d if in_a else d                  # out of the town, also where the ring runs straight away from its middle
			elif d.dot(at - g.c) < 0.0:
				d = -d
			# Where roads meet just at the wall, one leads in and another out: the gate squares to the way through, not to the one that
			# happened to cross the ring first (it stood 37 degrees across the road into the town).
			var met := meeting(all if wi >= roads.size() or cx.design.country_rev < RegionSwitch.QUARTERED else all.slice(0, roads.size()), at, g.c)
			if not met.is_empty() and (absf((met[1] as Vector2).dot(d)) < (0.985 if cx.design.country_rev < RegionSwitch.TOWNED else 0.995) or (met[0] as Vector2).distance_to(at) > 0.8) and not _wet(cx.design, met[0], 4.0) and not at_wing.call(met[0], met[1]):
				at = met[0]
				d = met[1]
				if cx.design.country_rev >= RegionSwitch.QUARTERED and gates.any(func(gn: Dictionary) -> bool: return (gn["pos"] as Vector2).distance_to(at) < gate_w + 5.0):
					continue                            # moved up to another's: they go out by that one
			gates.append({"pos": at, "dir": d, "side": Vector2(-d.y, d.x), "wing": half_w})
	# A gate stands square to its road, and the wall runs on in the gate's own line for a run (`wing_m`) either side, so it is
	# square to the wall too; the wall turns only past that.
	for gi in gates.size():
		var gp: Vector2 = gates[gi]["pos"]
		var sv: Vector2 = gates[gi]["side"]
		var wing_g := float(gates[gi]["wing"])
		var kept: Array = []
		for co: Array in corners:
			var off: Vector2 = (co[0] as Vector2) - gp
			if String(co[1]) != "" or absf(off.dot(sv)) > wing_g + 7.0 or absf(off.dot(gates[gi]["dir"])) > 40.0:
				kept.append(co)
		corners = kept
		corners.append([gp - sv * gate_w * 0.5, "g%d" % gi])
		corners.append([gp + sv * gate_w * 0.5, "g%d" % gi])
		corners.append([gp - sv * wing_g, "w"])
		corners.append([gp + sv * wing_g, "w"])
	if by_line(g, gates):
		# Where the ring runs straight away from the middle, the corners by a gate have all the same bearing: they go by the line itself.
		var line0 := poly0.duplicate()
		var turn0 := 0.0
		for k1 in line0.size():
			turn0 += line0[k1].cross(line0[(k1 + 1) % line0.size()])
		if turn0 < 0.0:
			line0.reverse()
		line0.append(line0[0])
		var along0 := {}
		for co2: Array in corners:
			along0[co2[0]] = Build._along(line0, co2[0])
		corners.sort_custom(func(p: Array, q: Array) -> bool: return float(along0[p[0]]) < float(along0[q[0]]))
	else:
		corners.sort_custom(func(p: Array, q: Array) -> bool: return _angle_key(p[0] - g.c) < _angle_key(q[0] - g.c))
	# Where a road runs along the ring to its gate, a corner beyond it is a needle: out and back beside itself. It goes altogether.
	var ci := 0
	while cx.design.country_rev >= RegionSwitch.TOWNED and ci < corners.size() and corners.size() > 8:
		var tip: Vector2 = corners[ci][0]
		var ta := (corners[(ci + corners.size() - 1) % corners.size()][0] as Vector2) - tip
		var tc := (corners[(ci + 1) % corners.size()][0] as Vector2) - tip
		if String(corners[ci][1]) == "" and ta.normalized().dot(tc.normalized()) > 0.9:
			corners.remove_at(ci)
			ci = maxi(ci - 1, 0)
		else:
			ci += 1
	# A spike is blunted: two runs that met at less than a right angle would stand in each other (a hull cut at a river makes them).
	var blunt: Array = []
	for bi in corners.size():
		var here: Vector2 = corners[bi][0]
		var to_a := (corners[(bi + corners.size() - 1) % corners.size()][0] as Vector2) - here
		var to_c := (corners[(bi + 1) % corners.size()][0] as Vector2) - here
		if String(corners[bi][1]) == "" and to_a.normalized().dot(to_c.normalized()) > -0.1:
			blunt.append([here + to_a.normalized() * minf(6.0, to_a.length() * 0.4), ""])
			blunt.append([here + to_c.normalized() * minf(6.0, to_c.length() * 0.4), ""])
		elif String(corners[bi][1]) == "w" and to_a.normalized().dot(to_c.normalized()) > -0.1:
			# The end of a gate's own run: cut the same on both sides, what is left of the run still stands in the gate's line.
			# A sharp one (the road runs along the wall, the gate stands across it) is cut deeper, or the two runs behind the cut still meet.
			var sharp := cx.design.country_rev >= RegionSwitch.GROUNDED and to_a.normalized().dot(to_c.normalized()) > 0.6
			var cut := minf(6.0, minf(to_a.length(), to_c.length()) * (0.55 if sharp else 0.4))
			blunt.append([here + to_a.normalized() * cut, "w"])
			blunt.append([here + to_c.normalized() * cut, "w"])
		else:
			blunt.append(corners[bi])
	return [blunt, gates]


## Roads that meet within three metres of a gate at `at`: [the gate's place, its facing], or [] where a single road goes through.
## One in and one out: on the road that leads in, square to the way through. Several in and one out (or one in and several out): no
## gate can face them all, so it stands clear of the junction, on the one.
static func meeting(all: Array, at: Vector2, c: Vector2) -> Array:
	var out_n := (at - c).normalized()
	var ins: Array = []                                 # [how far in, the point there, the way]
	var outs: Array = []
	for w: PackedVector2Array in all:
		if SettlementPlanner.poly_dist(at, w) > 3.0:
			continue
		var k := Build._along(w, at)
		for e: float in [maxf(k - 8.0, 0.0), minf(k + 8.0, SettlementPlanner.poly_len(w))]:
			var p: Vector2 = SettlementPlanner.poly_at(w, e)[0]
			var o := (p - at).dot(out_n)
			if o < -3.5:
				ins.append([-o, p, w])
			elif o > 3.5:
				outs.append([o, p, w])
	if ins.is_empty() or outs.is_empty() or ins.size() + outs.size() < 2 or (ins.size() == 1 and outs.size() == 1 and ins[0][2] == outs[0][2]):
		return []
	if (ins.size() > 1) != (outs.size() > 1):
		var one: Array = outs[0] if outs.size() == 1 else ins[0]
		var way: PackedVector2Array = one[2]
		var k1 := Build._along(way, at)
		var sg := 1.0 if Build._along(way, one[1]) > k1 else -1.0
		var on1: Vector2 = SettlementPlanner.poly_at(way, clampf(k1 + sg * 7.0, 0.0, SettlementPlanner.poly_len(way)))[0]
		var d1 := way_dir(way, on1)
		return [on1, d1 if d1.dot(out_n) > 0.0 else -d1]
	ins.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	outs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return [SettlementPlanner.poly_at(ins[0][2], Build._along(ins[0][2], at))[0], ((outs[0][1] as Vector2) - (ins[0][1] as Vector2)).normalized()]


## A way's direction about a point of it, over the six metres either side: a gate squares to the road, not to one bend.
static func way_dir(way: PackedVector2Array, at: Vector2) -> Vector2:
	var k := Build._along(way, at)
	var a: Vector2 = SettlementPlanner.poly_at(way, maxf(k - 6.0, 0.0))[0]
	var b: Vector2 = SettlementPlanner.poly_at(way, minf(k + 6.0, SettlementPlanner.poly_len(way)))[0]
	return (b - a).normalized()


## A workshop the ring would run through (between a gate's own run and the next corner it cuts straight across) is gone round: the wall
## steps out before it and back behind it.
static func _round_works(b: Build, corners: Array) -> Array:
	var out: Array = []
	for i in corners.size():
		out.append(corners[i])
		var a: Vector2 = corners[i][0]
		var c: Vector2 = corners[(i + 1) % corners.size()][0]
		var L := a.distance_to(c)
		if L < 7.0 or String(corners[i][1]).begins_with("g") and String(corners[i][1]) == String(corners[(i + 1) % corners.size()][1]):
			continue
		var t := (c - a) / L
		var nv := Vector2(t.y, -t.x)
		if nv.dot((a + c) * 0.5 - b.g.c) < 0.0:
			nv = -nv
		var lo := INF
		var hi := -INF
		var off := 0.0
		var deep := 0.0
		for bd: Dictionary in b.buildings:
			for fr: Rect2 in foot_of(bd):
				if rect_seg_dist(fr, a, c) >= 1.6:
					continue
				for v: Vector2 in [fr.position, fr.end, Vector2(fr.position.x, fr.end.y), Vector2(fr.end.x, fr.position.y)]:
					lo = minf(lo, (v - a).dot(t))
					hi = maxf(hi, (v - a).dot(t))
					off = maxf(off, (v - a).dot(nv))
					deep = minf(deep, (v - a).dot(nv))
		if lo >= hi:
			continue
		lo = clampf(lo - 1.5, 2.0, L - 4.0)
		hi = clampf(hi + 1.5, lo + 2.0, L - 2.0)
		var p1 := a + t * lo + nv * (off + 2.4)
		var p2 := a + t * hi + nv * (off + 2.4)
		if not _wet(b.g.cx.design, p1, 3.0) and not _wet(b.g.cx.design, p2, 3.0):
			out.append([p1, ""])
			out.append([p2, ""])
			continue
		# The water is too near before it: the wall passes behind, and the workshop stands outside on the bank, as one that lives by the water does.
		p1 = a + t * lo + nv * (deep - 2.4)
		p2 = a + t * hi + nv * (deep - 2.4)
		if b.buildings.all(func(bw: Dictionary) -> bool:
			return String(bw["role"]) == "home" or foot_of(bw).all(func(f2: Rect2) -> bool: return minf(rect_seg_dist(f2, a, p1), minf(rect_seg_dist(f2, p1, p2), rect_seg_dist(f2, p2, c))) >= 1.4)):
			out.append([p1, ""])
			out.append([p2, ""])
	return out


const SCRAP_PIECES := 6                 # of an old wall broken through by its town, a stretch of fewer pieces with no gate in it was carted off
const SPIKE_M := 7.5
const KEEP_SIDE_HOMES := 8
const OLD_BY_M := 11.0                  # an old wall nearer than this to the new one is gone
const SCRAP_BY_M := 8.0                 # pieces nearer than this are one stretch

## The pieces of an old wall without the stretches too short to be told for a wall, and without the spikes where it ran out to a gate
## and back beside itself.
static func no_scraps(all: Array) -> Array:
	var pieces := all.filter(func(p: Dictionary) -> bool:
		return bool(p["gate"]) or not all.any(func(q: Dictionary) -> bool:
			var off := (q["pos"] as Vector2) - (p["pos"] as Vector2)
			return off.length() < SPIKE_M and off.length() > 0.1 and absf(off.dot(p["dir"])) > 1.6 and absf((q["dir"] as Vector2).dot(p["dir"])) > 0.7))
	var of := PackedInt32Array()
	of.resize(pieces.size())
	of.fill(-1)
	var many := {}
	for i in pieces.size():
		if of[i] >= 0:
			continue
		var todo := PackedInt32Array([i])
		of[i] = i
		many[i] = 0
		while not todo.is_empty():
			var a := todo[todo.size() - 1]
			todo.remove_at(todo.size() - 1)
			many[i] += SCRAP_PIECES if bool(pieces[a]["gate"]) else 1
			for b in pieces.size():
				if of[b] < 0 and (pieces[a]["pos"] as Vector2).distance_to(pieces[b]["pos"]) < SCRAP_BY_M:
					of[b] = i
					todo.append(b)
	var out: Array = []
	for k in pieces.size():
		if int(many[of[k]]) >= SCRAP_PIECES:
			out.append(pieces[k])
	return out


const GATE_BY_M := 12.0
const WAY_MOST_M := 8.4                # a way through the wall without a gate is no wider than this
const WING_MOST_M := 14.0


## Where a road goes through the ring without a gate and at a slant, the opening along the wall would be twice the road's width: the wall
## goes on beside the road from either end until the two stand square across it. `pieces`: the ring in its order; `stopped`: what is in
## the way at a place ("road", "house", "water" or ""); `miss`: told of an opening that could not be narrowed.
static func square_on(pieces: Array, seg: float, stopped: Callable, miss: Callable) -> Array:
	var out: Array = []
	for i in pieces.size():
		var p: Dictionary = pieces[i]
		var q: Dictionary = pieces[(i + 1) % pieces.size()]
		out.append(p)
		var a := Vector2.ZERO
		var c := Vector2.ZERO
		var wide := INF
		for e1: Vector2 in SettlementAudit.ends(p):
			for e2: Vector2 in SettlementAudit.ends(q):
				if e1.distance_to(e2) < wide:
					wide = e1.distance_to(e2)
					a = e1
					c = e2
		if wide <= WAY_MOST_M or wide > 40.0 or not range(1, int(wide)).any(func(m: int) -> bool: return stopped.call(a.move_toward(c, float(m))) == "road"):
			continue
		var wings_a := _wings(a, c - a, stopped)
		var wings_c := _wings(c, a - c, stopped)
		var best := INF
		var pair: Array = []
		for wa: Vector2 in wings_a:
			for wc: Vector2 in wings_c:
				var cost := wa.distance_to(a) + wc.distance_to(c)
				if cost < best and wa.distance_to(wc) <= WAY_MOST_M:
					best = cost
					pair = [[a, wa], [wc, c]]
		if pair.is_empty():
			miss.call("open_road")
			continue
		for w: Array in pair:
			var long := (w[0] as Vector2).distance_to(w[1])
			if long < 0.5:
				continue
			var t := ((w[1] as Vector2) - (w[0] as Vector2)) / long
			var nv := Vector2(t.y, -t.x)
			if nv.dot((p["dir"] as Vector2) + (q["dir"] as Vector2)) < 0.0:
				nv = -nv
			var n := maxi(1, int(roundf(long / seg)))
			for k in n:
				out.append({"gate": false, "pos": (w[0] as Vector2) + t * long * (float(k) + 0.5) / float(n), "dir": nv, "sx": long / float(n) / seg})
	return out


## Where a piece of wall from `from` may reach with nothing in its way, `to` being more or less the way it goes; `from` itself first.
static func _wings(from: Vector2, to: Vector2, stopped: Callable) -> Array[Vector2]:
	var out: Array[Vector2] = [from]
	for turn in range(-15, 16):
		var t := to.normalized().rotated(deg_to_rad(float(turn) * 6.0))
		var m := 0.5
		while m <= WING_MOST_M and stopped.call(from + t * m) == "":
			if is_equal_approx(m, roundf(m)):
				out.append(from + t * m)
			m += 0.5
	return out


## `within` (the number its pieces begin with): a wall inside the town, which is broken through for every street that has no gate in it.
const PART_LEAST_M := 1.0              # no shorter piece of wall is built

## The stretches [from, to] in metres of a piece `long` metres long on which nothing stands (`stopped`: what is in the way at so many metres).
static func clear_parts(long: float, stopped: Callable) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var from := -1.0
	var n := int(floorf(long / 0.25))
	for k in n + 1:
		var m := long if k == n else float(k) * 0.25
		var bad: bool = stopped.call(m)
		if not bad and from < 0.0:
			from = m
		if from >= 0.0 and (bad or k == n):
			var to := m - 0.25 if bad else m
			if to - from >= PART_LEAST_M:
				out.append(Vector2(from, to))
			from = -1.0
	return out


static func _ring_of(b: Build, poly0: PackedVector2Array, wr: Dictionary, ms: Array, gone: float, salt: int, within := 0) -> Array:
	var g := b.g
	var cx := g.cx
	var out: Array = []
	var rc0 := ring_corners(g, poly0, wr, ms, works_of(b) if within == 0 else [])
	var corners: Array = rc0[0]
	if within == 0 and cx.design.country_rev >= RegionSwitch.TOWNED:
		corners = _round_works(b, corners)
	var gates: Array = rc0[1]
	var seg := float(wr.get("segment_m", 8.0))           # a run as it is grown, end to end
	var relief := float(wr.get("relief_m", 4.0))
	var n := corners.size()
	var id := within
	for st: Dictionary in (b.streets if within == 0 else []):                    # each street to one gate: the one it runs through, else the nearest
		if not bool(st.get("main", false)) or bool(st["real"]):
			continue
		var sp0: PackedVector2Array = st["points"]
		var its := gates.duplicate()
		its.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
			var dp := SettlementPlanner.poly_dist(p["pos"], sp0)
			var dq := SettlementPlanner.poly_dist(q["pos"], sp0)
			return dp < dq if absf(dp - dq) > 0.01 else (p["pos"] as Vector2).x < (q["pos"] as Vector2).x)
		if its.is_empty():
			continue
		var gt3: Dictionary = its[0]
		var sp: PackedVector2Array = st["points"]
		if SettlementPlanner.poly_dist(gt3["pos"], sp) < 1.5 or (sp[sp.size() - 1] as Vector2).distance_to(gt3["pos"]) < 30.0 and ((gt3["pos"] as Vector2) - g.c).normalized().dot(st["dir"]) > 0.98:
			if sp[sp.size() - 1].distance_to(g.c) < (gt3["pos"] as Vector2).distance_to(g.c) + 3.0:
				if SettlementPlanner.poly_dist(gt3["pos"], sp) >= 1.5:
					# A gate beside its end, not on it: the street stops short of the wall, and turns to the gate if no house stands there.
					var over := _crossing(PackedVector2Array(corners.map(func(co: Array) -> Vector2: return co[0])), sp)
					if not over.is_empty():
						sp = SettlementPlanner._cut(sp, maxf(Build._along(sp, over[0]) - 5.0, 8.0))
					var straight := sp0[sp0.size() - 1]
					var inner := (gt3["pos"] as Vector2) - (gt3["dir"] as Vector2) * 8.0
					sp = SettlementPlanner._cut(sp, maxf(minf(SettlementPlanner.poly_len(sp), Build._along(sp, inner) - 5.0), 8.0))      # and turns there, not back
					if not b.house_on(sp[sp.size() - 1], inner, float(st["half_width"])) and not b.house_on(inner, gt3["pos"], float(st["half_width"])):
						sp.append(inner)
					elif straight.distance_to(gt3["pos"]) > 0.5 and straight.distance_to(g.c) < (gt3["pos"] as Vector2).distance_to(g.c) and not b.house_on(straight, gt3["pos"], float(st["half_width"])):
						sp = sp0.duplicate()                 # not squarely, but it gets there: as it was going, by the houses that stand along it
						if cx.design.country_rev >= RegionSwitch.QUARTERED:
							sp.append(gt3["pos"])               # ... and through its middle, not through the wall beside it
					else:
						st["points"] = sp
						st["whole"] = true
						continue
				sp.append((gt3["pos"] as Vector2) + (gt3["dir"] as Vector2) * 4.0)
				st["points"] = sp
			st["whole"] = true
	if within == 0 and cx.design.country_rev >= RegionSwitch.TOWNED:
		# A gate made for a street of the town that could not be brought to it (houses stand between) leads nowhere: the wall runs on there.
		for lone: Dictionary in gates:
			var at_it := func(w: PackedVector2Array) -> bool: return SettlementPlanner.poly_dist(lone["pos"], w) < 1.5
			if b.streets.any(func(st5: Dictionary) -> bool: return at_it.call(st5["points"])) or cx.design.plan.get("roads", []).any(func(r5: Dictionary) -> bool: return at_it.call(r5["points"])):
				continue
			var less := ms.filter(func(m5: Dictionary) -> bool:
				var w5: PackedVector2Array = (m5["points"] as PackedVector2Array).duplicate()
				w5.append(w5[w5.size() - 1] + (m5["dir"] as Vector2) * 60.0)
				return bool(m5["real"]) or SettlementPlanner.poly_dist(lone["pos"], w5) > 3.0)
			if less.size() < ms.size():
				cx.miss("gate_alone")
				return _ring_of(b, poly0, wr, less, gone, salt, within)
	# ---- the pieces first, then their heights: each on its ground, no neighbour more than half a metre off, so the wall's
	# head runs level or steps a course at a time; the ground is made up under the low ones.
	var plan_p: Array = []
	var bank: Array[Vector2] = []            # where the wall meets water
	var bank_in := {}                        # ... and which way from there it runs on dry
	var was_by := false
	var lined := by_line(g, gates)
	for i in n:
		var a: Vector2 = corners[i][0]
		var c: Vector2 = corners[(i + 1) % n][0]
		var e := c - a
		var L := e.length()
		if L < 0.5:
			continue
		var t := e / L
		var nv := Vector2(t.y, -t.x)
		if nv.dot((a + c) * 0.5 - g.c) < 0.0 and not lined:
			nv = -nv
		if String(corners[i][1]).begins_with("g") and String(corners[i][1]) == String(corners[(i + 1) % n][1]):
			var gt2: Dictionary = gates[String(corners[i][1]).trim_prefix("g").to_int()]
			plan_p.append({"gate": true, "pos": gt2["pos"], "dir": gt2["dir"], "sx": 1.0})
			continue
		var runs := maxi(1, int(round(L / seg)))
		var sl := L / float(runs)
		for k in runs:
			var mid := a + t * sl * (float(k) + 0.5)
			if within > 0 and cx.design.country_rev >= RegionSwitch.TOWNED:
				# Where the new wall goes by within a street's width the old one was pulled down for its stones, and ends in a tower.
				var gone_by := b.wall_recs.any(func(w3: Dictionary) -> bool: return String(w3["side"]) != "corner" and (w3["pos"] as Vector2).distance_to(mid) < OLD_BY_M)
				if gone_by != was_by and not (i == 0 and k == 0):
					var end3 := mid - t * sl * 0.5
					bank.append(end3)
					bank_in[end3] = -t if gone_by else t
				was_by = gone_by
				if gone_by:
					continue
			if gone > 0.0 and RealmRng.draw_f01(cx.s, cx.ent, C_WALL, 500 + salt + i * 40 + k) < gone:
				continue
			if within > 0 and (g.street_hit(Rect2(mid - Vector2(0.5, 0.5), Vector2.ONE), sl * 0.5) or b.house_on(mid - t * sl * 0.5, mid + t * sl * 0.5, 0.4)):
				continue
			# At the water the wall runs on to the bank and ends in a tower: a run half in the water is cut to its dry part.
			var e0 := mid - t * sl * 0.5
			var e1 := mid + t * sl * 0.5
			var w0 := _open_water(cx.design, e0, 2.5)
			var w1 := _open_water(cx.design, e1, 2.5)
			if w0 and w1:
				continue
			if not w0 and not w1 and cx.design.country_rev >= RegionSwitch.QUARTERED and [0.05, 0.5, 0.95].any(func(u: float) -> bool: return _open_water(cx.design, e0.lerp(e1, u), 2.5)):
				# A brook runs through under the piece, both its ends dry: the wall comes to either bank and ends there in a tower.
				for ends: Array in [[e0, e1], [e1, e0]]:
					var to := 0.0
					while not _open_water(cx.design, (ends[0] as Vector2).lerp(ends[1], (to + 0.5) / sl), 2.5):
						to += 0.5
					bank.append((ends[0] as Vector2).lerp(ends[1], to / sl))
					bank_in[bank[-1]] = ((ends[0] as Vector2) - (ends[1] as Vector2)).normalized()
					if to >= 1.0:
						plan_p.append({"gate": false, "pos": (ends[0] as Vector2).lerp(ends[1], to * 0.5 / sl), "dir": nv, "sx": to / seg})
				continue
			if w0 or w1:
				var dry := e1 if w0 else e0
				var far := e0 if w0 else e1
				var at := 0.0
				while at < sl and not _open_water(cx.design, dry.lerp(far, at / sl), 2.5):
					at += 0.5
				at = maxf(at - 0.5, 0.0)
				bank.append(dry.lerp(far, at / sl))
				bank_in[bank[-1]] = (dry - far).normalized()
				if at < 1.0:
					continue
				plan_p.append({"gate": false, "pos": dry.lerp(far, at * 0.5 / sl), "dir": nv, "sx": at / seg})
				continue
			var met := ""
			if within == 0 and cx.design.country_rev >= RegionSwitch.TOWNED:
				met = b.stops_wall(mid)
				for e4: Vector2 in ([e0, e1] if met == "" else []):      # ... or one that lies under an end of it, where no gate is near
					if b.stops_wall(e4) == "road" and not gates.any(func(g4: Dictionary) -> bool: return (g4["pos"] as Vector2).distance_to(e4) < GATE_BY_M):
						met = "road"
			if met != "":
				# What would refuse the whole piece (a road that passes without a gate, a work's corner) takes only its own width of it.
				cx.miss("cut_" + met)
				for part: Vector2 in clear_parts(sl, func(m9: float) -> bool: return b.stops_wall(e0 + t * m9) != ""):
					plan_p.append({"gate": false, "pos": e0 + t * (part.x + part.y) * 0.5, "dir": nv, "sx": (part.y - part.x) / seg})
				continue
			plan_p.append({"gate": false, "pos": mid, "dir": nv, "sx": sl / seg})
	if within == 0 and cx.design.country_rev >= RegionSwitch.TOWNED:
		plan_p = square_on(plan_p, seg, func(p11: Vector2) -> String: return "water" if _open_water(cx.design, p11, 2.5) else b.stops_wall(p11), cx.miss)
	var old_wall := within > 0 and cx.design.country_rev >= RegionSwitch.TOWNED
	if old_wall:
		plan_p = no_scraps(plan_p)
		for bi in bank.size():                     # where no tower can stand at its end (a house, a road, the water) it ends a piece sooner
			for _shorter in 4:
				var in3: Vector2 = bank_in[bank[bi]]
				if [0.0, 1.0, 2.0, 3.0].any(func(k3: float) -> bool: return b.room_for_tower(bank[bi] + in3 * k3)):
					break
				var end4 := bank[bi]
				plan_p = plan_p.filter(func(p4: Dictionary) -> bool: return bool(p4["gate"]) or (p4["pos"] as Vector2).distance_to(end4 + in3 * seg * 0.5) > seg * 0.5)
				bank[bi] = end4 + in3 * seg
				bank_in[bank[bi]] = in3
	var ys: Array = []
	var beds := {}
	for pp: Dictionary in plan_p:
		var yv: Variant = maxf(float(cx.level(Rect2((pp["pos"] as Vector2) - Vector2(2, 2), Vector2(4, 4)), 30.0)), cx.design.water_at((pp["pos"] as Vector2).x, (pp["pos"] as Vector2).y) + 0.25)      # through a pool, on a bank over it
		if bool(pp["gate"]):
			# A gate's floor lies on its road's bed: lower, and the road's verge would grow through it.
			var bed := PackedFloat64Array()
			bed.resize(RegionDesign.O_N)
			cx.design._road((pp["pos"] as Vector2).x, (pp["pos"] as Vector2).y, bed)
			if bed[RegionDesign.O_ROAD] < 1.0:
				yv = bed[RegionDesign.O_BED]
				# (within ten metres of the river the road keeps its own bed: where that begins just outside, the floor is level with it)
				var on_bed: Vector2 = pp["pos"]
				for q10 in range(0, 10):
					var out10: Vector2 = (pp["pos"] as Vector2) + (pp["dir"] as Vector2) * float(q10)
					if cx.design._query_river_info(out10.x, out10.y).x <= 10.0:
						on_bed = out10
						break
				var laid := cx.design.graded_bed(on_bed)
				var laid1 := laid if is_finite(laid) else cx.design.graded_bed(pp["pos"])
				var fine := cx.design.country_rev >= RegionSwitch.TOWNED and cx.design._query_river_info((pp["pos"] as Vector2).x, (pp["pos"] as Vector2).y).x <= 10.0 and absf(snappedf(laid1, 0.25) - laid1) > 0.06      # by the river the road keeps its bed, and cannot come to meet the floor
				beds[ys.size()] = snappedf(laid1, 0.125 if fine else 0.25)      # what lies on the road there; RegionSites._gate_ways lays the way through to it
			else:
				beds[ys.size()] = snappedf(SettlementPlanner._street_y(cx, {"real": false}, pp["pos"]), 0.25)
		ys.append(float(yv))
	# The wall follows the hill, WALL_STEP at most from one piece to the next, and comes down to its gates: a gate keeps its road's
	# height, and what stands beside it is dug in or banked up to that. (At half a metre a piece, and gates lifted with the rest, a
	# wall round a slope carried the hill's top along with it, on a dike of its own seven metres high.)
	# Two gates so near each other, and so far apart in height, that no wall could step from one to the other: each gives half way
	# (their streets run up or down to them, RegionSites._gate_ways).
	var gate_i: Array = beds.keys()
	gate_i.sort()
	for _give in 4:
		for e8 in gate_i.size():
			var ga: int = gate_i[e8]
			var gb: int = gate_i[(e8 + 1) % gate_i.size()]
			if ga == gb:
				continue
			var span := WALL_STEP * float(posmod(gb - ga, ys.size()))
			var over := absf(float(beds[ga]) - float(beds[gb])) - span
			if over > 0.0:
				var half := ceilf(over * 2.0) * 0.25 * signf(float(beds[gb]) - float(beds[ga]))
				# (a road on the river's bank keeps its bed, RegionDesign.give_ground: a gate on one cannot give, the other gives for both)
				var fa := _by_river(cx.design, plan_p[ga]["pos"])
				var fb := _by_river(cx.design, plan_p[gb]["pos"])
				beds[ga] = float(beds[ga]) + (half if fa == fb else 0.0 if fa else half * 2.0)
				beds[gb] = float(beds[gb]) - (half if fa == fb else 0.0 if fb else half * 2.0)
	for q8: int in beds:
		ys[q8] = beds[q8]
	for _ease in ys.size():
		for q5 in ys.size():
			if not beds.has(q5):
				ys[q5] = maxf(float(ys[q5]), ceilf((maxf(float(ys[(q5 + 1) % ys.size()]), float(ys[(q5 + ys.size() - 1) % ys.size()])) - WALL_STEP) * 4.0) * 0.25)
	for q9: int in beds:
		for off in range(1, ys.size()):
			for q10: int in [(q9 + off) % ys.size(), (q9 - off + ys.size()) % ys.size()]:
				if not beds.has(q10):
					ys[q10] = minf(float(ys[q10]), floorf((float(beds[q9]) + WALL_STEP * float(off)) * 4.0) * 0.25)
	for q6 in plan_p.size():
		var pc: Dictionary = plan_p[q6]
		var isg := bool(pc["gate"])
		if b.wall_part(String(wr.get("gate" if isg else "segment", "")), "town" if isg else String(wr.get("segment_variant", "")), pc["pos"], pc["dir"], float(pc["sx"]), relief,
				isg, "gate" if isg else "run", out, id, [] if isg else wr.get("run_half", [4.0, 1.6]), null, float(beds.get(q6, snappedf(float(ys[q6]), 0.25)))):
			id += 1
	var tower_y := func(p7: Vector2) -> float:
		var best := INF
		var yb := 0.0
		for q7 in plan_p.size():
			if (plan_p[q7]["pos"] as Vector2).distance_to(p7) < best:
				best = (plan_p[q7]["pos"] as Vector2).distance_to(p7)
				yb = snappedf(float(ys[q7]), 0.25)
		return yb
	# ---- towers where the wall turns, and along its long faces
	if String(wr.get("tower", "")) != "":
		var tw_at: Array[Vector2] = []
		for bk0 in bank:
			if not tw_at.all(func(q8: Vector2) -> bool: return q8.distance_to(bk0) >= 5.0):
				continue
			if old_wall and not out.any(func(q9: Dictionary) -> bool: return String(q9["side"]) != "corner" and (q9["pos"] as Vector2).distance_to(bk0) < SCRAP_BY_M):
				continue                                   # what came down to the water here was a scrap
			for back: float in ([0.0, 1.0, 2.0, 3.0, 4.0] if cx.design.country_rev >= RegionSwitch.TOWNED else [0.0]):      # where the water's edge will not have it, a step or two up the wall
				var bk: Vector2 = bk0 + (bank_in[bk0] as Vector2) * back
				if b.wall_part(String(wr["tower"]), "", bk, (bk - g.c).normalized(), 1.0, relief + 1.0, false, "corner", out, id, [], null, tower_y.call(bk)):
					id += 1
					tw_at.append(bk)
					break
		for i2 in n:
			if String(corners[i2][1]).begins_with("g"):
				continue
			var p2: Vector2 = corners[i2][0]
			var e1 := (p2 - (corners[(i2 + n - 1) % n][0] as Vector2)).normalized()
			var e2 := ((corners[(i2 + 1) % n][0] as Vector2) - p2).normalized()
			if old_wall and not out.any(func(q5: Dictionary) -> bool: return String(q5["side"]) != "corner" and (q5["pos"] as Vector2).distance_to(p2) < SCRAP_BY_M):
				continue                                   # no tower of the old wall where nothing of the wall is left
			if gates.any(func(q3: Dictionary) -> bool: return (q3["pos"] as Vector2).distance_to(p2) < 9.0) or tw_at.any(func(q4: Vector2) -> bool: return q4.distance_to(p2) < 7.0):
				continue
			var face := Vector2(e1.y + e2.y, -e1.x - e2.x).normalized()
			if face.dot(p2 - g.c) < 0.0:
				face = -face
			if b.wall_part(String(wr["tower"]), "", p2, face, 1.0, relief + 1.0, false, "corner", out, id, [], null, tower_y.call(p2)):
				id += 1
				tw_at.append(p2)
	return out


## Sorts directions round the circle without trigonometry.
static func _angle_key(v: Vector2) -> float:
	var l := absf(v.x) + absf(v.y)
	if l <= 0.0:
		return 0.0
	var p := v.x / l
	return 1.0 - p if v.y >= 0.0 else 3.0 + p


# ------------------------------------------------------------------ building it

class Build:
	extends RefCounted
	var space := {}                       # its square (MarketPlace.space), in a country whose villages have shapes
	var g: Ground
	var r: Dictionary
	var cr: Dictionary
	var sid := ""
	var wealth := 0
	var plots: Dictionary
	var style: Dictionary
	var streets: Array = []
	var districts: Array = []
	var close := false                   # a town of quarters (TownQuarters): house by house along its ways
	var pull := 1.0
	var reach := 50.0
	var buildings: Array = []
	var fields: Array = []
	var lamps: Array = []
	var grounds: Array[Rect2] = []
	var yards := PackedVector2Array()    # what else its wall goes round (TownQuarters.within)
	var pwork: Array = []
	var wall_recs: Array = []
	var wall_poly := PackedVector2Array()
	var own_ground := PackedVector2Array()    # where the streets are the town's to lay: within its wall, or its outline
	var inner_r := 0.0
	var looks: Array = []                # oldest first
	var old_since := 0
	var boom_since := 0
	var burned_since := 0
	var burned_d := ""
	var rebuilt: Dictionary = {}
	var ash_p := 0.0
	var tier_rules: Dictionary = {}
	var dwealth: Dictionary = {}
	var last_spot := {}                  # where the last one was raised (Quarter)
	var used := {}                       # street index -> [least, most] metres built along it

	func district_at(p: Vector2) -> String:
		return SettlementTown.district_at(districts, p, pull)

	# -------------------------------------------------------------- looks and age

	func setup_looks(pf: Dictionary, tr: Dictionary, cplan: Dictionary, s: int, ent: int) -> void:
		var own := cr                        # a people that builds with what the land gives: logs in the snow, lime and clay under the sun
		if not lk.has("adapt") or LookKnobs.num(lk, "adapt") >= 0.4:
			own = (cr.get("by_warmth", {}) as Dictionary).get(SettlementPlanner.land_warmth(String(style["biome"])), cr)
		looks = (own.get("looks", []) as Array).map(func(x: Array) -> Dictionary: return {"walls": String(x[0]), "roof": String(x[1])})
		if looks.is_empty():
			looks = SettlementPlanner.looks_for(r, String(style["biome"]), String(pf["trade"]), s, ent, lk, String(pf["culture"]))
		elif int(pf.get("kin", 0)) > 0:                  # another town of its people stands in this valley
			var turn := posmod(int(pf["kin"]), looks.size())
			looks = looks.slice(turn) + looks.slice(0, turn)
			if pf.has("land_wall"):
				looks.insert(1, {"walls": String(pf["land_wall"]), "roof": String((looks[0] as Dictionary)["roof"])})
			elif looks.size() > 2:
				looks.pop_back()
		if LookKnobs.num(lk, "variety") < 1.0 and not (own.get("looks", []) as Array).is_empty():
			looks = looks.slice(0, maxi(1, int(roundf(float(looks.size()) * LookKnobs.num(lk, "variety")))))
		var lk_b := LookKnobs.of_building(lk)
		if not lk_b.is_empty():
			style["k"] = lk_b
		dwealth = tr.get("district_wealth", {})
		rebuilt = own.get("rebuilt_look", tr.get("district_rebuilt_look", {}))
		for q0: Variant in cplan.get("quarters", []):
			var q: Dictionary = q0
			match String(q.get("name", "")):
				"old_core": old_since = int(q.get("since", 0))
				"boom_quarter": boom_since = int(q.get("since", 0))
				"burned_district": burned_since = maxi(burned_since, int(q.get("since", 0)))
		if burned_since != 0 and districts.size() > 1:
			burned_d = String((districts[districts.size() - 1] as Dictionary)["id"])
			# A recent sack still shows: shells among the rebuilt houses, fewer as the years go.
			ash_p = clampf(0.3 - 0.012 * float(int(cplan.get("year", 0)) - burned_since), 0.0, 0.3)

	var lk: Dictionary = {}               # LookKnobs: only the rules moved off their defaults
	var few := false                      # a hamlet: its houses take the looks in turn, no street of a kind

	## How rich a building stands: its people's wealth and its district's; content.contrast and content.variety pull it further.
	func _wealth_at(d: String, role: String, p: Vector2, n: int) -> int:
		var dw := int(dwealth.get(d, 0))
		if lk.has("contrast"):
			var contrast := LookKnobs.num(lk, "contrast")
			dw = int(roundf(float(dw) * contrast))
			if role == "home" and few and contrast > 1.0:
				# A hamlet has no districts: the houses nearest its heart stand richer, the last ones poorer.
				dw += int(roundf((0.5 - clampf(p.distance_to(g.c) / maxf(reach, 1.0), 0.0, 1.0)) * 2.0 * (contrast - 1.0) * 1.5))
		if role == "home" and LookKnobs.num(lk, "variety") > 1.0:
			dw += int(roundf((RealmRng.draw_f01(g.cx.s, g.cx.ent, C_LOOK, 12000 + n) * 2.0 - 1.0) * (LookKnobs.num(lk, "variety") - 1.0) * 1.2))
		return clampi(wealth + dw, 0, 3)

	## A house's look: the oldest looks at the heart, the newest at the rim; a share strays, as people rebuild.
	func look_at(p: Vector2, n: int) -> Dictionary:
		if looks.is_empty():
			return {}
		if few:
			return looks[n % looks.size()]
		var t := clampf(p.distance_to(g.c) / reach, 0.0, 0.999)
		var stray := RealmRng.draw_f01(g.cx.s, g.cx.ent, C_LOOK, n)
		var k := int(floor(t * float(looks.size())))
		if stray < 0.35:
			k = int(floor(stray / 0.35 * float(looks.size())))
		return looks[clampi(k, 0, looks.size() - 1)]

	## The form this people gives a type (rules town_cultures.swap: a temple is a stave hall to the fjordfolk).
	func form_of(type: String, model: String) -> String:
		var f := String((cr.get("swap", {}) as Dictionary).get(type, ""))
		if f != "" and (r["footprints"] as Dictionary).has(f):
			return f
		return String(StructureRegistry.model_of(StringName(model)))   # B8: a pack's type is raised as its model

	# -------------------------------------------------------------- one building

	func half_of(type: String, rot: int) -> Vector2:
		var fp: Array = (r["footprints"] as Dictionary).get(type, [3.6, 4.2])
		return SettlementPlanner._world_half(Vector2(float(fp[0]), float(fp[1])), rot)

	## Where a building of `type` would stand at `k` metres along street `si`, on `side`: {pos, rot, half, edge, nrm, tg, across}.
	func spot(si: int, k: float, side: float, type: String, setback: float) -> Dictionary:
		var st: Dictionary = streets[si]
		var pa: Array = SettlementPlanner.poly_at(st["points"], k)
		var tg: Vector2 = pa[1]
		var nrm := Vector2(-tg.y, tg.x) * side
		var hl := half_of(type, 0)
		# Its front square to the street, whatever way the street runs; where the street bends under it, to the street about it.
		var pb: Vector2 = SettlementPlanner.poly_at(st["points"], maxf(k - hl.x, 0.0))[0]
		var pc: Vector2 = SettlementPlanner.poly_at(st["points"], k + hl.x)[0]
		if pb.distance_to(pc) > 1.0 and (pc - pb).dot(tg) > 0.0:
			tg = (pc - pb).normalized()
			nrm = Vector2(-tg.y, tg.x) * side
		if maxf(absf(nrm.x), absf(nrm.y)) > 0.9994:          # two degrees off the world's axes is on them
			nrm = Vector2(signf(nrm.x), 0.0) if absf(nrm.x) > 0.5 else Vector2(0.0, signf(nrm.y))
			tg = Vector2(nrm.y, -nrm.x) * side
		var hw := float(st["half_width"])
		var p0: Vector2 = pa[0]
		if st.has("yard"):                       # round a quarter's yard the lane bends before the house: it stands clear of the bend
			var bend := 0.0
			for v: Vector2 in st["points"]:
				if absf((v - p0).dot(tg)) < hl.x + 1.0 and (v - p0).length() < hl.x + 4.0:
					bend = maxf(bend, (v - p0).dot(nrm))
			setback += bend
		if not g.cx.smooth and not SettlementCity.tool_no_verge:
			setback = maxf(setback, verge(hl, nrm, bool(st["real"]) or bool(st.get("main", false))))
		var pos := (p0 + nrm * (hw + setback + hl.y)).snapped(Vector2(0.125, 0.125))
		var wh := Vector2(absf(tg.x) * hl.x + absf(nrm.x) * hl.y, absf(tg.y) * hl.x + absf(nrm.y) * hl.y)
		return {"pos": pos, "side": int(side), "rot": SitePlan.quarter(-nrm), "dir": -nrm, "half": wh, "half_l": hl, "edge": p0 + nrm * hw, "nrm": nrm, "tg": tg, "across": hl.x, "e": hl.y, "setback": setback, "street": si, "k": k}

	## The least a hamlet's house stands back from its lane. There every house has a floor of its own height, and the ground
	## laid for a turned one is made of upright strips (foot_rects) whose corners reach out before its front: nearer than this
	## they lie on the lane, and no house of a people that builds close to the street found a place on a lane that runs aslant.
	static func verge(hl: Vector2, nrm: Vector2, on_main: bool) -> float:
		var across := hl.x - 0.15                 # as `fits` measures it
		var cell := across / float(maxi(2, int(ceil(across / 1.1))))
		return 2.0 * absf(nrm.x * nrm.y) * cell + (0.7 if on_main else 0.1) - 0.15 + 0.1

	## Does a house stand on the way from a to c?
	func house_on(a: Vector2, c: Vector2, hw: float) -> bool:
		for h: Dictionary in buildings:
			var p: Vector2 = h["pos"]
			var d := SettlementPlanner.in_world(h, Vector2(0, 1))
			var x := SettlementPlanner.in_world(h, Vector2(1, 0))
			var hl: Vector2 = SettlementPlanner.own_half(h)
			if SettlementCity.rect_seg_dist(Rect2(-hl, hl * 2.0), Vector2((a - p).dot(x), (a - p).dot(d)), Vector2((c - p).dot(x), (c - p).dot(d))) < hw + 0.05:
				return true
		return false

	var rows_of := {}                    # "street/side" -> its houses, [{pos, dir, rot, half_l}]
	var sight_from := Vector2(INF, INF)
	var sight_to: Array[Vector2] = []

	func fits(sp: Dictionary, gap: float, any_where := false, row := "") -> bool:
		SettlementPlanner._Ctx.spots += 1
		if row != "":
			# House against house along the row: their walls may meet, not cross.
			for m: Dictionary in rows_of.get(row, []):
				if (m["pos"] as Vector2).distance_to(sp["pos"]) < 24.0 and SettlementCity.crosses(m["pos"], m["dir"], m["half_l"], sp["pos"], sp["dir"], Vector2(float(sp["across"]), float(sp["e"])), -0.06):
					g.cx.miss("row")
					return false
		for tgt: Vector2 in sight_to:
			var w0: Vector2 = sp["half"]
			if SettlementCity.rect_seg_dist(Rect2((sp["pos"] as Vector2) - w0, w0 * 2.0), sight_from, tgt) < 1.0:
				g.cx.miss("sight")
				return false
		var wh: Vector2 = sp["half"]
		var foot := Rect2((sp["pos"] as Vector2) - wh, wh * 2.0)
		var cx := g.cx
		var hl: Vector2 = sp["half_l"]
		var dir: Vector2 = sp["dir"]
		if not g.all_free(SettlementCity.foot_rects(sp["pos"], hl, dir, gap), row):
			cx.miss("taken")
			return false
		if cx.smooth:
			if g.street_hit_turned(sp["pos"], dir, hl, 0.05):
				cx.miss("street")
				return false
		else:
			for fr in SettlementCity.foot_rects(sp["pos"], hl, dir, -0.15):
				if g.street_hit(fr, 0.1):
					cx.miss("street")
					return false
		if not any_where and not g.inside_rect(foot, 0.0):
			cx.miss("outline")
			return false
		if not cx.dry(foot):
			cx.miss("wet")
			return false
		var y: Variant = cx.level(foot.grow(1.0) if maxf(absf(dir.x), absf(dir.y)) > 0.999 else foot.grow(-0.6), 3.0)
		if y == null:
			cx.miss("relief")
			return false
		var door := (sp["pos"] as Vector2) + dir * hl.y
		if VillageShape.on(r) and not g.is_free(Rect2(door + dir * 0.75 - Vector2(0.4, 0.4), Vector2(0.8, 0.8))):      # one step out of the door stands a pen
			cx.miss("door")
			return false
		var sy := SettlementPlanner._street_y(cx, streets[int(sp["street"])], sp["edge"])
		if cx.smooth:
			y = sy                                      # its floor is its street's
		elif absf(float(y) - sy) > maxf(door.distance_to(sp["edge"]), 1.0) * float(plots["path_grade"]) + 0.6:
			cx.miss("grade")
			return false
		sp["y"] = float(y)
		sp["door"] = door
		return true

	func raise(sp: Dictionary, type: String, role: String, model: String, gap: float, extra: Dictionary = {}) -> Dictionary:
		var cx := g.cx
		var n := buildings.size()
		var pos: Vector2 = sp["pos"]
		var wh: Vector2 = sp["half"]
		var rot := int(sp["rot"])
		var y := float(sp["y"])
		var door: Vector2 = sp["door"]
		var edge: Vector2 = sp["edge"]
		var nrm: Vector2 = sp["nrm"]
		var si := int(sp["street"])
		var pads := PackedFloat64Array([pos.x, pos.y, 0.0, y, -1.0, wh.x + 1.0, wh.y + 1.0, 2.5])
		var path_pts := PackedVector2Array()
		var path_r := float(plots.get("path_half_m", 1.25))
		var inward := (pos - door).normalized()
		var pmat := float(F.Mat.DIRT)
		var hl: Vector2 = sp["half_l"]
		var deep := hl.y
		for k1 in range(mini(int(ceil(float(plots.get("path_inset_m", 4.0)))), int(floor(deep))), -1, -1):
			var pi := door + inward * float(k1)
			pads.append_array(PackedFloat64Array([snappedf(pi.x, 0.25), snappedf(pi.y, 0.25), path_r, y, pmat, 0.0, 0.0, 0.75]))
			path_pts.append(Vector2(snappedf(pi.x, 0.25), snappedf(pi.y, 0.25)))
		var plen := door.distance_to(edge)
		var steps := maxi(1, int(ceil(plen)))
		var sy := SettlementPlanner._street_y(cx, streets[si], edge)
		for k2 in range(1, steps + 1):
			var t := float(k2) / float(steps)
			var pp := door.lerp(edge, t)
			pads.append_array(PackedFloat64Array([snappedf(pp.x, 0.25), snappedf(pp.y, 0.25), path_r, snappedf(lerpf(y, sy, t), 0.25), pmat, 0.0, 0.0, 0.75]))
			path_pts.append(Vector2(snappedf(pp.x, 0.25), snappedf(pp.y, 0.25)))
		var grp := SettlementPlanner._group(cx, pos, si, 0.0)
		var bid := "%s_b%d" % [sid, n]
		if cx.design.country_rev >= RegionSwitch.TOWNED:      # a house taken down again leaves its number free, not another's
			var nr := n
			while buildings.any(func(o7: Dictionary) -> bool: return String(o7["id"]) == bid):
				nr += 1
				bid = "%s_b%d" % [sid, nr]
		var d := String(extra.get("district", district_at(pos)))
		var bst := style.duplicate()
		var w := _wealth_at(d, role, pos, n)
		bst["wealth"] = w
		if role == "home" and cx.design.country_rev >= RegionSwitch.TOWNED:
			bst["spots"] = 1                    # where its people's own things may stand (HomeSpots, HouseRecipe)
		var look := {}
		if (r["looks"]["models"] as Array).has(model):
			look = look_at(pos, n)
			if burned_d != "" and d == burned_d and role == "home" and not rebuilt.is_empty():
				var rw: Array = rebuilt.get("walls", ["brick"])
				var rr: Array = rebuilt.get("roofs", ["slate"])
				look = {"walls": String(rw[n % rw.size()]), "roof": String(rr[(n / 2) % rr.size()])}
				extra["quarter"] = "burned_district"
				extra["since"] = burned_since
				if RealmRng.draw_f01(cx.s, cx.ent, C_LOOK, 9000 + n) < ash_p:
					role = "ruin"                       # nobody lives in it
					bst["state"] = "burnt"
					extra["state"] = "burnt"
			if not look.is_empty():
				bst["look"] = look.duplicate()
		if maxf(absf((sp["dir"] as Vector2).x), absf((sp["dir"] as Vector2).y)) < 0.999:
			# a turned house: its ground as the strips under it, not the square round it (which would reach over the street)
			var strips := PackedFloat64Array()
			for fr: Rect2 in SettlementCity.foot_rects(pos, hl, sp["dir"], 0.4):
				var fc := fr.get_center()
				strips.append_array(PackedFloat64Array([fc.x, fc.y, 0.0, y, -1.0, fr.size.x * 0.5, fr.size.y * 0.5, 2.0]))
			strips.append_array(PackedFloat64Array([pos.x, pos.y, minf(hl.x, hl.y), y, -1.0, 0.0, 0.0, 2.0]))
			strips.append_array(pads.slice(8))
			pads = strips
		SettlementPlanner._pad(cx, grp, pads)
		var bseed := 101 + n * 13 + (cx.s % 89)
		var vary := role == "home"
		if vary:
			# Homes of one model, look and wealth share a few grown prefabs (SettlementVariants): a street of a kind, not
			# of one house.
			bseed = 101 + (absi(RealmRng.hash_string("%s|%s|%d" % [model, SettlementPlanner.model_key({"model": model, "look": look}), w])) % 997) * 13 + (cx.s % 89)
		var part := SettlementPlanner._part(cx, grp, bid, "structure", model, pos, rot, bseed, y, bst)
		HouseFill.tell(part, type, role)
		part["dir"] = sp["dir"]
		if role == "home" or role == "ruin":
			g.taker = "%d/%d" % [si, int(sp.get("side", 0))]
			(rows_of.get_or_add(g.taker, []) as Array).append({"pos": pos, "dir": sp["dir"], "rot": rot, "half_l": Vector2(float(sp["across"]), hl.y)})
		g.take_all(SettlementCity.foot_rects(pos, hl, sp["dir"], gap))
		g.taker = ""
		var row := {"id": bid, "type": type, "model": model, "look": look, "role": role, "pos": pos, "rot": rot, "dir": sp["dir"], "half_l": hl, "y": y, "half": wh,
			"door": door, "street": si, "group": grp, "edge": edge, "front": -nrm, "tangent": sp["tg"],
			"plot_depth": float(sp["setback"]) + 2.0 * float(sp["e"]) + float(plots["yard_depth_m"]), "plot_half": float(sp["across"]) + gap,
			"path": path_pts, "path_half_m": path_r, "yard": Rect2(), "field": Rect2(), "district": d}
		if cx.rows and (role == "home" or role == "ruin"):
			row["row"] = "%d/%d" % [si, int(sp.get("side", 0))]
			row["wall_l"] = Vector2(float(sp["across"]), hl.y)
		row.merge(extra, true)
		buildings.append(row)
		var u: Array = used.get(si, [INF, -INF])
		used[si] = [minf(float(u[0]), float(sp["k"]) - float(sp["across"])), maxf(float(u[1]), float(sp["k"]) + float(sp["across"]))]
		return row

	# -------------------------------------------------------------- compounds

	func compound(cp: Dictionary) -> void:
		var cx := g.cx
		var rule: Dictionary = cp["rule"]
		var rc: Rect2 = cp["rect"]
		var rot := int(cp["rot"])
		var p: Vector2 = cp["pos"]
		var h: Array = rule["half"]
		var lh := Vector2(float(h[0]), float(h[1]))
		var y := float(cp["y"]) if cp.has("y") else float(cx.level(rc.grow(1.0), float(rule.get("relief_m", 2.5))))
		grounds.append(rc)
		var gname := SettlementPlanner._group(cx, p, 0, 0.0)
		var wh := SettlementPlanner._world_half(lh, rot)
		var mat := float(int(F.Mat.get(String(rule.get("ground", "")), -1))) if String(rule.get("ground", "")) != "" else -1.0
		var garth := not space.is_empty() and String(rule.get("wall", "")) == "" and not (cp["items"] as Array).is_empty()      # a close is a garth of grass with ways to its doors, not a paved yard
		SettlementPlanner._pad(cx, gname, PackedFloat64Array([p.x, p.y, 0.0, y, -1.0 if garth else mat, wh.x, wh.y, 3.0]))
		if cp.has("mound"):
			_mound(cp, rc, gname)
		# its own way in, from the lane before its front to its heart: what stands inside faces it
		var lane_end := float(rule.get("way", -4.0))
		var way := PackedVector2Array([p + SitePlan.turn(rot, Vector2(0.0, lh.y + 1.5)), p + SitePlan.turn(rot, Vector2(0.0, lane_end))])
		if cp.has("mound"):                        # and on down the mound to the lane round its foot
			var up: Array = cp["mound"]["ways"][0]
			way[0] = (up[0] as Vector2) + (up[1] as Vector2) * (SeatPlan.WAY_FLAT + SeatPlan.way_m(cp["mound"], up) + 1.0)
		var lane := SettlementCity._lane(way, float(rule.get("way_half_m", 2.0)), 1)
		lane["court"] = String(cp["id"])
		if cp.has("mound"):
			lane["up"] = true                      # steeper than a street: its own slope is kept
		else:
			lane["y"] = y
		streets.append(lane)
		var si := streets.size() - 1
		g.add_street(lane, si)
		used[si] = [0.0, SettlementPlanner.poly_len(way)]
		var free_was := g.taken_cells
		g.taken_cells = {}                         # inside its own ground only its own things are in the way
		for it: Array in cp["items"]:
			var w: Dictionary = it[0]
			var row: Array = it[1]
			var type := String(w["type"])
			var model := String((rule.get("forms", {}) as Dictionary).get(type, form_of(type, type)))
			var brot := (rot + int(row[3])) & 3
			var hf := half_of(model, brot)
			var lpos := Vector2(float(row[1]), float(row[2]))
			var pos := SettlementPlanner._snap(p + SitePlan.turn(rot, lpos))
			var face := SitePlan.turn(brot, Vector2(0, 1))
			var fe := absf(face.x) * hf.x + absf(face.y) * hf.y
			var door := pos + face * fe
			var edge := SettlementCity._near_pt(door, way[0], way[1])
			var dl := door.distance_to(edge)
			edge = door.lerp(edge, clampf((dl - float(lane["half_width"])) / maxf(dl, 0.01), 0.0, 1.0))
			var tg := Vector2(-face.y, face.x)
			var sp := {"pos": pos, "rot": brot, "dir": face, "half_l": half_of(model, 0), "half": hf, "edge": edge, "nrm": -face, "tg": tg, "across": absf(tg.x) * hf.x + absf(tg.y) * hf.y,
				"e": fe, "setback": 1.0, "street": si, "k": 2.0, "y": y, "door": door}
			var extra := {"compound": String(cp["id"])}
			if rule.has("district") and not (rule["district"] as Array).is_empty():
				var dn := district_at(p)
				extra["district"] = dn
			if w.has("since"):
				extra["since"] = int(w["since"])
				extra["fate"] = w.get("fate", [])
			raise(sp, type, String(w.get("role", "work")), model, 0.3, extra)
			if garth and mat >= 0.0:
				var np := maxi(1, int(ceilf(door.distance_to(edge) / 1.0)))
				for q9 in np + 1:
					var pp9 := door.lerp(edge, float(q9) / float(np))
					SettlementPlanner._pad(cx, gname, PackedFloat64Array([pp9.x, pp9.y, 1.25, y, mat, 0.0, 0.0, 0.75]))
		g.taken_cells = free_was
		if not cp.has("rim"):
			g.take(rc.grow(0.5))
		var n := 0
		for pr: Array in rule.get("props", []):
			var pp := SettlementPlanner._snap(p + SitePlan.turn(rot, Vector2(float(pr[1]), float(pr[2]))))
			SettlementPlanner._part(cx, gname, "%s_k%s%d_%d" % [sid, String(cp["id"]), si, n], "structure" if String(pr[0]).begins_with("great_") else "prop", String(pr[0]), pp, (rot + (int(pr[3]) if pr.size() > 3 else 0)) & 3, 1 + n, y, {})["of"] = "compound"
			n += 1
		var wall := String(rule.get("wall", ""))
		if rule.has("ring"):
			for ring: Dictionary in [rule, rule.get("inner", {})]:
				_ring_ward(rule, ring, p, rot, y, cp)
		elif wall != "":
			_ward(rule, p, rot, lh, y)

	## The side of a castle's mound, turfed: from the line of its wall down to the town's own ground.
	func _mound(cp: Dictionary, rc: Rect2, gname: String) -> void:
		var cx := g.cx
		var mo: Dictionary = cp["mound"]
		var ring: PackedVector2Array = mo["ring"]
		var all := TownQuarters.box_of(SeatPlan.foot_of(mo)).merge(rc.grow(3.0)).grow(0.5)
		var foot := SeatPlan.foot_of(mo)
		for i in int(all.size.x / 1.5) + 1:
			for j in int(all.size.y / 1.5) + 1:
				var q := (all.position + Vector2(i, j) * 1.5).snapped(Vector2(0.25, 0.25))
				if not rc.grow(3.5).has_point(q) and not Geometry2D.is_point_in_polygon(q, foot):
					continue
				if Geometry2D.is_point_in_polygon(q, ring):
					continue
				var off := INF
				for k in ring.size():
					off = minf(off, SettlementPlanner.seg_dist(q, ring[k], ring[(k + 1) % ring.size()]))
				if off > 1.9:
					SettlementPlanner._pad(cx, gname, PackedFloat64Array([q.x, q.y, 1.6, cx.lay_y(q), float(F.Mat.MEADOW) + RegionPageField.LAND, 0.0, 0.0, 0.75]))

	## A seat's own line of wall (SeatPlan.spans), corner by corner: runs of about 8 m, its gates, a tower at each corner.
	func _ring_ward(rule: Dictionary, ring: Dictionary, p: Vector2, rot: int, y: float, cp: Dictionary) -> void:
		if not cp.has("gates"):
			cp["gates"] = []
			cp["walls"] = []
		var own: Array = cp["walls"]                   # (the town's own ring is told in the record's walls: this one with its seat)
		var id := 9000 + own.size()
		for sp: Array in SeatPlan.spans(ring, 7.4):
			var out_l: Vector2 = sp[1]
			var mid: Vector2 = sp[0]
			if bool(sp[3]):
				var gp := p + SitePlan.turn(rot, mid)
				wall_part(String(rule["gate"]), "town", gp, SitePlan.turn(rot, out_l), 1.0, 4.0, true, "ward", own, id, [], y)
				(cp["gates"] as Array).append([gp, SitePlan.turn(rot, out_l)])
				id += 1
				continue
			var along := Vector2(-out_l.y, out_l.x)
			var n := maxi(1, int(round(float(sp[2]) / 8.0)))
			var run := float(sp[2]) / float(n)
			for k in n:
				wall_part(String(rule["wall"]), "plain", p + SitePlan.turn(rot, mid + along * run * (float(k) + 0.5 - float(n) * 0.5)), SitePlan.turn(rot, out_l), run / 8.0, 4.0, false, "ward", own, id, [4.0, 1.6], y)
				id += 1
		if String(rule.get("tower", "")) != "":
			for q: Array in ring.get("ring", []):
				var cn := Vector2(float(q[0]), float(q[1]))
				wall_part(String(rule["tower"]), "", p + SitePlan.turn(rot, cn), SitePlan.turn(rot, Vector2(0, 1 if cn.y > 0.0 else -1)), 1.0, 4.0, false, "ward", own, id, [], y)
				id += 1

	## What the record of a place says of its seat: who serves in which house, where the arms hang, its gates.
	func seat_row(cp: Dictionary) -> Dictionary:
		var out := {"id": cp["id"], "rect": cp["rect"], "rot": cp["rot"]}
		if cp.has("rim"):
			out["rim"] = cp["rim"]
		if cp.has("mound"):
			out["mound"] = cp["mound"]
			out["rank"] = cp["rank"]
		var rule: Dictionary = cp["rule"]
		if not rule.has("serves"):
			return out
		var serves := {}
		for k: String in rule["serves"]:
			for bd: Dictionary in buildings:
				if String(bd.get("compound", "")) == String(cp["id"]) and String(bd["type"]) == String(rule["serves"][k]):
					serves[k] = bd["id"]
					break
		out.merge({"seat": String(style["culture"]), "serves": serves, "gates": cp.get("gates", []), "walls": cp.get("walls", []), "y": cp.get("y", 0.0),
			"arms": (rule["arms"] as Array).map(func(a: Array) -> Array: return [(cp["pos"] as Vector2) + SitePlan.turn(int(cp["rot"]), Vector2(float(a[0]), float(a[1]))), (int(cp["rot"]) + int(a[2])) & 3])})
		return out

	## A compound's own wall: runs of 8 m on its rim (its half sizes are whole runs), a gate in its front, towers at
	## its corners.
	func _ward(rule: Dictionary, p: Vector2, rot: int, lh: Vector2, y: float) -> void:
		var wall := String(rule["wall"])
		var inset := 2.0
		var hx := lh.x - inset
		var hy := lh.y - inset
		var id := 9000 + wall_recs.size()
		for side in 4:
			var out_l: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][side]
			var along := Vector2(-out_l.y, out_l.x)
			var L := (hx if out_l.x == 0.0 else hy) * 2.0
			var off := hy if out_l.x == 0.0 else hx
			var gate := side == 0 and String(rule.get("gate", "")) != ""
			var spans: Array = [[-L * 0.5, L * 0.5]]
			if gate:
				spans = [[-L * 0.5, -3.7], [3.7, L * 0.5]]
				wall_part(String(rule["gate"]), "town", p + SitePlan.turn(rot, out_l * off), SitePlan.turn(rot, out_l), 1.0, 4.0, true, "ward", wall_recs, id, [], y)
				id += 1
			for sp: Array in spans:
				var len0 := float(sp[1]) - float(sp[0])
				var n := maxi(1, int(round(len0 / 8.0)))
				for k in n:
					var m := along * (float(sp[0]) + len0 * (float(k) + 0.5) / float(n)) + out_l * off
					wall_part(wall, "plain", p + SitePlan.turn(rot, m), SitePlan.turn(rot, out_l), len0 / float(n) / 8.0, 4.0, false, "ward", wall_recs, id, [4.0, 1.6], y)
					id += 1
		if String(rule.get("tower", "")) != "":
			for cn: Vector2 in [Vector2(hx, hy), Vector2(-hx, hy), Vector2(hx, -hy), Vector2(-hx, -hy)]:
				wall_part(String(rule["tower"]), "", p + SitePlan.turn(rot, cn), SitePlan.turn(rot, Vector2(0, 1 if cn.y > 0.0 else -1)), 1.0, 4.0, false, "ward", wall_recs, id, [], y)
				id += 1

	## One piece of wall at any angle: its part (with `dir`, the way it faces, and `sx`, how far it is stretched along
	## the wall), its pads and its record. False when the ground will not have it.
	## Could a tower of the wall stand here? (what `wall_part` asks of its place)
	func room_for_tower(p: Vector2) -> bool:
		return not SettlementCity._open_water(g.cx.design, p, 2.5) and not g.region_road_near(p, 1.0) and not buildings.any(func(bb: Dictionary) -> bool:
			return (bb["pos"] as Vector2).distance_to(p) < 14.0 and SettlementCity.foot_of(bb).any(func(fr: Rect2) -> bool: return fr.intersects(Rect2(p - Vector2(1.2, 1.2), Vector2(2.4, 2.4)))))

	## What keeps a run of the wall from standing at `p`: "road" (one of the region's, without a gate here), "house" (a work or an inn: a
	## home gives way to the wall), or "" for nothing. wall_part asks the same.
	func stops_wall(p: Vector2) -> String:
		if g.region_road_near(p, 1.0):
			return "road"
		for bb: Dictionary in buildings:
			if String(bb["role"]) != "home" and (bb["pos"] as Vector2).distance_to(p) < 14.0:
				for fr2: Rect2 in SettlementCity.foot_of(bb):
					if fr2.intersects(Rect2(p - Vector2(1.2, 1.2), Vector2(2.4, 2.4))):
						return "house"
		return ""

	func wall_part(type: String, variant: String, p: Vector2, face: Vector2, sx: float, relief: float, gate: bool, side: String, out: Array, id: int,
			run_half: Array = [], at_y: Variant = null, ring_y: Variant = null) -> bool:
		if type == "":
			return false
		var own: Dictionary = cr.get("wall_swap", {})                               # a people's own wall, gate ("palisade:town") and tower
		type = String(own.get(type + ":" + variant, own.get(type, type)))
		var cx := g.cx
		var fp: Array = [0.9, 0.9] if CultureProps.has(type) else run_half if not run_half.is_empty() else (r["footprints"] as Dictionary).get(type, [4.0, 3.0])
		var h := Vector2(float(fp[0]) * sx, float(fp[1]))
		var t := Vector2(-face.y, face.x)
		var aabb := Vector2(absf(t.x) * h.x + absf(face.x) * h.y, absf(t.y) * h.x + absf(face.y) * h.y)
		var rc := Rect2(p - aabb, aabb * 2.0)
		if at_y == null:
			for q: Vector2 in ([p] if gate or side == "corner" else [p - t * h.x * 0.9, p, p + t * h.x * 0.9]):
				if SettlementCity._open_water(cx.design, q, 2.5):
					cx.miss("wall_wet")
					return false
			if not gate:
				# never across the region's roads that have no gate here (a path to a site keeps its gap)
				if g.region_road_near(p, 1.0):
					# A second way out beside a gate, too near it for a gatehouse of its own: the wall stops for it, square on.
					cx.miss("wall_road")
					return false
				for bb: Dictionary in buildings.duplicate():
					if (bb["pos"] as Vector2).distance_to(p) < 14.0:
						for fr2: Rect2 in SettlementCity.foot_of(bb):
							if fr2.intersects(Rect2(p - Vector2(1.2, 1.2), Vector2(2.4, 2.4))):
								if cx.design.country_rev >= RegionSwitch.TOWNED and String(bb["role"]) == "home" and id < 5000:      # the wall goes through, the home is not built
									buildings.erase(bb)
									break
								cx.miss("wall_house")
								return false
		var y: Variant = at_y if at_y != null else ring_y if ring_y != null else cx.level(Rect2(p - Vector2(2, 2), Vector2(4, 4)), relief)
		if y == null:
			cx.miss("wall_relief")
			return false
		var st := style
		if variant != "":
			st = style.duplicate()
			st["variant"] = variant
		var grp := SettlementPlanner._group(cx, p, 0, 0.0)
		var pads := PackedFloat64Array()
		var n := maxi(1, int(ceil(h.x / 1.5)))
		for k in range(-n + 1, n):
			var q2 := p + t * h.x * float(k) / float(n)
			pads.append_array(PackedFloat64Array([snappedf(q2.x, 0.25), snappedf(q2.y, 0.25), h.y + 0.4, float(y), -1.0, 0.0, 0.0, 2.0]))
		if at_y == null:
			SettlementPlanner._pad(cx, grp, pads)
		var rot := SitePlan.quarter(face)
		var part := SettlementPlanner._part(cx, grp, "%s_w%d" % [sid, id], "prop" if CultureProps.has(type) else "structure", type, p, rot, 211 + (cx.s % 53), float(y), st)
		part["dir"] = face
		part["of"] = "wall"
		part["sx"] = sx
		part["wall"] = "gate" if gate else "run"          # what it is, for the variants (SettlementPlanner.assign_variants)
		g.take(rc.grow(-0.5) if minf(aabb.x, aabb.y) > 1.0 else rc)
		out.append({"type": type, "pos": p, "rot": rot, "y": float(y), "gate": gate, "side": side, "half": aabb, "dir": face, "sx": sx})
		return true

	# -------------------------------------------------------------- works and homes

	## Puts one work on the best frontage: near its district's anchor (or the water it needs), a landmark and an inn on the
	## widest street or the square itself.
	## `anyhow`: the square's own frontage and the road outside will do too.
	func place_work(w: Dictionary, pf: Dictionary, anyhow := false) -> bool:
		var cx := g.cx
		var type := String(w["type"])
		var role := String(w["role"])
		var model := type
		if role == "inn" and type == _HamletTheme.settlement_lodging_type():   # theme-lint: ok (the building role every planner writes)
			var iv: Dictionary = pf.get("inn", {})   # theme-lint: ok (the building role every planner writes)
			if String(iv.get("model", "")) != "":
				model = String(iv["model"])
		model = form_of(type, model)
		var want := SettlementTown.district_of_type(type, districts)
		if want == "":
			want = String(w.get("district", ""))          # a workshop no quarter names stands in the craft quarter
		var aim := g.c
		for d: Dictionary in districts:
			if String(d["id"]) == want:
				aim = d["anchor"]
		var by_water := ((pf["trade_rec"] as Dictionary).get("work_by_water", []) as Array).has(type) or (tier_rules.get("water_works", []) as Array).has(type)
		var cand: Array = []
		var on_sq := (tier_rules.get("on_square", []) as Array).has(type)
		for si in streets.size():
			var st: Dictionary = streets[si]
			if st.has("court"):
				continue
			var sq_st := String(st.get("round", "")) == "square"
			if not anyhow and not on_sq and sq_st and role == "work" and want != "market" and (space.is_empty() or not MarketPlace.HALLS.has(type)):
				continue                                # the square's own frontage is for its halls, inns and shops
			var lv := int(st.get("level", 1))
			var own_yard: bool = w.has("q") and String(st.get("round", "")) == String(w["q"])      # its own quarter's ground before any street
			var pts: PackedVector2Array = st["points"]
			var L := SettlementPlanner.poly_len(pts)
			var k := 4.0
			while k < L - 2.0:
				var p: Vector2 = SettlementPlanner.poly_at(pts, k)[0]
				if anyhow or g.inside(p, 4.0):
					var cost := p.distance_to(aim) + float(lv) * 5.0
					if want != "" and district_at(p) != want:
						cost += 60.0
					if (tier_rules.get("edge_works", []) as Array).has(type) and g.cx.rows:       # stores stand by the wall, where the carts come in
						cost = absf(p.distance_to(g.c) / maxf(g.radius_at(p), 1.0) - 0.84) * 200.0 + float(lv) * 2.0
					if by_water:
						cost = minf(float(RegionPlan.river_at(cx.design.plan, p.x, p.y)["edge_m"]), 400.0) + float(lv) * 2.0
					if role != "work" and want == "":
						cost = p.distance_to(g.c) + float(lv) * 12.0
					if on_sq:
						cost = (0.0 if sq_st else 200.0) + absf(p.x - g.c.x) * absf(p.y - g.c.y) * 0.05 + p.distance_to(g.c) * 0.1   # its middle, not its corners
						if not space.is_empty():
							cost = (0.0 if sq_st else 200.0) + p.distance_to(space["head"])      # the halls take its head, the inn what is next
					if own_yard:
						cost = cost * 0.01 - 1000.0
					cand.append([cost, si, k])
				k += 3.0
		cand.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else (a[1] < b[1] if a[1] != b[1] else a[2] < b[2]))
		var tries := 0
		for cd: Array in cand:
			for side: float in [1.0, -1.0]:
				tries += 1
				var sp := spot(int(cd[1]), float(cd[2]), side, model, 0.3 if cx.rows else 0.8)
				if not fits(sp, 0.1 if cx.rows else 0.6, anyhow):
					continue
				if not space.is_empty() and MarketPlace.faces_it({"role": role, "type": type}) \
						and MarketPlace.turns_away(sp["pos"], sp["dir"], half_of(model, 0), space["poly"]):
					continue
				var extra := {}
				if w.has("since"):
					extra["since"] = int(w["since"])
					extra["fate"] = w.get("fate", [])
				raise(sp, type, role, model, 0.1 if cx.rows else 0.6, extra)
				if sight_from.is_finite() and role != "work":
					if role == "landmark":
						sight_to.push_front(sp["pos"])
					else:
						sight_to.append(sp["pos"])
				return true
			if tries > 900:
				break
		return false

	## The models a home may be, by district, wealth and culture (rules town_cultures.homes: [model, weight] by wealth 0..3).
	## `t`: how far out of the middle, 0..1: at its edge a town is low, whatever the quarter ("edge").
	func home_model(d: String, n: int, t := 0.0) -> String:
		var w := clampi(wealth + int(dwealth.get(d, 0)), 0, 3)
		if d == "edge" and not (cr.get("district_homes", {}) as Dictionary).has(d):
			d = "slum"
		elif t > EDGE_T and not d in Quarter.plan_words()["never_edge"] and (cr.get("district_homes", {}) as Dictionary).has("edge"):
			d = "edge"
		var hm: Variant = (cr.get("district_homes", {}) as Dictionary).get(d)
		var rows: Array = hm if hm is Array else (cr.get("homes", [[["cottage", 1]]]) as Array)[mini(w, (cr.get("homes", [[]]) as Array).size() - 1)]
		var sum := 0.0
		for row: Array in rows:
			sum += float(row[1])
		var x := RealmRng.draw_f01(g.cx.s, g.cx.ent, C_HOME, n) * sum
		for row2: Array in rows:
			x -= float(row2[1])
			if x <= 0.0:
				return String(StructureRegistry.model_of(StringName(String(row2[0]))))   # B8: a pack's home type as its model
		return String(StructureRegistry.model_of(StringName(String(rows[0][0]))))

	func fill_homes(want: int, trade: Dictionary, spread: float, on := "") -> int:
		var cx := g.cx
		var cur: Array = []                     # [street, side, metres along, done]
		for si in streets.size():
			if streets[si].has("court") or on != "" and String(streets[si].get("round", "")) != on:
				continue
			for side: float in [1.0, -1.0]:
				# From the point of the street nearest the centre both ways: the heart fills first.
				var pts: PackedVector2Array = streets[si]["points"]
				var L := SettlementPlanner.poly_len(pts)
				var kb := 0.0
				var bd := INF
				var k := 0.0
				while k <= L:
					var dd := (SettlementPlanner.poly_at(pts, k)[0] as Vector2).distance_to(g.c)
					if dd < bd:
						bd = dd
						kb = k
					k += 2.0
				cur.append([si, side, kb, 1.0, L])
				if kb > 6.0:
					cur.append([si, side, kb, -1.0, L])
		var made := 0
		var n := 0
		var gaps: Array = cr.get("gap_m", [0.45, 1.6])
		var backs: Array = cr.get("setback_m", [0.4, 2.0])
		var tries := 0
		var cap := want * 160 + 2000
		while made < want and tries < cap:
			tries += 1
			var bi := -1
			var bd2 := INF
			for i in cur.size():
				var q: Array = cur[i]
				if q[2] == INF:
					continue
				var dd2 := (SettlementPlanner.poly_at(streets[int(q[0])]["points"], float(q[2]))[0] as Vector2).distance_to(g.c) if q.size() < 6 else float(q[5])
				if q.size() < 6:
					q.append(dd2)
				if dd2 < bd2:
					bd2 = dd2
					bi = i
			if bi < 0:
				break
			var qq: Array = cur[bi]
			var way := float(qq[3])
			var k0 := float(qq[2])
			if (way > 0.0 and k0 > float(qq[4]) - 1.0) or (way < 0.0 and k0 < 1.0):
				qq[2] = INF
				continue
			var p0: Vector2 = SettlementPlanner.poly_at(streets[int(qq[0])]["points"], k0)[0]
			var t := clampf(p0.distance_to(g.c) / maxf(g.radius_at(p0), 1.0), 0.0, 1.0)
			var d := district_at(p0)
			var model := home_model(d, n, t)
			var gap := lerpf(float(gaps[0]), float(gaps[1]), t) * spread + maxf(spread - 1.0, 0.0) * 8.0
			var in_row := g.cx.rows and float(gaps[0]) < 1.0 and t < 0.86 and spread < 1.25
			if close:                                # a town closes towards its ways whoever builds it; a people that likes its walls apart leaves a step
				in_row = t < 0.8
			if in_row:
				# Within the walls houses stand wall to wall, with an alley to the yards every few doors.
				gap = 0.05 if RealmRng.draw_f01(cx.s, cx.ent, C_HOME, 60000 + n) < 0.78 else 1.1 + 0.8 * t
				if close and float(gaps[0]) >= 1.0:
					gap = 0.7
			elif close:
				gap = minf(gap, 2.5)
			var back := lerpf(float(backs[0]), float(backs[1]), t) * spread * (0.6 + 0.8 * RealmRng.draw_f01(cx.s, cx.ent, C_HOME, 40000 + n))
			if in_row:
				back = 0.3 + 0.3 * t * RealmRng.draw_f01(cx.s, cx.ent, C_HOME, 40000 + n)
			elif streets[int(qq[0])]["real"]:
				back = maxf(back, 0.9)               # the region's own road keeps its verge
			var sp := spot(int(qq[0]), k0, float(qq[1]), model, back)
			# the house begins where the last one ended
			var kc := k0 + way * float(sp["across"])
			var ok := false
			for _slide in 8:                         # slide past what is in the way before looking elsewhere
				if kc > float(qq[4]) or kc < 0.0:
					break
				sp = spot(int(qq[0]), kc, float(qq[1]), model, back)
				if fits(sp, 0.05 if in_row else gap * 0.5, false, "%d/%d" % [int(qq[0]), int(qq[1])] if in_row else ""):
					ok = true
					break
				kc += way * 1.25
				k0 += way * 1.25
			if not ok:
				qq[2] = k0
				if kc > float(qq[4]) or kc < 0.0:
					qq[2] = INF
				qq.resize(5)
				continue
			raise(sp, model, "home", model, 0.05 if in_row else gap * 0.5, {})
			_yard(trade, sp, buildings.size() - 1)
			made += 1
			n += 1
			qq[2] = kc + way * (float(sp["across"]) + gap)
			qq.resize(5)
		return made

	func _yard(trade: Dictionary, sp: Dictionary, n: int) -> void:
		var cx := g.cx
		var yard: Array = trade.get("yard", [])
		if yard.is_empty() or RealmRng.draw_f01(cx.s, cx.ent, C_HOME, 80000 + n) > 0.45:
			return
		var yt := String(yard[n % yard.size()])
		var yh := float((plots.get("yard_half_m", {}) as Dictionary).get(yt, 1.75))
		if yh > 2.5:
			return                                  # a sheepfold is not a town yard
		var nrm: Vector2 = sp["nrm"]
		var yl := SettlementAudit.half_of(yt, 0)
		var yp := (sp["pos"] as Vector2) + nrm * (float(sp["e"]) + 0.3 + yl.y)
		var yw := Vector2(absf(nrm.y) * yl.x + absf(nrm.x) * yl.y, absf(nrm.x) * yl.x + absf(nrm.y) * yl.y)
		var yr := Rect2(yp - yw, yw * 2.0)
		if not g.is_free(yr) or g.street_hit(yr, 0.75) or not g.inside_rect(yr) or not cx.dry(yr):
			return
		var yy: Variant = cx.level(yr)
		if yy == null:
			return
		var grp := String(buildings[n]["group"])
		SettlementPlanner._pad(cx, grp, PackedFloat64Array([yp.x, yp.y, yh, float(yy), -1.0, 0.0, 0.0, 1.0]))
		var ypart := SettlementPlanner._part(cx, grp, String(buildings[n]["id"]) + "_yard", "prop", yt, yp, (int(sp["rot"]) + 2) & 3, 7 + n % 4, float(yy), {})
		ypart["of"] = String(buildings[n]["id"])
		ypart["dir"] = nrm
		g.take(yr)
		buildings[n]["yard"] = yr

	## The houses outside the gates, along the roads that leave the town.
	## The place's own streets that ended at its outline run on to the wider one, where nothing stands and no water lies.
	func longer(by: float) -> void:
		for si in streets.size():
			var st: Dictionary = streets[si]
			if bool(st["real"]) or st.has("court") or bool(st.get("ring", false)) or String(st.get("round", "")) == "square":
				continue
			var pts: PackedVector2Array = st["points"]
			for tail in 2:
				pts.reverse()                          # one end, then the other: it leaves as it came
				if pts.size() < 2:
					continue
				var end := pts[pts.size() - 1]
				var l := end.distance_to(g.c)
				if absf(l * by - g.radius_at(end)) > 2.5 or (end - pts[pts.size() - 2]).dot(end - g.c) <= 0.0:
					continue
				var to := end + (end - pts[pts.size() - 2]).normalized() * l * (by - 1.0)
				if house_on(end, to, float(st["half_width"])) or SettlementCity._wet(g.cx.design, to, 8.0) or g.road_near(to, 3.0):
					continue
				pts.append(to)
				g.add_seg(end, to, float(st["half_width"]), si)
			st["points"] = pts

	## A new lane for those who find no place on the streets there are: out from the middle, where the widest gap between them is.
	func new_lane() -> bool:
		var best := PackedVector2Array()
		var best_gap := 0.0
		for d in g.dirs:
			var far := g.radius_at(g.c + d * 50.0)
			var from := -1.0
			var gap := INF
			for st: Dictionary in streets:
				var pts: PackedVector2Array = st["points"]
				gap = minf(gap, SettlementPlanner.poly_dist(g.c + d * far * 0.75, pts))
				var r := 6.0
				while r < far * 0.6:
					if r > from and SettlementPlanner.poly_dist(g.c + d * r, pts) < 0.8:
						from = r
					r += 1.0
			if from < 0.0 or gap <= best_gap or far - from < 24.0:
				continue
			var a := g.c + d * from
			var e := g.c + d * far
			if house_on(a, e, 1.6):
				continue
			var clear := true
			for q in range(int(from) + 4, int(far), 3):
				var on := g.c + d * float(q)
				clear = clear and not SettlementCity._wet(g.cx.design, on, 8.0) and g.is_free(Rect2(on - Vector2(1.6, 1.6), Vector2(3.2, 3.2)))
			if clear:
				best = PackedVector2Array([a, e])
				best_gap = gap
		if best.is_empty() or best_gap < 14.0:
			best = _side_lane()
		if best.is_empty():
			return false
		var ln := SettlementCity._lane(best, 1.6, 1)
		streets.append(ln)
		g.add_street(ln, streets.size() - 1)
		return true

	## ... or, where houses close the middle, a turning off one of the streets, square to it, where there is a gap in its row. The
	## place's ground reaches as far as the lane does.
	func _side_lane() -> PackedVector2Array:
		var best := PackedVector2Array()
		var most := 24.0
		for st: Dictionary in streets.duplicate():
			if st.has("court") or String(st.get("round", "")) == "square" or bool(st.get("suburb", false)):
				continue
			var pts: PackedVector2Array = st["points"]
			var L := SettlementPlanner.poly_len(pts)
			var k := 6.0
			while k <= L:
				var at := SettlementPlanner.poly_at(pts, k)
				var a: Vector2 = at[0]
				k += 3.0
				if a.distance_to(g.c) > g.radius_at(a):
					continue
				var way := SettlementCity.way_dir(pts, a)
				for side: float in [1.0, -1.0]:
					var d := Vector2(-way.y, way.x) * side
					var far := float(st["half_width"]) + 2.0
					while far < 48.0:
						var on := a + d * far
						if SettlementCity._wet(g.cx.design, on, 8.0) or not g.is_free(Rect2(on - Vector2(1.8, 1.8), Vector2(3.6, 3.6))) \
								or streets.any(func(o: Dictionary) -> bool: return o != st and SettlementPlanner.poly_dist(on, o["points"]) < 14.0):
							break
						far += 3.0
					# the longest; of two as long, the one nearer the middle
					var worth := far - a.distance_to(g.c) * 0.15
					if far >= 27.0 and worth > most:
						most = worth
						best = PackedVector2Array([a, a + d * far])
		if not best.is_empty():
			for q: float in [0.3, 0.6, 1.0]:
				var e := best[0].lerp(best[1], q) - g.c
				for i in g.dirs.size():
					if g.dirs[i].dot(e.normalized()) > 0.94:
						g.out_r[i] = maxf(float(g.out_r[i]), e.length() + 9.0)
		return best

	func suburbs(want: int, ms: Array, spread: float, from_m := 14.0) -> void:
		var cx := g.cx
		var made := 0
		var ways: Array = []
		for m: Dictionary in ms:
			if not m["real"]:
				continue
			for a: Dictionary in SettlementPlanner.road_arms(cx.design, cx.hm):
				if String(a["id"]) != String(m["road"]):
					continue
				var x := SettlementCity._crossing(wall_poly, a["points"])
				if x.is_empty():
					continue
				var pts: PackedVector2Array = a["points"]
				var out := PackedVector2Array([x[0]])
				var past := false
				for q in pts:
					if q.distance_to(g.c) > (x[0] as Vector2).distance_to(g.c) + 4.0:
						past = true
					if past and VillageShape.on(cx.r) and SettlementCity._over_water(cx.design, out[-1], q):
						break                         # nobody lives beyond the bridge and calls it this place
					if past and q.distance_to(x[0]) < 110.0:
						out.append(q)
				if out.size() < 2:
					continue
				streets.append({"points": out, "half_width": m["half_width"], "real": true, "ring": false, "from_m": 0.0, "level": 1, "suburb": true, "road": m["road"]})
				ways.append(streets.size() - 1)
		if ways.is_empty():
			return
		if cx.design.country_rev >= RegionSwitch.TOWNED and cx.rows:
			_roadside(want, ways, from_m)
			return
		var n := 5000
		var at := {}
		var stuck := 0
		while made < want and stuck < 200:
			stuck += 1
			var si: int = ways[n % ways.size()]
			var side := 1.0 if (n / ways.size()) % 2 == 0 else -1.0
			n += 1
			var key := "%d/%d" % [si, int(side)]
			var k := float(at.get(key, from_m))
			var L := SettlementPlanner.poly_len(streets[si]["points"])
			while k < minf(L, 80.0):
				var model := home_model("slum", n)
				var back := 1.5 + 2.0 * RealmRng.draw_f01(cx.s, cx.ent, C_HOME, 40000 + n)
				var sp := spot(si, k, side, model, back * spread)
				k += 1.5
				if fits(sp, 0.8, true):
					raise(sp, model, "home", model, 0.8, {"district": "outside"})
					made += 1
					k += float(sp["across"]) * 2.0 + 2.0
					break
			at[key] = k

	## A suburb as it grows: most of it by the busiest road, a smithy first for whoever comes with a loose shoe, then houses one by one, now close,
	## now with a garden between, nearer the road or well back from it, fewer the farther out.
	func _roadside(want: int, ways: Array, from_m: float) -> void:
		var cx := g.cx
		var f := func(k: int) -> float: return RealmRng.draw_f01(cx.s, cx.ent, C_HOME, 90000 + k)
		var order := ways.duplicate()
		order.sort_custom(func(p: int, q: int) -> bool:
			var hp := float(streets[p]["half_width"])
			var hq := float(streets[q]["half_width"])
			return hp > hq if hp != hq else p < q)
		var at := {}
		var made := 0
		var n := 0
		var smith := false
		var first_out := String(Quarter.plan_words()["first_out"])
		while made < want and n < want * 12 + 60:
			n += 1
			var si: int = order[mini(int(pow(f.call(n * 5), 2.2) * order.size()), order.size() - 1)] if smith else order[0]      # it begins at the smithy, on the greatest road
			var side := 1.0 if f.call(n * 5 + 1) < 0.62 else -1.0      # one side of the road is the better one
			var key := "%d/%d" % [si, int(side)]
			var k := float(at.get(key, from_m + 5.0 * f.call(n * 5 + 2) + (0.0 if not smith else 9.0)))      # the two sides are never in step
			var L := minf(SettlementPlanner.poly_len(streets[si]["points"]), 108.0)
			if k >= L:
				continue
			var model: String = form_of(first_out, first_out) if not smith else home_model("edge", 5000 + n)
			var back: float = 1.0 + 15.0 * pow(f.call(n * 5 + 3), 1.6) if smith else 3.5
			var gap: float = 2.0 + 5.0 * f.call(n * 5 + 4) + (9.0 if f.call(n * 5 + 2) > 0.66 else 0.0) + k * 0.05
			for _slide in 14:
				var sp := spot(si, k, side, model, back)
				k += 1.5
				if fits(sp, 1.2, true):
					raise(sp, first_out if not smith else model, "home" if smith else "work", model, 1.0, {"district": "outside"})
					smith = true
					made += 1
					k += float(sp["across"]) * 2.0 + gap
					break
			at[key] = k

	# -------------------------------------------------------------- streets

	## Keeps the streets that lead to something: a street with houses, or one another kept street ends on; a dead end is
	## cut just past its last house.
	func trim_streets(ms: Array) -> void:
		var keep: Array[bool] = []
		for si in streets.size():
			keep.append(used.has(si) or bool(streets[si].get("main", false)) or bool(streets[si].get("round", "") == "square") or streets[si].has("leads") or streets[si].has("back"))
		var kept: Array = []
		var remap := {}
		for si2 in streets.size():
			if not keep[si2]:
				continue
			var st: Dictionary = streets[si2]
			if bool(st.get("lane", false)) and not bool(st.get("ring_arc", false)) and not bool(st.get("whole", false)) and not st.has("leads") and not st.has("back") and not st.has("court") and used.has(si2):
				var pts: PackedVector2Array = st["points"]
				var L := SettlementPlanner.poly_len(pts)
				var u: Array = used[si2]
				var hi := minf(float(u[1]) + 5.0, L)
				var lo := maxf(float(u[0]) - 5.0, 0.0)
				# an end that meets another kept street stays; so does all of it up to a street that ends on it
				for sj in streets.size():
					if sj == si2 or not keep[sj]:
						continue
					var q: PackedVector2Array = streets[sj]["points"]
					for en: Vector2 in [q[0], q[q.size() - 1]]:
						if SettlementPlanner.poly_dist(en, pts) < 3.5:
							var kk := _along(pts, en)
							hi = maxf(hi, kk)
							lo = minf(lo, kk)
					for e2 in 2:
						var ep := pts[0] if e2 == 0 else pts[pts.size() - 1]
						if SettlementPlanner.poly_dist(ep, q) < float(streets[sj]["half_width"]) + 3.0:
							if e2 == 0:
								lo = 0.0
							else:
								hi = L
				if hi < L - 0.5:
					st = st.duplicate()
					st["points"] = SettlementPlanner._cut(pts, hi)
				if lo > 0.5:
					st = st.duplicate()
					var rv: PackedVector2Array = (st["points"] as PackedVector2Array).duplicate()
					rv.reverse()
					rv = SettlementPlanner._cut(rv, SettlementPlanner.poly_len(rv) - lo)
					rv.reverse()
					st["points"] = rv
			remap[si2] = kept.size()
			kept.append(st)
		for b: Dictionary in buildings:
			b["street"] = int(remap.get(int(b["street"]), 0))
		streets = kept
		g.cx.streets = kept
		g.cx._street_bb.clear()

	static func _along(pts: PackedVector2Array, p: Vector2) -> float:
		var acc := 0.0
		var best := INF
		var out := 0.0
		for i in range(1, pts.size()):
			var q := SettlementCity._near_pt(p, pts[i - 1], pts[i])
			if q.distance_to(p) < best:
				best = q.distance_to(p)
				out = acc + pts[i - 1].distance_to(q)
			acc += pts[i - 1].distance_to(pts[i])
		return out

	func lay_streets(tr: Dictionary, lanes: Dictionary, w: int, cul: Dictionary, is_town: bool) -> void:
		var cx := g.cx
		var paving: Array = cul.get("paving", ["DIRT", "DIRT", "GRAVEL", "COBBLE"])
		for si in streets.size():
			var st: Dictionary = streets[si]
			var real := bool(st["real"])
			if real and (not cx.smooth or st.has("suburb")):
				continue                                   # a village's street is the road it stands on
			var pts: PackedVector2Array = st["points"]
			var L := SettlementPlanner.poly_len(pts)
			var hw := float(st["half_width"])
			var k := 0.0
			var step := 2.0 if cx.smooth else clampf(hw * 0.85, 1.25, 2.0)
			while k <= L + step * 0.5:
				var at: Vector2 = SettlementPlanner.poly_at(pts, minf(k, L))[0]
				k += step
				if not real and cx.land_m > 0.0 and Quarter.by_road(streets, at, hw):
					continue                               # where a yard's own lane runs along the road, the road is the lane
				if real and (own_ground.size() < 3 or not Geometry2D.is_point_in_polygon(at, own_ground)):
					continue                               # past its gate it is the region's road again
				# Better paving in the market and the great streets, mud in the poor quarter.
				var d := district_at(at)
				var lv := int(st.get("level", 1))
				var pw := clampi(w + (1 if lv == 0 or (tier_rules.get("fine_districts", []) as Array).has(d) else 0) - (1 if lv >= 3 or d == "slum" else 0), 0, 3)
				var mat := int(F.Mat.get(String(st.get("pave", paving[pw])), F.Mat.DIRT))
				var y := float(st["y"]) if st.has("y") else SettlementPlanner._street_y(cx, st, at)
				var apron := 3.5 if cx.smooth else float(lanes["apron_m"])
				if cx.land_m > 0.0:                    # a quarter's lanes are trodden, not built: earth, as the land lies, and the land comes close up to them
					mat = int(F.Mat.DIRT)
					apron = 1.25
					if not st.has("y"):
						y = cx.lay_y(at)
				var pad := PackedFloat64Array([snappedf(at.x, 0.25), snappedf(at.y, 0.25), hw + (1.6 if cx.rows else 0.5 if cx.smooth else 0.0), y, float(mat) + (RegionPageField.LAND if st.has("up") else RegionPageField.SOFT if cx.land_m > 0.0 else RegionPageField.WAY), 0.0, 0.0, apron])
				if cx.pads_ok(pad):
					SettlementPlanner._pad(cx, SettlementPlanner._group(cx, at, si, k), pad)

	func lamps_on(pl: Dictionary, w: int) -> void:
		if w < int(pl["lamp_from"]):
			return
		var cx := g.cx
		var cap := 90
		for si in streets.size():
			var st: Dictionary = streets[si]
			if int(st.get("level", 1)) > 1 or st.has("suburb"):
				continue
			var pts: PackedVector2Array = st["points"]
			var L := SettlementPlanner.poly_len(pts)
			var k := 7.0
			var alt := 1.0
			while k < L and lamps.size() < cap:
				var pa: Array = SettlementPlanner.poly_at(pts, k)
				var tg: Vector2 = pa[1]
				var p := SettlementPlanner._snap((pa[0] as Vector2) + Vector2(-tg.y, tg.x) * alt * (float(st["half_width"]) + 0.9))
				var rc := Rect2(p - Vector2(0.5, 0.5), Vector2(1, 1))
				if g.is_free(rc) and not g.street_hit(rc, 0.1) and cx.dry(rc) and not buildings.any(func(b0: Dictionary) -> bool: return (b0["door"] as Vector2).distance_to(p) < 1.7 \
						or VillageShape.on(cx.r) and SettlementCity.rect_seg_dist(rc, b0["door"], (b0["door"] as Vector2) + SettlementPlanner.in_world(b0, Vector2(0, 1)) * 1.2) < 0.4):
					var ly: Variant = cx.level(rc)
					if ly != null:
						var grp := SettlementPlanner._group(cx, p, si, k)
						SettlementPlanner._pad(cx, grp, PackedFloat64Array([p.x, p.y, 0.75, float(ly), -1.0, 0.0, 0.0, 0.75]))
						SettlementPlanner._part(cx, grp, "%s_l%d" % [sid, lamps.size()], "prop", String(cr.get("lamp", "lamp_post")), p, SitePlan.quarter(-tg.orthogonal() * alt), 1 + lamps.size() % 4, float(ly), {}).merge({"of": "street", "dir": Vector2(tg.y, -tg.x) * alt})
						lamps.append(p)
						g.take(rc)
				alt = -alt
				k += float(pl["lamp_every_m"])

	# -------------------------------------------------------------- outside the walls

	## The open ground within the walls has its uses (rules "pockets"): by its quarter a garden, an orchard, a drill yard, carts and
	## goods, a fountain with seats. Laid where nothing stands, the widest places near the streets first; none in a small gap.
	func pockets() -> void:
		var cx := g.cx
		var kinds: Dictionary = (cx.r.get("tiers", {}) as Dictionary).get("pockets", {})
		var by: Dictionary = kinds.get("by_district", {})
		var sets: Dictionary = kinds.get("sets", {})
		if sets.is_empty() or wall_poly.size() < 3:
			return
		var most := maxi(3, buildings.size() / int(kinds.get("a_building", 9)))
		var box := Rect2(wall_poly[0], Vector2.ZERO)
		for q in wall_poly:
			box = box.expand(q)
		var spots: Array = []
		var x := box.position.x
		while x < box.end.x:
			var z := box.position.y
			while z < box.end.y:
				var p := SettlementPlanner._snap(Vector2(x, z))
				z += 3.0
				if not Geometry2D.is_point_in_polygon(p, wall_poly):
					continue
				var edge := INF
				for i in wall_poly.size():
					edge = minf(edge, SettlementPlanner.seg_dist(p, wall_poly[i], wall_poly[(i + 1) % wall_poly.size()]))
				if edge > 8.0:
					spots.append([p.distance_to(g.c), p])
			x += 3.0
		spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else ((a[1] as Vector2).x < (b[1] as Vector2).x if (a[1] as Vector2).x != (b[1] as Vector2).x else (a[1] as Vector2).y < (b[1] as Vector2).y))
		var n := 0
		var last: Array[Vector2] = []
		for sp: Array in spots:
			if n >= most:
				break
			var at: Vector2 = sp[1]
			if last.any(func(o: Vector2) -> bool: return o.distance_to(at) < 13.0):
				continue
			var names: Array = by.get(district_at(at), by.get("other", []))
			if names.is_empty():
				continue
			var set0: Dictionary = sets[String(names[int(RealmRng.draw_f01(cx.s, cx.ent, C_PLACE, 90000 + n) * names.size()) % names.size()])]
			var half := float(set0["half"])
			var rc := Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)
			if not g.is_free(rc.grow(0.4)) or g.street_hit(rc, 1.0) or not cx.dry(rc) or cx.level(rc, 2.0) == null:
				continue
			_set_down(at, set0, rc, n)
			last.append(at)
			n += 1

	## One set of pieces (rules "pockets".sets) on its ground at `at`, its front to the nearest street.
	func _set_down(at: Vector2, set0: Dictionary, rc: Rect2, n: int) -> void:
		var cx := g.cx
		var half := float(set0["half"])
		var bd := INF
		var fr := g.c - at
		for st: Dictionary in streets:
			var pts: PackedVector2Array = st["points"]
			for i2 in range(1, pts.size()):
				var np := SettlementCity._near_pt(at, pts[i2 - 1], pts[i2])
				if np.distance_to(at) < bd:
					bd = np.distance_to(at)
					fr = np - at
		var rot := SitePlan.quarter(fr)
		var y := snappedf(cx.lay_y(at), 0.25)
		var grp := SettlementPlanner._group(cx, at, 0, 0.0)
		SettlementPlanner._pad(cx, grp, PackedFloat64Array([at.x, at.y, 0.0, y, float(int(F.Mat.get(String(set0.get("ground", "")), -1))) if String(set0.get("ground", "")) != "" else -1.0, half, half, 2.0]))
		var k := 0
		for pc: Array in set0["pieces"]:
			var pp := SettlementPlanner._snap(at + SitePlan.turn(rot, Vector2(float(pc[1]), float(pc[2]))))
			SettlementPlanner._part(cx, grp, "%s_o%d_%d" % [sid, n, k], "prop", String(pc[0]), pp, (rot + (int(pc[3]) if pc.size() > 3 else 0)) & 3, 5 + n * 3 + k, y, {})["of"] = "compound"
			k += 1
		g.take(rc)

	const DRILL_N := 90                  # its place among the pockets' numbers
	const DRILL_FAR := 110.0
	const YARD_MOST := 12.0

	func _drill_row() -> Dictionary:
		return (g.cx.r["tiers"] as Dictionary)["pockets"]["drill_yard"]

	## Where the place's watch drills: a garrison's quarter and a castle have their yard; where neither stands, it is the open ground nearest
	## the watch's own house, within the wall if there is any, else before it (the lead, 1 January: every town with a watch has one).
	func drill(pieces: Array) -> void:
		var cx := g.cx
		if not yard(pieces).is_empty():
			return
		var row := _drill_row()
		var by: Array[Vector2] = []
		for t: String in row["of"]:
			for b: Dictionary in buildings:
				if String(b["type"]) == t:
					by.append(b["pos"])
		if by.is_empty():
			return
		var spots: Array = []
		for w in by:
			for i in range(-int(DRILL_FAR / 4.0), int(DRILL_FAR / 4.0) + 1):
				for j in range(-int(DRILL_FAR / 4.0), int(DRILL_FAR / 4.0) + 1):
					var p := SettlementPlanner._snap(w + Vector2(i, j) * 4.0)
					var out := wall_poly.size() > 2 and not Geometry2D.is_point_in_polygon(p, wall_poly)
					var m := p.distance_to(w)
					if m <= DRILL_FAR:
						spots.append([m + (DRILL_FAR if out else 0.0), p])
		spots.sort_custom(func(a: Array, b2: Array) -> bool: return a[0] < b2[0] if a[0] != b2[0] else ((a[1] as Vector2).x < (b2[1] as Vector2).x if (a[1] as Vector2).x != (b2[1] as Vector2).x else (a[1] as Vector2).y < (b2[1] as Vector2).y))
		for name: String in row["sets"]:
			var set0: Dictionary = cx.r["tiers"]["pockets"]["sets"][name]
			var half := float(set0["half"])
			for sp: Array in spots:
				var at: Vector2 = sp[1]
				var rc := Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)
				if not g.is_free(rc.grow(0.4)) or g.street_hit(rc, 1.0) or not cx.dry(rc) or cx.level(rc, 2.0) == null or g.region_road_near(at, half * 1.5):
					continue
				var edge := INF
				for i2 in wall_poly.size():
					edge = minf(edge, SettlementPlanner.seg_dist(at, wall_poly[i2], wall_poly[(i2 + 1) % wall_poly.size()]))
				if edge < half * 1.42 + 2.0:
					continue
				_set_down(at, set0, rc, DRILL_N)
				return
		cx.miss("drill_yard")

	## The yard as the record tells it: {type, pos, rot, dir, free_m}, free_m the open ground about its middle; {} when the place has none.
	func yard(pieces: Array) -> Dictionary:
		var type := String(_drill_row()["type"])
		for p: Dictionary in g.cx.items.filter(func(it: Dictionary) -> bool: return it.has("part")).map(func(it: Dictionary) -> Dictionary: return it["part"]) + pieces:
			if String(p["type"]) == type:
				var at: Vector2 = p["pos"]
				var open := YARD_MOST
				for b: Dictionary in buildings:
					var d := ((at - (b["pos"] as Vector2)).abs() - SettlementPlanner.own_half(b)).max(Vector2.ZERO)
					open = minf(open, d.length())
				for i in wall_poly.size():
					open = minf(open, SettlementPlanner.seg_dist(at, wall_poly[i], wall_poly[(i + 1) % wall_poly.size()]) - 1.5)
				return {"type": type, "pos": at, "rot": int(p["rot"]), "dir": SitePlan.turn(int(p["rot"]), Vector2(0, 1)), "free_m": snappedf(maxf(open, 0.0), 0.25)}
		return {}

	## The land that feeds it: fields along the roads beyond the last house, a mill on open ground, the gallows by a gate.
	func outside(tr: Dictionary, trade: Dictionary, ms: Array, s: int, ent: int, walled: bool) -> void:
		var cx := g.cx
		var want := int(round(float(buildings.size()) * float(tr.get("fields_per_building", 0.1))))
		if bool(trade.get("fields", false)):
			want = int(round(float(want) * 1.6))
		want = clampi(want, 3, 22)
		var far := 0.0
		for b: Dictionary in buildings:
			far = maxf(far, (b["pos"] as Vector2).distance_to(g.c))
		var n := 0
		for i in 240:
			if n >= want:
				break
			var d := g.dirs[int(RealmRng.draw_f01(s, ent, C_FIELD, i * 4) * 24.0) % 24]
			var base := g.radius_at(g.c + d * 50.0)
			if wall_poly.size() > 2:
				var x := SettlementCity._crossing(wall_poly, PackedVector2Array([g.c, g.c + d * 400.0]))
				if not x.is_empty():
					base = (x[0] as Vector2).distance_to(g.c) + 6.0
			var rr := base + 12.0 + 46.0 * RealmRng.draw_f01(s, ent, C_FIELD, i * 4 + 1)
			var h := Vector2(9.0, 6.5) if RealmRng.draw_f01(s, ent, C_FIELD, i * 4 + 2) < 0.5 else Vector2(6.5, 9.0)
			var p := SettlementPlanner._snap(g.c + d * rr)
			var rc := Rect2(p - h, h * 2.0)
			if not g.is_free(rc.grow(1.5)) or g.street_hit(rc, 1.5) or not cx.dry(rc):
				continue
			if not RegionSites.pad_allowed(cx.design, PackedFloat64Array([p.x, p.y, 12.0, 0.0, -1.0, 0.0, 0.0, 2.0])):
				continue
			var y: Variant = cx.level(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), 3.0)
			if y == null or cx.level(rc, 4.0) == null:
				continue
			fields.append(rc)
			g.take(rc)
			n += 1
			var grp := SettlementPlanner._group(cx, p, 0, 0.0)
			SettlementPlanner._pad(cx, grp, PackedFloat64Array([p.x, p.y, 2.0, float(y), -1.0, 0.0, 0.0, 1.5]))
			SettlementPlanner._part(cx, grp, "%s_f%d_field" % [sid, n], "prop", "field_corner_scarecrow" if n % 2 == 1 else "hay_rick_and_wain", p, n & 3, 3 + n % 4, float(y), {})["of"] = "field"
