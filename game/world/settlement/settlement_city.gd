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

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")
const _HamletTheme := preload("res://world/hamlet/hamlet_theme.gd")
const CELL := 16.0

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
					if SettlementCity.rect_seg_dist(rc, s[0], s[1]) < float(s[2]) + (m if int(s[3]) >= 0 else maxf(m, 0.7)):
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

	func take(rc: Rect2) -> void:
		var id := taken.size()
		taken.append(rc)
		cx.occupied.append(rc)
		for i in range(int(floor(rc.position.x / CELL)), int(floor(rc.end.x / CELL)) + 1):
			for j in range(int(floor(rc.position.y / CELL)), int(floor(rc.end.y / CELL)) + 1):
				var k := Vector2i(i, j)
				if not taken_cells.has(k):
					taken_cells[k] = []
				(taken_cells[k] as Array).append(id)

	func is_free(rc: Rect2) -> bool:
		for i in range(int(floor(rc.position.x / CELL)), int(floor(rc.end.x / CELL)) + 1):
			for j in range(int(floor(rc.position.y / CELL)), int(floor(rc.end.y / CELL)) + 1):
				for id: int in taken_cells.get(Vector2i(i, j), []):
					if taken[id].intersects(rc):
						return false
		return true


# ------------------------------------------------------------------ geometry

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

static func _wet(design: RegionDesign, p: Vector2, m: float) -> bool:
	return design._query_river_info(p.x, p.y).x < m or design.water_at(p.x, p.y) > RegionDesign.NO_WATER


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
	for i2 in 24:
		var L := 30.0
		while L < 260.0:
			var p := g.c + g.dirs[i2] * L
			if _wet(design, p, 13.0) or absf(design.sample_height(p.x, p.y) - gy) > 9.0 + L * 0.03 \
					or not RegionSites.pad_allowed(design, PackedFloat64Array([p.x, p.y, 14.0, gy, -1.0, 0.0, 0.0, 2.0])) or not g.is_free(Rect2(p - Vector2(3, 3), Vector2(6, 6))):
				break
			L += 6.0
		lim.append(L - 6.0)
	var k := sqrt(area / PI)
	g.out_r.resize(24)
	for _it in 5:
		var got := 0.0
		for i3 in 24:
			g.out_r[i3] = maxf(minf(shape[i3] * k, lim[i3]), 22.0)
		for i4 in 24:
			got += 0.5 * g.out_r[i4] * g.out_r[(i4 + 1) % 24] * 0.2588      # sin 15 degrees
		k *= sqrt(clampf(area / maxf(got, 1.0), 0.8, 1.5))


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
				if not g.inside(p) and acc > 12.0:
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
		if int(tr.get("mains", 4)) < 4:
			want.resize(maxi(int(tr.get("mains", 4)) - 1, 1))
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
	match String(style.get("streets", "blocks")):
		"lattice":
			var u := Vector2(1, 0) if absf(first.x) >= absf(first.y) else Vector2(0, 1)
			var v := Vector2(-u.y, u.x)
			var bw := sqrt(area / 1.35)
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
				if f < 0.93:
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
	var design := cx.design
	var hm := cx.hm
	var c: Vector2 = hm["pos"]
	var gy := float(hm["ground_y"])
	var wealth := int(pf["wealth"])
	var culture := String(pf["culture"])
	var cr := culture_rules(r, culture)
	var s := cx.s
	var ent := cx.ent
	var sid := "settlement_%s" % String(hm["id"])
	var spread := clampf(float(knobs.get("rural_spread", 1.0)), 0.5, 2.0)
	var size_k := clampf(float(knobs.get("size", 1.0)), 0.5, 1.5)
	var trade: Dictionary = pf["trade_rec"]
	var plots: Dictionary = r["plots"]
	var lanes: Dictionary = r["lanes"]
	var is_town := tier != "village"
	r = SettlementPlanner.with_footprints(r, _types_used(r, tr, cr))
	cx.r = r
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
	b.sid = sid
	b.wealth = wealth
	b.plots = plots
	b.style = {"culture": culture, "biome": String(hm.get("biome", "")), "wealth": wealth}
	# ---- what it holds: the plan's works, the trade's, a landmark, an inn; and its homes.
	var pwork: Array = SettlementPlanner.plan_work(cplan, r) if not cplan.is_empty() else []
	b.pwork = pwork
	var work: Array = _works(r, tr, cplan, pwork, pf, tier, wealth, s, ent)
	var hr: Array = SettlementPlanner.PLAN_HOMES.get(tier, [16, 34])
	var homes_n := SettlementPlanner.plan_homes(cplan) if not cplan.is_empty() else int(round((float(hr[0]) + float(hr[1])) * 0.5))
	homes_n = maxi(6, int(round(float(homes_n) * size_k)))
	var target := homes_n + work.size()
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
	var comp := _compounds(r, tr, cplan, work, cr, tier, homes_n)
	var area := float(target) * float(tr.get("lot_m2", 260.0)) * float(style.get("lot", 1.0)) * spread * spread * reach_k * reach_k + float(sq[0]) * float(sq[1]) * 4.0
	for cp: Dictionary in comp:
		var ch: Array = cp["rule"]["half"]
		area += (float(ch[0]) + 4.0) * (float(ch[1]) + 4.0) * 4.0
	outline(g, style, area, first, s, ent)
	var reach := 0.0
	for rr in g.out_r:
		reach += rr / 24.0
	var ms := mains(g, style, tr, arms, s, ent)
	# ---- the region's roads near it (not only its own arms): nothing is built on them.
	for rd: Dictionary in design.plan.get("roads", []):
		var rp: PackedVector2Array = rd["points"]
		for i in range(1, rp.size()):
			if SettlementPlanner.seg_dist(c, rp[i - 1], rp[i]) < 300.0:
				g.add_seg(rp[i - 1], rp[i], float(rd["half_width"]), -1)
	# ---- the square
	var crot := SitePlan.quarter(first)
	var sqh := Vector2(float(sq[0]), float(sq[1])) if (crot & 1) == 0 else Vector2(float(sq[1]), float(sq[0]))
	var sq_rect := Rect2(c - sqh, sqh * 2.0)
	var cen: Dictionary = r["centres"][String(pf["centre"])]
	var sq_mat := String(cr.get("square_ground", cen.get("ground", "")))
	if sq_mat == "" and is_town:
		sq_mat = "COBBLE"
	var cmat := int(F.Mat.get(sq_mat, -1)) if sq_mat != "" else -1
	SettlementPlanner._pad(cx, "c", PackedFloat64Array([c.x, c.y, 0.0, gy, float(cmat), sqh.x, sqh.y, 2.0]))
	g.take(sq_rect)
	var pieces: Array = _square(b, cen, tr, cr, crot, sqh, gy, is_town)
	# ---- streets: mains, the lane round the square, compounds with theirs, then the blocks'
	var streets: Array = []
	for m: Dictionary in ms:
		streets.append({"points": m["points"], "half_width": m["half_width"], "real": m["real"], "ring": false, "lane": not bool(m["real"]), "from_m": 0.0, "level": 0, "main": true, "dir": m["dir"], "exit": m["exit"]})
		if m["real"]:
			streets[streets.size() - 1]["road"] = m["road"]
	var districts := SettlementTown.districts(design, c, cplan, tier, tr, reach, arms, first, s, ent)
	town["districts"] = districts
	b.districts = districts
	b.pull = float(tr.get("market_pull", 1.4))
	var rim_hw := 1.75
	streets.append(_ring_street(sq_rect.grow(rim_hw), rim_hw, "square"))
	for st0: Dictionary in streets:
		if bool(st0.get("main", false)):
			g.add_street(st0, -2)                # so a compound finds ground clear of the mains
	var placed: Array = []
	for cp2: Dictionary in comp:
		var at := _place_compound(g, cp2, districts, sq_rect, s, ent)
		if at.is_empty():
			cx.miss("compound_" + String(cp2["id"]))
			for w0: Dictionary in cp2["uses"]:
				work.append(w0)
			continue
		cp2.merge(at)
		placed.append(cp2)
		var rc: Rect2 = cp2["rect"]
		g.take(rc)
		streets.append(_ring_street(rc.grow(1.5), 1.5, String(cp2["id"])))
	var cut_rects: Array[Rect2] = [sq_rect.grow(rim_hw)]
	for cp3: Dictionary in placed:
		cut_rects.append((cp3["rect"] as Rect2).grow(1.5))
	var lanes_new := block_streets(g, style, tr, ms, first, s, ent)
	for ln: Dictionary in lanes_new:
		var pcs: Array = [ln["points"]]
		for cr0 in cut_rects:
			var np: Array = []
			for pc0: PackedVector2Array in pcs:
				np.append_array(clip_out(pc0, cr0, 7.0))
			pcs = np
		for pc1: PackedVector2Array in pcs:
			for dp: PackedVector2Array in _dry_poly(design, pc1, 8.0):
				if _beside_road(g, dp):
					continue
				var l2 := ln.duplicate()
				l2["points"] = dp
				streets.append(l2)
	for si in streets.size():
		g.add_street(streets[si], si)
	b.streets = streets
	b.reach = maxf(reach, 1.0)
	cx.streets = streets
	# ---- compounds' own buildings
	for cp4: Dictionary in placed:
		b.compound(cp4)
	# ---- the looks of the place, and its quarters by age
	b.setup_looks(pf, tr, cplan, s, ent)
	var arrival := SettlementPlanner._arrival(design, hm, c, streets.filter(func(x: Dictionary) -> bool: return bool(x["real"])))
	# ---- works first, each on its district's frontage
	for w: Dictionary in work:
		if not b.place_work(w, pf):
			cx.miss("dropped_" + String(w["type"]))
	# ---- homes, from the heart outward; a share is kept for the road outside the walls
	var wspec: Dictionary = cplan.get("walls", {}) if not cplan.is_empty() else ((r["tiers"] as Dictionary).get("classic_walls", {}) as Dictionary).get(tier, {})
	if String(cr.get("walls", "")) != "" and String(wspec.get("type", "none")) != "none":
		wspec = wspec.duplicate()
		wspec["type"] = String(cr["walls"])
	var walled: bool = String(wspec.get("type", "none")) != "none" and not (tr.get("walls", {}) as Dictionary).get(String(wspec.get("type", "none")), {}).is_empty()
	var suburb := int(round(float(homes_n) * float(tr.get("suburb", 0.08)))) if walled else 0
	b.fill_homes(homes_n - suburb, trade, spread)
	# ---- the wall
	var wall_recs: Array = []
	if walled:
		wall_recs = build_wall(b, wspec, tr, ms, s, ent)
		b.wall_recs = wall_recs
		b.suburbs(suburb, ms, spread)
	# ---- the streets that serve something are laid; the rest never were
	b.trim_streets(ms)
	b.lay_streets(tr, lanes, wealth, cr, is_town)
	b.outside(tr, trade, ms, s, ent, walled)
	b.lamps_on(plots, wealth)
	return SettlementPlanner.finish_place(cx, pf, r, cplan, {"sid": sid, "tier": tier, "layout": town["layout"], "net": town["net"], "districts": districts,
		"walls": wall_recs, "town": true, "target": target, "wealth": wealth, "buildings": b.buildings, "pieces": pieces, "lamps": b.lamps,
		"fields": b.fields, "arrival": arrival, "compounds": placed.map(func(x: Dictionary) -> Dictionary: return {"id": x["id"], "rect": x["rect"], "rot": x["rot"]}),
		"square": sq_rect})


## Every structure type the town rules may raise (they need a footprint).
static func _types_used(r: Dictionary, tr: Dictionary, cr: Dictionary) -> Array:
	var out: Array = (r.get("crafts", []) as Array).duplicate()
	out.append_array(tr.get("classic_works", []))
	out.append_array(tr.get("tier_works", []))
	var rows: Array = (cr.get("homes", []) as Array).duplicate()
	rows.append_array((cr.get("district_homes", {}) as Dictionary).values())
	for row: Array in rows:
		for h: Array in row:
			out.append(String(h[0]))
	out.append_array((cr.get("swap", {}) as Dictionary).values())
	for cid: String in (r.get("compounds", {}) as Dictionary):
		if r["compounds"][cid] is Dictionary:
			for it: Array in (r["compounds"][cid] as Dictionary).get("items", []):
				out.append_array(String(it[0]).split("|"))
	return out


## The town rules of a culture (rules "town_cultures"): its own over "default".
static func culture_rules(r: Dictionary, culture: String) -> Dictionary:
	var tc: Dictionary = r.get("town_cultures", {})
	var out: Dictionary = (tc.get("default", {}) as Dictionary).duplicate(true)
	out.merge(tc.get(culture, {}) as Dictionary, true)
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
		row["role"] = "inn" if (t2 == lodging or lodging_kinds.has(t2)) else "work"
		out.append(row)
	if lodging != "" and not has.has(lodging) and not out.any(func(x: Dictionary) -> bool: return x["role"] == "inn"):
		out.insert(mini(1, out.size()), {"type": lodging, "role": "inn"})
	for t3: Variant in trade.get("work", []):
		if not has.has(String(t3)) and String(t3) != lodging:
			has[String(t3)] = true
			out.append({"type": String(t3), "role": "work"})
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
static func _place_compound(g: Ground, cp: Dictionary, districts: Array, sq_rect: Rect2, s: int, ent: int) -> Dictionary:
	var rule: Dictionary = cp["rule"]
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
	for dx in range(-22, 23):
		for dz in range(-22, 23):
			var p := g.c + Vector2(float(dx), float(dz)) * 5.0
			var cost := p.distance_to(aim)
			if cost >= best:
				continue
			var hm := minf(float(h[0]), float(h[1]))
			var core := Rect2(p - Vector2(hm, hm), Vector2(hm, hm) * 2.0)
			if not g.inside(p, hm) or core.intersects(sq_rect) or not g.is_free(core) or g.street_hit(core, 3.2):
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
			if not g.inside_rect(rc, 4.0) or not g.is_free(rg) or rg.intersects(sq_rect.grow(3.5)) or g.street_hit(rc, 3.2):
				continue
			if g.cx.level(rc.grow(1.0), float(rule.get("relief_m", 2.5))) == null:
				continue
			best = cost
			out = {"rect": rc, "rot": rot, "pos": p}
	return out


static func _near_pt(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab := b - a
	var l2 := ab.dot(ab)
	return a if l2 <= 0.0 else a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0)


## The square's pieces: the centre's own (a cross, a well), then rows of stalls and what the culture sets there.
static func _square(b: Build, cen: Dictionary, tr: Dictionary, cr: Dictionary, crot: int, half: Vector2, gy: float, is_town: bool) -> Array:
	var cx := b.g.cx
	var pieces: Array = []
	var spots: Array = (cen["pieces"] as Array).duplicate()
	var own: Array = cr.get("square_pieces", [])
	if is_town and not own.is_empty():
		spots = own.duplicate()
	var lh := half if (crot & 1) == 0 else Vector2(half.y, half.x)
	if is_town:
		# Market rows: stalls in two lines either side of the middle, a way left open down the square.
		var n := int(floor((lh.x - 4.0) / 4.5))
		for row: float in [-1.0, 1.0]:
			for k in range(-n, n + 1):
				if k == 0:
					continue
				var p := Vector2(float(k) * 4.5, row * (lh.y - 3.5))
				if spots.any(func(q: Array) -> bool: return Vector2(float(q[1]), float(q[2])).distance_to(p) < 3.6):
					continue
				if RealmRng.draw_f01(cx.s, cx.ent, C_PLACE, 200 + k * 2 + int(row)) < float(cr.get("stalls", 0.6)):
					spots.append(["market_stall", p.x, p.y])
	var i := 0
	for pc: Array in spots:
		var lp := Vector2(float(pc[1]), float(pc[2]))
		if absf(lp.x) > lh.x - 1.0 or absf(lp.y) > lh.y - 1.0:
			lp = Vector2(clampf(lp.x, -lh.x + 1.5, lh.x - 1.5), clampf(lp.y, -lh.y + 1.5, lh.y - 1.5))
		var wp := SettlementPlanner._snap(b.g.c + SitePlan.turn(crot, lp))
		var type := String(pc[0])
		var kind := "structure" if (b.r["footprints"] as Dictionary).has(type) else "prop"
		var rot := crot if lp.y >= 0.0 else (crot + 2) & 3
		SettlementPlanner._part(cx, "c", "%s_c%d" % [b.sid, i], kind, type, wp, rot if type == "market_stall" else crot, 31 + i * 7 + cx.s % 97, gy, b.style)
		pieces.append({"type": type, "pos": wp})
		i += 1
	return pieces


# ------------------------------------------------------------------ 6 the wall

## The wall of the plan's `walls` round what stands inside `core` (the buildings and yards): records [{type, pos, rot, y,
## gate, side, half, dir, sx}], the parts and pads laid. A second ring (rings 2) is the older wall, half gone.
static func build_wall(b: Build, walls: Dictionary, tr: Dictionary, ms: Array, s: int, ent: int) -> Array:
	var wr: Dictionary = (tr.get("walls", {}) as Dictionary).get(String(walls.get("type", "none")), {})
	var g := b.g
	var pts := PackedVector2Array()
	for q: Dictionary in b.buildings:
		var h: Vector2 = q["half"]
		var p: Vector2 = q["pos"]
		for v: Vector2 in [Vector2(h.x, h.y), Vector2(-h.x, h.y), Vector2(h.x, -h.y), Vector2(-h.x, -h.y)]:
			pts.append(p + v)
	for rc: Rect2 in b.grounds:
		for v2: Vector2 in [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y)]:
			pts.append(v2)
	var poly := hull(g, pts, float(wr.get("margin_m", 7.0)))
	b.wall_poly = poly
	var out := _ring_of(b, poly, wr, ms, 0.0, 0)
	if int(walls.get("rings", 1)) > 1:
		# The first wall, outgrown: round the oldest third, a good part of it pulled down for its stone.
		var ds: Array = b.buildings.map(func(x: Dictionary) -> float: return (x["pos"] as Vector2).distance_to(g.c))
		ds.sort()
		b.inner_r = float(ds[int(float(ds.size()) * 0.3)])
	return out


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


## Where the ray of a main street leaves the polygon: [point, edge index], [] when it does not.
static func _crossing(poly: PackedVector2Array, way: PackedVector2Array) -> Array:
	for i in range(1, way.size()):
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
			if t >= 0.0 and t <= 1.0 and u >= 0.0 and u <= 1.0:
				return [way[i - 1] + d * t, k, d.normalized()]
	return []


static func _ring_of(b: Build, poly0: PackedVector2Array, wr: Dictionary, ms: Array, gone: float, salt: int) -> Array:
	var g := b.g
	var cx := g.cx
	var out: Array = []
	var corners: Array = []
	for p in poly0:
		corners.append([p, ""])
	# ---- a gate square to every main street: a short face of the wall across it
	var gate_w := float(wr.get("gate_m", 9.0))
	var gates: Array = []
	for m: Dictionary in ms:
		var way: PackedVector2Array = (m["points"] as PackedVector2Array).duplicate()
		if m["real"]:
			for a0: Dictionary in SettlementPlanner.road_arms(cx.design, cx.hm):
				if String(a0["id"]) == String(m["road"]):
					way = a0["points"]
		else:
			way.append(way[way.size() - 1] + (m["dir"] as Vector2) * 60.0)
		var x := _crossing(poly0, way)
		if x.is_empty() or gates.any(func(q: Dictionary) -> bool: return (q["pos"] as Vector2).distance_to(x[0]) < 30.0):
			continue
		var d: Vector2 = x[2]
		var side := Vector2(-d.y, d.x)
		gates.append({"pos": x[0], "dir": d, "side": side, "main": m})
	for gt: Dictionary in gates:
		var gp: Vector2 = gt["pos"]
		var kept: Array = []
		for co: Array in corners:
			if String(co[1]) != "" or (co[0] as Vector2).distance_to(gp) > gate_w * 1.5:
				kept.append(co)
		corners = kept
		var pa := gp - (gt["side"] as Vector2) * gate_w * 0.5
		var pb := gp + (gt["side"] as Vector2) * gate_w * 0.5
		corners.append([pa, "g%d" % gates.find(gt)])
		corners.append([pb, "g%d" % gates.find(gt)])
	corners.sort_custom(func(p: Array, q: Array) -> bool: return _angle_key(p[0] - g.c) < _angle_key(q[0] - g.c))
	var seg := float(wr.get("segment_m", 8.0))
	var relief := float(wr.get("relief_m", 4.0))
	var n := corners.size()
	var id := 0
	for i in n:
		var a: Vector2 = corners[i][0]
		var c: Vector2 = corners[(i + 1) % n][0]
		var e := c - a
		var L := e.length()
		if L < 0.5:
			continue
		var t := e / L
		var nv := Vector2(t.y, -t.x)
		if nv.dot((a + c) * 0.5 - g.c) < 0.0:
			nv = -nv
		if String(corners[i][1]) != "" and String(corners[i][1]) == String(corners[(i + 1) % n][1]):
			var gt2: Dictionary = gates[String(corners[i][1]).trim_prefix("g").to_int()]
			if b.wall_part(String(wr.get("gate", "")), "", gt2["pos"], gt2["dir"], 1.0, relief + 2.0, true, "gate", out, id):
				id += 1
			continue
		var runs := maxi(1, int(round(L / seg)))
		var sl := L / float(runs)
		for k in runs:
			var mid := a + t * sl * (float(k) + 0.5)
			if gone > 0.0 and RealmRng.draw_f01(cx.s, cx.ent, C_WALL, 500 + salt + i * 40 + k) < gone:
				continue
			if b.wall_part(String(wr.get("segment", "")), String(wr.get("segment_variant", "")), mid, nv, (sl + 0.3) / seg, relief, false, "run", out, id, wr.get("run_half", [4.0, 1.6])):
				id += 1
	# ---- towers where the wall turns, and along its long faces
	if String(wr.get("tower", "")) != "":
		var tw_at: Array[Vector2] = []
		var gap := float(wr.get("tower_gap_m", 22.0))
		for i2 in n:
			if String(corners[i2][1]) != "":
				continue
			var p2: Vector2 = corners[i2][0]
			var e1 := (p2 - (corners[(i2 + n - 1) % n][0] as Vector2)).normalized()
			var e2 := ((corners[(i2 + 1) % n][0] as Vector2) - p2).normalized()
			if gates.any(func(q3: Dictionary) -> bool: return (q3["pos"] as Vector2).distance_to(p2) < 13.0) or tw_at.any(func(q4: Vector2) -> bool: return q4.distance_to(p2) < gap * 0.6):
				continue
			var face := Vector2(e1.y + e2.y, -e1.x - e2.x).normalized()
			if face.dot(p2 - g.c) < 0.0:
				face = -face
			if b.wall_part(String(wr["tower"]), "", p2, face, 1.0, relief + 1.0, false, "corner", out, id):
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
	var g: Ground
	var r: Dictionary
	var cr: Dictionary
	var sid := ""
	var wealth := 0
	var plots: Dictionary
	var style: Dictionary
	var streets: Array = []
	var districts: Array = []
	var pull := 1.0
	var reach := 50.0
	var buildings: Array = []
	var fields: Array = []
	var lamps: Array = []
	var grounds: Array[Rect2] = []
	var pwork: Array = []
	var wall_recs: Array = []
	var wall_poly := PackedVector2Array()
	var inner_r := 0.0
	var looks: Array = []                # oldest first
	var old_since := 0
	var boom_since := 0
	var burned_since := 0
	var burned_d := ""
	var rebuilt: Dictionary = {}
	var ash_p := 0.0
	var dwealth: Dictionary = {}
	var used := {}                       # street index -> [least, most] metres built along it

	func district_at(p: Vector2) -> String:
		return SettlementTown.district_at(districts, p, pull)

	# -------------------------------------------------------------- looks and age

	func setup_looks(pf: Dictionary, tr: Dictionary, cplan: Dictionary, s: int, ent: int) -> void:
		looks = (cr.get("looks", []) as Array).map(func(x: Array) -> Dictionary: return {"walls": String(x[0]), "roof": String(x[1])})
		if looks.is_empty():
			looks = SettlementPlanner.looks_for(r, String(style["biome"]), String(pf["trade"]), s, ent)
		dwealth = tr.get("district_wealth", {})
		rebuilt = cr.get("rebuilt_look", tr.get("district_rebuilt_look", {}))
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

	## A house's look: the oldest looks at the heart, the newest at the rim; a share strays, as people rebuild.
	func look_at(p: Vector2, n: int) -> Dictionary:
		if looks.is_empty():
			return {}
		var t := clampf(p.distance_to(g.c) / reach, 0.0, 0.999)
		var stray := RealmRng.draw_f01(g.cx.s, g.cx.ent, C_LOOK, n)
		var k := int(floor(t * float(looks.size())))
		if stray < 0.35:
			k = int(floor(stray / 0.35 * float(looks.size())))
		return looks[clampi(k, 0, looks.size() - 1)]

	## The form this people gives a type (rules town_cultures.swap: a temple is a stave hall to the fjordfolk).
	func form_of(type: String, model: String) -> String:
		var f := String((cr.get("swap", {}) as Dictionary).get(type, ""))
		return f if f != "" and (r["footprints"] as Dictionary).has(f) else model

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
		var rot := SitePlan.quarter(-nrm)
		var wh := half_of(type, rot)
		var e := absf(nrm.x) * wh.x + absf(nrm.y) * wh.y
		var hw := float(st["half_width"])
		var p0: Vector2 = pa[0]
		var pos := SettlementPlanner._snap(p0 + nrm * (hw + setback + e))
		return {"pos": pos, "rot": rot, "half": wh, "edge": p0 + nrm * hw, "nrm": nrm, "tg": tg, "across": absf(tg.x) * wh.x + absf(tg.y) * wh.y, "e": e, "setback": setback, "street": si, "k": k}

	func fits(sp: Dictionary, gap: float, any_where := false) -> bool:
		var wh: Vector2 = sp["half"]
		var foot := Rect2((sp["pos"] as Vector2) - wh, wh * 2.0)
		var cx := g.cx
		if not g.is_free(foot.grow(gap)):
			cx.miss("taken")
			return false
		if g.street_hit(foot, 0.2):
			cx.miss("street")
			return false
		if not any_where and not g.inside_rect(foot, 0.0):
			cx.miss("outline")
			return false
		if not cx.dry(foot):
			cx.miss("wet")
			return false
		var y: Variant = cx.level(foot.grow(1.0), 3.0)
		if y == null:
			cx.miss("relief")
			return false
		var door := (sp["pos"] as Vector2) + SitePlan.turn(int(sp["rot"]), Vector2(0.0, wh.y if (int(sp["rot"]) & 1) == 0 else wh.x))
		var sy := SettlementPlanner._street_y(cx, streets[int(sp["street"])], sp["edge"])
		if absf(float(y) - sy) > maxf(door.distance_to(sp["edge"]), 1.0) * float(plots["path_grade"]) + 0.6:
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
		var deep := absf(inward.x) * wh.x + absf(inward.y) * wh.y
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
		var d := String(extra.get("district", district_at(pos)))
		var bst := style.duplicate()
		var w := clampi(wealth + int(dwealth.get(d, 0)), 0, 3)
		bst["wealth"] = w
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
		SettlementPlanner._pad(cx, grp, pads)
		var bseed := 101 + n * 13 + (cx.s % 89)
		var vary := role == "home"
		if vary:
			# Homes of one model, look and wealth share a few grown prefabs (SettlementVariants): a street of a kind, not
			# of one house.
			bseed = 101 + (absi(RealmRng.hash_string("%s|%s|%d" % [model, SettlementPlanner.model_key({"model": model, "look": look}), w])) % 997) * 13 + (cx.s % 89)
		var part := SettlementPlanner._part(cx, grp, bid, "structure", model, pos, rot, bseed, y, bst)
		if vary:
			SettlementVariants.stamp(part, r, cx.s * 7919 + cx.ent * 131 + n, w, false)
		g.take(Rect2(pos - wh, wh * 2.0).grow(gap))
		var row := {"id": bid, "type": type, "model": model, "look": look, "role": role, "pos": pos, "rot": rot, "y": y, "half": wh,
			"door": door, "street": si, "group": grp, "edge": edge, "front": -nrm, "tangent": sp["tg"],
			"plot_depth": float(sp["setback"]) + 2.0 * float(sp["e"]) + float(plots["yard_depth_m"]), "plot_half": float(sp["across"]) + gap,
			"path": path_pts, "path_half_m": path_r, "yard": Rect2(), "field": Rect2(), "district": d}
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
		var y := float(cx.level(rc.grow(1.0), float(rule.get("relief_m", 2.5))))
		grounds.append(rc)
		var gname := SettlementPlanner._group(cx, p, 0, 0.0)
		var wh := SettlementPlanner._world_half(lh, rot)
		var mat := float(int(F.Mat.get(String(rule.get("ground", "")), -1))) if String(rule.get("ground", "")) != "" else -1.0
		SettlementPlanner._pad(cx, gname, PackedFloat64Array([p.x, p.y, 0.0, y, mat, wh.x, wh.y, 3.0]))
		# its own way in, from the lane before its front to its heart: what stands inside faces it
		var lane_end := float(rule.get("way", -4.0))
		var way := PackedVector2Array([p + SitePlan.turn(rot, Vector2(0.0, lh.y + 1.5)), p + SitePlan.turn(rot, Vector2(0.0, lane_end))])
		var lane := SettlementCity._lane(way, float(rule.get("way_half_m", 2.0)), 1)
		lane["court"] = String(cp["id"])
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
			var model := form_of(type, type)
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
			var sp := {"pos": pos, "rot": brot, "half": hf, "edge": edge, "nrm": -face, "tg": tg, "across": absf(tg.x) * hf.x + absf(tg.y) * hf.y,
				"e": fe, "setback": 1.0, "street": si, "k": 2.0, "y": y, "door": door}
			var extra := {"compound": String(cp["id"])}
			if rule.has("district") and not (rule["district"] as Array).is_empty():
				var dn := district_at(p)
				extra["district"] = dn
			if w.has("since"):
				extra["since"] = int(w["since"])
				extra["fate"] = w.get("fate", [])
			raise(sp, type, String(w.get("role", "work")), model, 0.3, extra)
		g.taken_cells = free_was
		g.take(rc.grow(0.5))
		var n := 0
		for pr: Array in rule.get("props", []):
			var pp := SettlementPlanner._snap(p + SitePlan.turn(rot, Vector2(float(pr[1]), float(pr[2]))))
			SettlementPlanner._part(cx, gname, "%s_k%s%d_%d" % [sid, String(cp["id"]), si, n], "prop", String(pr[0]), pp, (rot + (int(pr[3]) if pr.size() > 3 else 0)) & 3, 1 + n, y, {})
			n += 1
		var wall := String(rule.get("wall", ""))
		if wall != "":
			_ward(rule, p, rot, lh, y)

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
				spans = [[-L * 0.5, -4.4], [4.4, L * 0.5]]
				wall_part(String(rule["gate"]), "", p + SitePlan.turn(rot, out_l * off), SitePlan.turn(rot, out_l), 1.0, 4.0, true, "ward", wall_recs, id, [], y)
				id += 1
			for sp: Array in spans:
				var len0 := float(sp[1]) - float(sp[0])
				var n := maxi(1, int(round(len0 / 8.0)))
				for k in n:
					var m := along * (float(sp[0]) + len0 * (float(k) + 0.5) / float(n)) + out_l * off
					wall_part(wall, "plain", p + SitePlan.turn(rot, m), SitePlan.turn(rot, out_l), (len0 / float(n) + 0.2) / 8.0, 4.0, false, "ward", wall_recs, id, [4.0, 1.6], y)
					id += 1
		if String(rule.get("tower", "")) != "":
			for cn: Vector2 in [Vector2(hx, hy), Vector2(-hx, hy), Vector2(hx, -hy), Vector2(-hx, -hy)]:
				wall_part(String(rule["tower"]), "", p + SitePlan.turn(rot, cn), SitePlan.turn(rot, Vector2(0, 1 if cn.y > 0.0 else -1)), 1.0, 4.0, false, "ward", wall_recs, id, [], y)
				id += 1

	## One piece of wall at any angle: its part (with `dir`, the way it faces, and `sx`, how far it is stretched along
	## the wall), its pads and its record. False when the ground will not have it.
	func wall_part(type: String, variant: String, p: Vector2, face: Vector2, sx: float, relief: float, gate: bool, side: String, out: Array, id: int,
			run_half: Array = [], at_y: Variant = null) -> bool:
		if type == "":
			return false
		var cx := g.cx
		var fp: Array = run_half if not run_half.is_empty() else (r["footprints"] as Dictionary).get(type, [4.0, 3.0])
		var h := Vector2(float(fp[0]) * sx, float(fp[1]))
		var t := Vector2(-face.y, face.x)
		var aabb := Vector2(absf(t.x) * h.x + absf(face.x) * h.y, absf(t.y) * h.x + absf(face.y) * h.y)
		var rc := Rect2(p - aabb, aabb * 2.0)
		if at_y == null:
			for q: Vector2 in [p - t * h.x, p, p + t * h.x]:
				if SettlementCity._wet(cx.design, q, 2.5):
					cx.miss("wall_wet")
					return false
			if not gate:
				# never across the region's roads that have no gate here (a path to a site keeps its gap)
				if g.region_road_near(p, h.x * 0.55):
					cx.miss("wall_road")
					return false
				for bb: Dictionary in buildings:
					if (Rect2((bb["pos"] as Vector2) - (bb["half"] as Vector2), (bb["half"] as Vector2) * 2.0)).grow(0.2).intersects(Rect2(p - Vector2(1.6, 1.6), Vector2(3.2, 3.2))):
						cx.miss("wall_house")
						return false
		var y: Variant = at_y if at_y != null else cx.level(Rect2(p - Vector2(2, 2), Vector2(4, 4)), relief)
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
		var part := SettlementPlanner._part(cx, grp, "%s_w%d" % [sid, id], "structure", type, p, rot, 211 + (cx.s % 53), float(y), st)
		part["dir"] = face
		part["sx"] = sx
		SettlementVariants.stamp(part, r, 0, wealth, false, true)
		g.take(rc.grow(-0.5) if minf(aabb.x, aabb.y) > 1.0 else rc)
		out.append({"type": type, "pos": p, "rot": rot, "y": float(y), "gate": gate, "side": side, "half": aabb, "dir": face, "sx": sx})
		return true

	# -------------------------------------------------------------- works and homes

	## Puts one work on the best frontage: near its district's anchor (or the water it needs), a landmark and an inn on the
	## widest street or the square itself.
	func place_work(w: Dictionary, pf: Dictionary) -> bool:
		var cx := g.cx
		var type := String(w["type"])
		var role := String(w["role"])
		var model := type
		if role == "inn" and type == _HamletTheme.settlement_lodging_type():
			var iv: Dictionary = pf.get("inn", {})
			if String(iv.get("model", "")) != "":
				model = String(iv["model"])
		model = form_of(type, model)
		var want := String(w.get("district", SettlementTown.district_of_type(type, districts)))
		var aim := g.c
		for d: Dictionary in districts:
			if String(d["id"]) == want:
				aim = d["anchor"]
		var by_water := ((pf["trade_rec"] as Dictionary).get("work_by_water", []) as Array).has(type) or ["wharf", "warehouse", "lighthouse", "fishery", "tannery", "dyeworks", "watermill"].has(type)
		var cand: Array = []
		for si in streets.size():
			var st: Dictionary = streets[si]
			if st.has("court"):
				continue
			var lv := int(st.get("level", 1))
			var pts: PackedVector2Array = st["points"]
			var L := SettlementPlanner.poly_len(pts)
			var k := 4.0
			while k < L - 2.0:
				var p: Vector2 = SettlementPlanner.poly_at(pts, k)[0]
				if g.inside(p, 4.0):
					var cost := p.distance_to(aim) + float(lv) * 5.0
					if want != "" and district_at(p) != want:
						cost += 60.0
					if by_water:
						cost = minf(float(RegionPlan.river_at(cx.design.plan, p.x, p.y)["edge_m"]), 400.0) + float(lv) * 2.0
					if role != "work" and want == "":
						cost = p.distance_to(g.c) + float(lv) * 12.0
					cand.append([cost, si, k])
				k += 3.0
		cand.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else (a[1] < b[1] if a[1] != b[1] else a[2] < b[2]))
		var tries := 0
		for cd: Array in cand:
			for side: float in [1.0, -1.0]:
				tries += 1
				var sp := spot(int(cd[1]), float(cd[2]), side, model, 0.8)
				if not fits(sp, 0.6):
					continue
				var extra := {}
				if w.has("since"):
					extra["since"] = int(w["since"])
					extra["fate"] = w.get("fate", [])
				raise(sp, type, role, model, 0.6, extra)
				return true
			if tries > 900:
				break
		return false

	## The models a home may be, by district, wealth and culture (rules town_cultures.homes: [model, weight] by wealth 0..3).
	func home_model(d: String, n: int) -> String:
		var w := clampi(wealth + int(dwealth.get(d, 0)), 0, 3)
		var hm: Variant = (cr.get("district_homes", {}) as Dictionary).get(d)
		var rows: Array = hm if hm is Array else (cr.get("homes", [[["cottage", 1]]]) as Array)[mini(w, (cr.get("homes", [[]]) as Array).size() - 1)]
		var sum := 0.0
		for row: Array in rows:
			sum += float(row[1])
		var x := RealmRng.draw_f01(g.cx.s, g.cx.ent, C_HOME, n) * sum
		for row2: Array in rows:
			x -= float(row2[1])
			if x <= 0.0:
				return String(row2[0])
		return String(rows[0][0])

	func fill_homes(want: int, trade: Dictionary, spread: float) -> int:
		var cx := g.cx
		var cur: Array = []                     # [street, side, metres along, done]
		for si in streets.size():
			if streets[si].has("court"):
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
			var model := home_model(d, n)
			var gap := lerpf(float(gaps[0]), float(gaps[1]), t) * spread + maxf(spread - 1.0, 0.0) * 4.0
			var back := lerpf(float(backs[0]), float(backs[1]), t) * spread * (0.6 + 0.8 * RealmRng.draw_f01(cx.s, cx.ent, C_HOME, 40000 + n))
			if streets[int(qq[0])]["real"]:
				back = maxf(back, 0.9)               # the region's own road keeps its verge
			var sp := spot(int(qq[0]), k0, float(qq[1]), model, back)
			# the house begins where the last one ended
			var kc := k0 + way * float(sp["across"])
			var ok := false
			for _slide in 8:                         # slide past what is in the way before looking elsewhere
				if kc > float(qq[4]) or kc < 0.0:
					break
				sp = spot(int(qq[0]), kc, float(qq[1]), model, back)
				if fits(sp, gap * 0.5):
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
			raise(sp, model, "home", model, gap * 0.5, {})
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
		var yp := SettlementPlanner._snap((sp["pos"] as Vector2) + nrm * (float(sp["e"]) + 0.75 + yh))
		var yr := Rect2(yp - Vector2(yh, yh), Vector2(yh, yh) * 2.0)
		if not g.is_free(yr) or g.street_hit(yr, 0.75) or not g.inside_rect(yr) or not cx.dry(yr):
			return
		var yy: Variant = cx.level(yr)
		if yy == null:
			return
		var grp := String(buildings[n]["group"])
		SettlementPlanner._pad(cx, grp, PackedFloat64Array([yp.x, yp.y, yh, float(yy), -1.0, 0.0, 0.0, 1.0]))
		SettlementPlanner._part(cx, grp, String(buildings[n]["id"]) + "_yard", "prop", yt, yp, int(sp["rot"]), 7 + n % 4, float(yy), {})
		g.take(yr)
		buildings[n]["yard"] = yr

	## The houses outside the gates, along the roads that leave the town.
	func suburbs(want: int, ms: Array, spread: float) -> void:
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
					if past and q.distance_to(x[0]) < 110.0:
						out.append(q)
				if out.size() < 2:
					continue
				streets.append({"points": out, "half_width": m["half_width"], "real": true, "ring": false, "from_m": 0.0, "level": 1, "suburb": true, "road": m["road"]})
				ways.append(streets.size() - 1)
		if ways.is_empty():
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
			var k := float(at.get(key, 14.0))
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

	# -------------------------------------------------------------- streets

	## Keeps the streets that lead to something: a street with houses, or one another kept street ends on; a dead end is
	## cut just past its last house.
	func trim_streets(ms: Array) -> void:
		var keep: Array[bool] = []
		for si in streets.size():
			keep.append(used.has(si) or bool(streets[si].get("main", false)) or bool(streets[si].get("round", "") == "square"))
		var kept: Array = []
		var remap := {}
		for si2 in streets.size():
			if not keep[si2]:
				continue
			var st: Dictionary = streets[si2]
			if bool(st.get("lane", false)) and not bool(st.get("ring_arc", false)) and not st.has("court") and used.has(si2):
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
			if real and (not is_town or st.has("suburb")):
				continue                                   # a village's street is the road it stands on
			var pts: PackedVector2Array = st["points"]
			var L := SettlementPlanner.poly_len(pts)
			var hw := float(st["half_width"])
			var k := 0.0
			var step := clampf(hw * 0.85, 1.25, 2.0)
			while k <= L + step * 0.5:
				var at: Vector2 = SettlementPlanner.poly_at(pts, minf(k, L))[0]
				k += step
				if real and wall_poly.size() > 2 and not g.inside(at, -4.0):
					continue
				# Better paving in the market and the great streets, mud in the poor quarter.
				var d := district_at(at)
				var lv := int(st.get("level", 1))
				var pw := clampi(w + (1 if lv == 0 or d in ["market", "noble", "palace", "temple"] else 0) - (1 if lv >= 3 or d == "slum" else 0), 0, 3)
				var mat := int(F.Mat.get(String(paving[pw]), F.Mat.DIRT))
				var y := float(st["y"]) if st.has("y") else SettlementPlanner._street_y(cx, st, at)
				var pad := PackedFloat64Array([snappedf(at.x, 0.25), snappedf(at.y, 0.25), hw, y, float(mat), 0.0, 0.0, float(lanes["apron_m"])])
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
				if g.is_free(rc) and not g.street_hit(rc, 0.1) and cx.dry(rc):
					var ly: Variant = cx.level(rc)
					if ly != null:
						var grp := SettlementPlanner._group(cx, p, si, k)
						SettlementPlanner._pad(cx, grp, PackedFloat64Array([p.x, p.y, 0.75, float(ly), -1.0, 0.0, 0.0, 0.75]))
						SettlementPlanner._part(cx, grp, "%s_l%d" % [sid, lamps.size()], "prop", String(cr.get("lamp", "lamp_post")), p, SitePlan.quarter(-tg.orthogonal() * alt), 1 + lamps.size() % 4, float(ly), {})
						lamps.append(p)
						g.take(rc)
				alt = -alt
				k += float(pl["lamp_every_m"])

	# -------------------------------------------------------------- outside the walls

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
			SettlementPlanner._part(cx, grp, "%s_f%d_field" % [sid, n], "prop", "field_corner_scarecrow" if n % 2 == 1 else "hay_rick_and_wain", p, n & 3, 3 + n % 4, float(y), {})
