class_name PlaceGround
extends RefCounted
## The ground a place of the 88 kinds stands on (data/world/place_ground.json, docs/slice/region/PLACES_GROUND.md).
## A kind names its ground in a word (a level plot, a rise, a shore, a bank to dig into ...); `fit` looks for the best of it
## near a point of the country and answers with where the place stands, which way it looks, its level, the pads that make that
## level and what lies about it. Pure: the design, the kind and the point alone. A kind whose ground is not to be had near
## there gets {} and is not placed: a lighthouse in a field is worse than none. `why` counts what was refused.
##
## Pads can only be laid while the country is designed (docs/slice/b1/PADS.md section 2), so `fit` is asked by the places'
## plan inside RegionSites.plan, never later.

const Poi := preload("res://world/pois/setpieces/poi_setpiece_plan.gd")
const REL := "world/place_ground.json"
const SNAP := Vector2(0.5, 0.5)
const STEP := 8.0                      # the search lattice
const TRIED := 26                      # how many of the best spots are looked at closely
const RING := 16
const BODIES := "surfacing/bodies/%s.json"      # the rows of the bodies, a file a lane (docs/cloud/y/BODIES.md): how much ground each needs
const LANES: Array[String] = ["y", "sk", "w", "ct", "dg", "db", "cr", "u"]
const AS_IT_IS: Array[String] = ["bridge", "channel", "shallow"]      # a floor of its own over the water: the land is not levelled for it
const KEEP_M := 2.5                    # no trunk so near to what stands there: its crown would reach through a wall
const WAY_HALF := 2.0                  # the way to its front is open so far to each side
const FRONT_FALL := 1.4                # the ground may lie so far under or over the floor three metres before its front
const FRONT_STEP := 0.5                # ... and rises no more than this over half a metre on the way there
const PORCH_FROM := -0.2               # of what is dug into a hill, the part before this (its half depth = 1) is level porch

var design: RegionDesign
var laid: Array = []                   # what `take` was given: [{pos, reach}]
var closed := Callable()               # (where, its reach) -> why nothing new may stand there, "" where it may (a running journey: WildCountry.grow)
var why := {}
var _roads := {}
var _shores := {}                      # water -> [[edge point, way out of the water, level]]
var _junctions: Array = []
var _bridges_used := {}


static var tool_reads_anew := false   # tests only: the table from the disk at every question, as it was

static func data() -> Dictionary:
	return DataRoot.load_json(REL) if tool_reads_anew else DataRoot.shared_json(REL)      # asked for every kind and every spot: read once (a wide country read it 25,000 times)


## A kind's ground with its word's common numbers beneath it; {} for a kind that has none.
static func row_of(kind: String) -> Dictionary:
	var d := data()
	var k: Dictionary = (d.get("kinds", {}) as Dictionary).get(kind, {})
	if k.is_empty():
		return {}
	var out: Dictionary = ((d["grounds"] as Dictionary)[String(k["ground"])] as Dictionary).duplicate()
	out.merge(k, true)
	var b := body_of(kind)
	if not b.is_empty():                                 # whoever builds it says how much ground it takes, and whether its floor is level
		out["half"] = b.get("half", out["half"])
		if String(b.get("lay", "level")) == "level" and not String(out["ground"]) in AS_IT_IS:
			out["level"] = true
			out["floor"] = true
	return out


## The row of the kind's body ({} while nobody has built one).
static func body_of(kind: String) -> Dictionary:
	for lane in LANES:
		var ks: Dictionary = PoiStyle._json(BODIES % lane).get("kinds", {})
		if ks.has(kind):
			return ks[kind]
	return {}


func _init(p_design: RegionDesign) -> void:
	design = p_design
	_roads = Poi._road_segments(design)


func _no(what: String) -> Dictionary:
	why[what] = int(why.get(what, 0)) + 1
	return {}


## The ground for `kind` near `near`: {} or {kind, ground, pos, y, yaw, half, level, back_m, over_m, water, water_y, water_at,
## road, way, call (where one who comes to it stands), call_y, pads, keep_rects, biome}. `reach`: how far to look (0: the word's own).
## `over`: numbers laid over the kind's row.
func fit(kind: String, near: Vector2, reach := 0.0, over := {}) -> Dictionary:
	var row := row_of(kind)
	row.merge(over, true)
	if row.is_empty():
		return _no("no_row")
	var g := String(row["ground"])
	var rch := reach if reach > 0.0 else float(row["reach_m"])
	var spots: Array = []                    # [cost, pos, yaw, extra]
	match g:
		"bridge":
			spots = _at_bridges(near, rch)
		"channel":
			spots = _at_channel(row, near, rch)
		"crossroads":
			spots = _at_crossroads(row, near, rch)
		"roadside":
			spots = _at_roadside(row, near, rch)
		"cliff":
			spots = _at_cliffs(row, near, rch)
		"shore", "headland", "shallow":
			spots = _at_water(row, near, rch)
		_:
			spots = _on_land(row, near, rch)
	spots.sort_custom(func(a: Array, b: Array) -> bool:
		var ca: float = a[0]
		var cb: float = b[0]
		if ca != cb:
			return ca < cb
		var pa: Vector2 = a[1]
		var pb: Vector2 = b[1]
		return pa.x < pb.x if pa.x != pb.x else pa.y < pb.y)
	if spots.is_empty():
		return _no(g + ":none")
	var best := {}
	for i in mini(spots.size(), TRIED):
		var out := _look(kind, row, spots[i][1], float(spots[i][2]), spots[i][3])
		if out.is_empty():
			continue
		if not row.has("flat_behind"):
			return out
		out["behind_m"] = _flat_behind(out, float(row["flat_behind"]))      # wished for, not asked: else the longest there is
		if best.is_empty() or float(out["behind_m"]) > float(best["behind_m"]):
			best = out
		if float(best["behind_m"]) >= float(row["flat_behind"]):
			break
	return best


## How far the ground behind a place runs on open, dry and within a metre and a half of its own level, `most` at the most.
func _flat_behind(g: Dictionary, most: float) -> float:
	var lh: Vector2 = g["half"]
	for m in range(5, int(most) + 1, 5):
		for sd: float in [-1.0, 0.0, 1.0]:
			var p := (g["pos"] as Vector2) + Poi.turn_yaw(float(g["yaw"]), Vector2(sd * lh.x, -lh.y - m))
			if Poi.wet(design, p.x, p.y) or absf(design.design_height(p.x, p.y) - float(g["y"])) > 1.5 or RegionSites._road_at(design, p.x, p.y).x < 0.5 \
					or design.woods(p.x, p.y) > 0.5:
				return m - 5.0
	return most


## The place stands there: nothing else is put on it.
func take(rec: Dictionary) -> void:
	laid.append(rec)
	if rec.has("bridge"):
		_bridges_used[rec["bridge"]] = true


# ------------------------------------------------------------------ a camp that moves with the season

const CAMP_RINGS := [340.0, 480.0, 640.0, 820.0]
const CAMP_FOUND := 6                   # so many grounds are weighed against each other

## The grounds a camp moves between, its own (`first`, already taken) among them: two or three like any other ground, each
## `apart_m` or more from the rest and in the kind's `lands`, with `season` ("summer": the open and high one, "winter": the
## sheltered one, "between": spring and autumn), `open_m` (over the land round it, less its woods) and `water_m` (to the
## nearest water, -1: none near). One alone where the land has no second.
func seasons(first: Dictionary) -> Array:
	var kind := String(first["kind"])
	var row := row_of(kind)
	var apart := float(row["apart_m"])
	var lands: Array = row["lands"]
	var found: Array = [first]
	var pl := design.playable().grow(-60.0)
	for ring: float in CAMP_RINGS:
		for a in 8:
			var near: Vector2 = (first["pos"] as Vector2) + Vector2.from_angle(TAU * (a + 0.5 * (CAMP_RINGS.find(ring) % 2)) / 8.0) * ring
			if found.size() > CAMP_FOUND or not pl.has_point(near) or not lands.has(design.biome_at(near.x, near.y)):
				continue
			var g := fit(kind, near, 0.0, {"off_road": row["season_off_road"]})
			if g.is_empty() or not lands.has(String(g["biome"])) or found.any(func(o: Dictionary) -> bool: return (o["pos"] as Vector2).distance_to(g["pos"]) < apart):
				continue
			found.append(g)
	for g2: Dictionary in found:
		var c: Vector2 = g2["pos"]
		var sum := 0.0
		for a2 in RING:
			var q := c + Vector2.from_angle(TAU * a2 / RING) * 64.0
			sum += design.design_height(q.x, q.y) / RING
		g2["open_m"] = float(g2["y"]) - sum - design.woods(c.x, c.y) * 4.0
		g2["water_m"] = water_m(c, float(row["water_m"]))
	if found.size() < 2:
		return found
	# A camp drinks: a ground far from water is taken only where there is no other.
	var out: Array = [first]
	var rest := found.slice(1)
	var hi: Dictionary = rest[0]
	var lo: Dictionary = rest[0]
	for g3: Dictionary in rest:
		if float(g3["open_m"]) - _dry(g3) > float(hi["open_m"]) - _dry(hi):
			hi = g3
		if float(g3["open_m"]) + _dry(g3) < float(lo["open_m"]) + _dry(lo):
			lo = g3
	out.append(hi)
	if not is_same(lo, hi):
		out.append(lo)
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["open_m"]) > float(q["open_m"]))
	for i in out.size():
		out[i]["season"] = "summer" if i == 0 else ("winter" if i == out.size() - 1 else "between")
		if not is_same(out[i], first):
			take(out[i])
	return out


static func _dry(g: Dictionary) -> float:
	return 6.0 if float(g["water_m"]) < 0.0 else 0.0


## Metres to the nearest water of any kind, within `most`; -1: none.
func water_m(p: Vector2, most: float) -> float:
	var best := INF
	for w: String in ["river", "lake"]:
		for e: Array in _edges(w):
			best = minf(best, (e[0] as Vector2).distance_to(p))
	for m in range(15, int(minf(best, most)), 10):       # the mires and springs, which keep no list of edges
		for a in RING:
			var q := p + Vector2.from_angle(TAU * a / RING) * m
			if Poi.wet(design, q.x, q.y):
				return float(m)
	return best if best <= most else -1.0


# ------------------------------------------------------------------ where to look

func _road_m(p: Vector2) -> float:
	return maxf(Poi._road_dist(_roads, p), 0.0)


var _stretches: Array = []              # the roads in lengths of 24 points: [id, from, to, middle, how far it reaches]

## The nearest point of a road and its id: [point, id, metres from the road's middle].
func road_near(p: Vector2, most := 400.0) -> Array:
	var best := most
	var at := Vector2.INF
	var id := ""
	if _stretches.is_empty():
		for rid0: String in design.road_splines:
			var poly0: PackedVector2Array = design.road_splines[rid0]
			for from in range(1, poly0.size(), 24):
				var to := mini(from + 24, poly0.size())
				var box := Rect2(poly0[from - 1], Vector2.ZERO)
				for k in range(from, to):
					box = box.expand(poly0[k])
				_stretches.append([rid0, from, to, box.get_center(), box.size.length() * 0.5])
	for st: Array in _stretches:
		if (st[3] as Vector2).distance_to(p) - float(st[4]) > best:      # none of it is nearer
			continue
		var rid := String(st[0])
		var poly: PackedVector2Array = design.road_splines[rid]
		for i in range(int(st[1]), int(st[2])):
			if poly[i].distance_to(p) > best + poly[i].distance_to(poly[i - 1]):
				continue
			var q := Geometry2D.get_closest_point_to_segment(p, poly[i - 1], poly[i])
			var d := q.distance_to(p)
			if d < best:
				best = d
				at = q
				id = rid
	return [at, id, best]


func _yaw_to(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


func _off(row: Dictionary) -> Vector2:
	var v: Array = row["off_road"]
	return Vector2(float(v[0]), float(v[1]))


func _lh(row: Dictionary) -> Vector2:
	var h: Array = row["half"]
	return Vector2(float(h[0]), float(h[1]))


var _asked_at := Vector2.INF
var _asked_h: Dictionary = {}           # lattice half width -> its heights
var _asked_over: Dictionary = {}        # point -> how far it stands over the ground round it
var _asked_woods: Dictionary = {}       # point -> RegionDesign.woods

## Level plots, open land, woods, rises, banks and mires: a lattice of heights round `near`, once, and each word's own liking.
func _on_land(row: Dictionary, near: Vector2, rch: float) -> Array:
	var g := String(row["ground"])
	var off := _off(row)
	var lh := _lh(row)
	var m := 7                                          # lattice steps beyond the reach, for what lies round a spot
	var n := int(rch / STEP) + m
	var w := n * 2 + 1
	var o := (near / STEP).round() * STEP - Vector2(n, n) * STEP
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for j in w:
		for i in w:
			xs.append(o.x + i * STEP)
			zs.append(o.y + j * STEP)
	if near != _asked_at:                               # several kinds are tried on one spot: what the land is there is asked once
		_asked_at = near
		_asked_h.clear()
		_asked_over.clear()
		_asked_woods.clear()
	if not _asked_h.has(n):
		_asked_h[n] = design.design_heights(xs, zs)
	var h: PackedFloat64Array = _asked_h[n]
	var out: Array = []
	var rds: PackedFloat32Array = _roads["d"]           # (_road_m, for thousands of points)
	var rn := int(_roads["n"])
	var ro: Vector2 = _roads["o"]
	var rc := float(_roads["cell"])
	var less := lh.length() * 0.6
	for j in range(m, w - m):
		for i in range(m, w - m):
			var p := o + Vector2(i, j) * STEP
			var far := p.distance_to(near)
			if far > rch or maxf(absf(p.x), absf(p.y)) < RegionDesign.HALF_B + 24.0:
				continue
			var rd := maxf(float(rds[clampi(int(floor((p.y - ro.y) / rc)), 0, rn - 1) * rn + clampi(int(floor((p.x - ro.x) / rc)), 0, rn - 1)]) - 3.0, 0.0) - less
			if rd < off.x - 16.0 or rd > off.y:
				continue
			var k := j * w + i
			var gx := (h[k + 1] - h[k - 1]) / (2.0 * STEP)
			var gz := (h[k + w] - h[k - w]) / (2.0 * STEP)
			var slope := sqrt(gx * gx + gz * gz)
			var cost := far * 0.012
			var yaw := NAN
			var extra := {}
			match g:
				"rise":
					var top := h[k] >= h[k + 1] - 0.6 and h[k] >= h[k - 1] - 0.6 and h[k] >= h[k + w] - 0.6 and h[k] >= h[k - w] - 0.6
					if not top:
						continue
					var over: float = _asked_over.get(p, INF)
					if is_inf(over):
						var sum := 0.0
						for a in RING:
							var q := Vector2.from_angle(TAU * a / RING) * 6.0
							sum += h[(j + roundi(q.y)) * w + i + roundi(q.x)]
						over = h[k] - sum / RING
						_asked_over[p] = over
					if over < float(row["over"]):
						continue
					cost -= minf(over, 9.0) * 0.6
					extra = {"over_m": over}
				"bank":
					if slope < 0.16 or slope > 1.1:
						continue
					var dn := Vector2(-gx, -gz) / slope
					yaw = atan2(dn.x, dn.y)
					cost += absf(slope - 0.4) * 5.0
				"wood":
					if slope > 0.3:
						continue
					cost += slope * 14.0
				_:
					var most := float(row["relief"]) / maxf(minf(lh.x, lh.y), 3.0) * 0.8
					if slope > most:
						continue
					cost += slope * 16.0
			out.append([cost, p, yaw, extra])
	if g == "wood":                                     # the woods and the mires are asked of the likeliest spots only
		out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		out = out.slice(0, 160).filter(func(s: Array) -> bool:
			var wp: Vector2 = s[1]
			var wd: float = _asked_woods.get(wp, INF)
			if is_inf(wd):
				wd = design.woods(wp.x, wp.y)
				_asked_woods[wp] = wd
			s[0] = float(s[0]) - wd * 2.0
			return wd >= float(row["woods"]))
	elif g == "mire":
		out = _by_mires(out, lh)
	return out


## Dry spots with standing water before them that is no river's and no lake's.
func _by_mires(spots: Array, lh: Vector2) -> Array:
	var out: Array = []
	for s: Array in spots:
		var p: Vector2 = s[1]
		if Poi.wet(design, p.x, p.y):
			continue
		for a in 8:
			var dir := Vector2.from_angle(TAU * a / 8.0)
			var q := p + dir * (lh.y + 5.0)
			if not Poi.wet(design, q.x, q.y) or design._query_river_info(q.x, q.y).x < 6.0:
				continue
			out.append([s[0], p, atan2(dir.x, dir.y), {"water": "mire", "water_y": design.water_at(q.x, q.y), "water_at": q}])
			break
		if out.size() >= TRIED:
			break
	return out


func _at_bridges(near: Vector2, rch: float) -> Array:
	var out: Array = []
	for i in design.bridges.size():
		var b: Dictionary = design.bridges[i]
		var p: Vector2 = b["pos"]
		if p.distance_to(near) <= rch and not _bridges_used.has(i):
			var dir: Vector2 = b["dir"]
			if dir.dot(near - p) < 0.0:
				dir = -dir
			out.append([p.distance_to(near), p, atan2(dir.x, dir.y), {"bridge": i, "deck_y": float(b["deck_y"]), "water": "river", "water_y": float(b["water_y"]),
				"water_at": p, "half_len": float(b["half_len"]), "half_width": float(b["half_width"])}])
	return out


## A narrow stretch of the river with no bridge on it: the place lies across the water, its front (+Z) upstream.
func _at_channel(row: Dictionary, near: Vector2, rch: float) -> Array:
	var rv: Dictionary = design.plan.get("river", {})
	var pts: PackedVector2Array = rv.get("points", PackedVector2Array())
	var wide: Array = row["wide"]
	var out: Array = []
	for i in range(1, pts.size() - 1):
		var d := pts[i].distance_to(near)
		if d > rch or maxf(absf(pts[i].x), absf(pts[i].y)) < RegionDesign.HALF_B + 60.0:
			continue
		var tg := (pts[i + 1] - pts[i - 1]).normalized()
		for q: float in [0.0, 0.33, 0.67]:
			var c := pts[i].lerp(pts[i + 1], q).snapped(SNAP)
			var nrm := Vector2(-tg.y, tg.x)
			var a := Poi._edge_along(design, c, nrm, 30.0)
			var b := Poi._edge_along(design, c, -nrm, 30.0)
			if a < 0.0 or b < 0.0 or a + b < float(wide[0]) or a + b > float(wide[1]):
				continue
			var mid := c + nrm * (a - b) * 0.5
			out.append([d * 0.02, mid, atan2(-tg.x, -tg.y), {"water": "river", "water_y": design.water_at(c.x, c.y), "water_at": mid, "span_half": (a + b) * 0.5}])
	return out


func _at_roadside(row: Dictionary, near: Vector2, rch: float) -> Array:
	var lh := _lh(row)
	var off := _off(row)
	var out: Array = []
	for rid: String in design.road_ids:
		var poly: PackedVector2Array = design.road_splines[rid]
		var hw := 3.5 if int(design.road_kinds.get(rid, 0)) == 1 else 2.5
		for i in range(1, poly.size() - 1):
			if poly[i].distance_to(near) > rch:
				continue
			var tg := (poly[i + 1] - poly[i - 1]).normalized()
			for sd: float in [1.0, -1.0]:
				var nrm := Vector2(-tg.y, tg.x) * sd
				for f: float in [0.2, 0.7]:
					var p := poly[i] + nrm * (hw + lerpf(off.x, off.y, f) + lh.y)
					out.append([poly[i].distance_to(near) * 0.05 + f, p, atan2(-nrm.x, -nrm.y), {}])
	return out


## Where three ways meet or more, outside Belorgard.
func _at_crossroads(row: Dictionary, near: Vector2, rch: float) -> Array:
	if _junctions.is_empty():
		var ends := {}
		for rid: String in design.road_ids:
			var poly: PackedVector2Array = design.road_splines[rid]
			for q: Vector2 in [poly[0], poly[poly.size() - 1]]:
				var key := Vector2i((q / 2.0).round())
				ends[key] = int(ends.get(key, 0)) + 1
		for key: Vector2i in ends:
			if int(ends[key]) >= 3:
				_junctions.append(Vector2(key) * 2.0)
	var out: Array = []
	for j: Vector2 in _junctions:
		if j.distance_to(near) > rch:
			continue
		for s: Array in _at_roadside(row, j, 26.0):
			if (s[1] as Vector2).distance_to(j) < 22.0:
				out.append([float(s[0]) + j.distance_to(near) * 0.01, s[1], s[2], {"cross": j}])
	return out


func _at_cliffs(row: Dictionary, near: Vector2, rch: float) -> Array:
	var out: Array = []
	var lh := _lh(row)
	for c: Dictionary in _cliffs():
		var p: Vector2 = c["pos"]
		if p.distance_to(near) > rch or float(c["relief"]) < float(row["back"]):
			continue
		var f: Vector2 = c["facing"]
		for out_m: float in [0.0, 3.0, 6.0, 9.0]:
			out.append([p.distance_to(near) * 0.02 - float(c["relief"]) * 0.3 + out_m * 0.2, p + f * (lh.y - 3.0 + out_m), atan2(f.x, f.y), {"back_m": float(c["relief"])}])
	return out


var _cliff_list: Array = []
var _cliffs_read := false

## Feet of the country's cliffs. (RegionDesign.cave_mouths keeps its answer from its first call on, and leaves out what lies
## near a pad: asked here, before every pad is laid, it would answer the dungeons otherwise. So the list is made afresh.)
func _cliffs() -> Array:
	if not _cliffs_read:
		_cliffs_read = true
		var was: Array = [design._caves, design._caves_done]
		design._caves = []
		design._caves_done = false
		_cliff_list = design.cave_mouths()
		design._caves = was[0]
		design._caves_done = was[1]
	return _cliff_list


## The edges of a water: [edge point, way out of the water, surface].
func _edges(water: String) -> Array:
	if _shores.has(water):
		return _shores[water]
	var out: Array = []
	if water == "lake":
		for lk: Dictionary in design.lakes:
			var c: Vector2 = lk["pos"]
			var rad := float(lk["radius"])
			var n := maxi(int(TAU * rad / 9.0), 8)
			for a in n:
				var dir := Vector2.from_angle(TAU * a / n)
				var e := Poi._edge_along(design, c, dir, rad * 1.7)
				if e > 0.0:
					out.append([c + dir * e, dir, float(lk["level"])])
	elif water == "river":
		var rv: Dictionary = design.plan.get("river", {})
		var pts: PackedVector2Array = rv.get("points", PackedVector2Array())
		var hws: PackedFloat32Array = rv.get("half_width", PackedFloat32Array())
		for i in range(1, pts.size() - 1):
			if maxf(absf(pts[i].x), absf(pts[i].y)) < RegionDesign.HALF_B + 40.0:
				continue
			var tg := (pts[i + 1] - pts[i - 1]).normalized()
			for sd: float in [1.0, -1.0]:
				var nrm := Vector2(-tg.y, tg.x) * sd
				var e2 := Poi._edge_along(design, pts[i], nrm, (hws[i] if i < hws.size() else 6.0) + 40.0)
				if e2 > 0.0:
					out.append([pts[i] + nrm * e2, nrm, design.water_at(pts[i].x, pts[i].y)])
	_shores[water] = out
	return out


func _at_water(row: Dictionary, near: Vector2, rch: float) -> Array:
	var g := String(row["ground"])
	var lh := _lh(row)
	var out: Array = []
	var tier := 0.0
	for water: String in row["water"]:
		tier += 20.0
		var edges: Array = []
		if water == "mire":
			for s: Array in _on_land({"ground": "mire", "half": [lh.x, 1.0], "off_road": row["off_road"], "relief": 2.0}, near, minf(rch, 260.0)):
				var dir := Vector2(sin(float(s[2])), cos(float(s[2])))
				for m in range(1, 14):
					var q := (s[1] as Vector2) + dir * float(m) * 0.5
					if Poi.wet(design, q.x, q.y):
						edges.append([q, -dir, float((s[3] as Dictionary)["water_y"])])
						break
		else:
			edges = _edges(water)
		for e: Array in edges:
			var p: Vector2 = e[0]
			var up: Vector2 = e[1]
			var d := p.distance_to(near)
			if d > rch:
				continue
			if row.has("across") and not range(1, int(row["across"]) + 1).all(func(m: int) -> bool: return Poi.wet(design, p.x - up.x * m, p.y - up.y * m)):
				why["water:across"] = int(why.get("water:across", 0)) + 1
				continue
			var x := {"water": water, "water_y": float(e[2]), "water_at": p}
			var yaw := atan2(-up.x, -up.y)
			match g:
				"shore":
					for back: float in [0.5, 2.0, 4.0]:
						out.append([tier + d * 0.02 + back * 0.1, p + up * (lh.y + back), yaw, x])
				"shallow":                                  # its back on the bank, its front as far in as a man may wade
					for into: float in ([0.45, 0.7, 0.2] if not row.has("edge_z") else [absf(float(row["edge_z"])) / lh.y]):
						out.append([tier + d * 0.02 + absf(into - 0.45), p - up * (lh.y * into), yaw, x])
				"headland":
					for back2: float in [lh.y + 2.0, lh.y + 8.0, lh.y + 16.0, lh.y + 26.0]:
						var q := p + up * back2
						var over := design.design_height(q.x, q.y) - float(e[2])
						if over < float(row["over"]):
							continue
						out.append([tier + d * 0.01 + back2 * 0.08 - minf(over, 14.0) * 0.5, q, yaw, x.merged({"over_m": over})])
	return out


# ------------------------------------------------------------------ the close look

func _look(kind: String, row: Dictionary, at: Vector2, yaw_in: float, extra: Dictionary) -> Dictionary:
	var g := String(row["ground"])
	var cl: Dictionary = data()["clear"]
	var lh := _lh(row)
	var reach := lh.length()
	var c := at.snapped(SNAP)
	var x := extra.duplicate()
	if closed.is_valid():
		var whose := String(closed.call(at, reach if g != "bridge" else maxf(reach, float(x["half_len"]) + 3.0)))
		if whose != "":
			return _no(g + ":" + whose)
	if g == "bridge":
		lh = Vector2(maxf(lh.x, float(x["half_width"]) + 1.5), float(x["half_len"]) + 3.0)
		if float(x["half_len"]) > float(row.get("span_max", 99.0)):
			return _no("bridge:span")
		var deck := float(x["deck_y"])
		var bed := deck
		for k0 in 9:
			var bq := at + Vector2(sin(yaw_in), cos(yaw_in)) * lerpf(-1.0, 1.0, k0 / 8.0) * float(x["half_len"])
			bed = minf(bed, design.design_height(bq.x, bq.y))
		x["span_half"] = float(x["half_len"])
		x["lane_half"] = float(x["half_width"])
		x["drop_m"] = deck - bed
		return _record(kind, row, at, deck, yaw_in, lh, PackedFloat64Array(), x)
	if maxf(absf(c.x), absf(c.y)) < RegionDesign.HALF_B + 24.0 + reach or not design.playable().grow(-float(cl["edge_m"]) - reach).has_point(c):
		return _no(g + ":edge")
	if row.has("lands") and not (row["lands"] as Array).has(design.biome_at(c.x, c.y)):      # not over the border of its lands either
		return _no(g + ":land")
	for hm: Dictionary in design.hamlets:
		if (hm["pos"] as Vector2).distance_to(c) < float(hm["radius_m"]) + float(cl["town_m"]) + reach:
			return _no(g + ":town")
	for b: Dictionary in design.bridges:
		if (b["pos"] as Vector2).distance_to(c) < float(b["half_len"]) + float(cl["bridge_m"]) + reach:
			return _no(g + ":bridge")
	for ds: Dictionary in design.plan.get("sites", []):
		if (ds["pos"] as Vector2).distance_to(c) < float(cl["mouth_m"]) + reach:
			return _no(g + ":mouth")
	for o: Dictionary in laid:
		if (o["pos"] as Vector2).distance_to(c) < (o["half"] as Vector2).length() + reach + float(cl["place_m"]):
			return _no(g + ":place")
	var yaw := yaw_in
	var road := road_near(c)
	if is_nan(yaw):                                      # it looks to its road
		yaw = _yaw_to(c, road[0]) if (road[0] as Vector2).is_finite() else 0.0
	var ca := absf(cos(yaw))
	var sa := absf(sin(yaw))
	var half := Vector2(ca * lh.x + sa * lh.y, sa * lh.x + ca * lh.y)
	var mine := Rect2(c - half, half * 2.0)
	var wide := mine.grow(float(cl["site_m"]))
	if _near_sites(wide):
		return _no(g + ":site")
	# The footprint, each 2 m: roads, water, relief.
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	var fr := PackedFloat64Array()                       # how far toward the front, -1..1
	var nx := maxi(int(ceil(lh.x)), 2)
	var nz := maxi(int(ceil(lh.y)), 2)
	for i in nx + 1:
		for j in nz + 1:
			var v := Vector2(-lh.x + lh.x * 2.0 * i / nx, -lh.y + lh.y * 2.0 * j / nz)
			var p := c + Poi.turn_yaw(yaw, v)
			xs.append(p.x)
			zs.append(p.y)
			fr.append(v.y / lh.y)
	var by_road := float(road[2]) < reach + 12.0
	var hs := design.design_heights(xs, zs)
	var lo := INF
	var hi := -INF
	var sum := 0.0
	var sum_n := 0
	var dug := g in ["bank", "cliff"]
	if g == "channel":
		return _banks(kind, row, c, yaw, lh, x, by_road)
	if not dug and g != "shallow":                       # most spots fall here, and their heights are known: before water and roads are asked of each point
		for h0: float in hs:
			lo = minf(lo, h0)
			hi = maxf(hi, h0)
		if hi - lo > float(row["relief"]):
			return _no(g + ":relief")
	var back := 0.0
	var wet_n := 0
	for k in xs.size():
		if by_road and RegionSites._road_at(design, xs[k], zs[k]).x < float(cl["road_m"]):
			return _no(g + ":road")
		if Poi.wet(design, xs[k], zs[k]):
			if g != "shallow":
				return _no(g + ":water")
			wet_n += 1
		if dug and fr[k] < PORCH_FROM:                    # what goes into the hill may rise with it
			continue
		lo = minf(lo, hs[k])
		hi = maxf(hi, hs[k])
		sum += hs[k]
		sum_n += 1
	var y := sum / sum_n
	if g == "shallow":
		if wet_n < xs.size() / 4 or wet_n > xs.size() * 9 / 10:
			return _no(g + ":depth")
		y = float(x["water_y"])
	elif g == "rise":
		# The search asked the knoll's top; a wide body stands at the middle height of its whole floor, on a narrow one hardly over its land.
		if y - (design.design_height(at.x, at.y) - float(x.get("over_m", INF))) < float(row["over"]) - 1.75:
			return _no("rise:narrow")
	elif g == "bank":
		# Its porch lies level before the foot; what rises behind that is the hill.
		var f := Poi.turn_yaw(yaw, Vector2(0.0, 1.0))
		var s := Poi.turn_yaw(yaw, Vector2(1.0, 0.0))
		back = INF
		for sd: float in ([-0.6, 0.0, 0.6] if not row.has("wide") else [-1.5, 0.0, 1.5]):
			var b2 := c - f * (lh.y + 6.0) + s * sd * lh.x
			back = minf(back, design.design_height(b2.x, b2.y) - y)
		if back < float(row["back"]):
			return _no(g + ":low")
		if hi - lo > float(row["relief"]):
			return _no(g + ":relief")
		if row.has("floor") and back > float(row.get("back_max", 8.0)):      # its whole floor is cut into the hill: no wall of bare earth
			return _no(g + ":high")
		x["back_m"] = back
	elif hi - lo > float(row["relief"]):
		return _no(g + ":relief")
	y = snappedf(y, 0.25) if g != "shallow" else y
	# No edge to fall from at its rim, but where the ground is one.
	if not g in ["cliff", "bank", "headland", "shallow", "shore"]:
		var ex := PackedFloat64Array()
		var ez := PackedFloat64Array()
		for a in RING:
			var dir := Vector2.from_angle(TAU * a / RING)
			var q := c + Poi.turn_yaw(yaw, Vector2(clampf(dir.x * 99.0, -lh.x, lh.x), clampf(dir.y * 99.0, -lh.y, lh.y)) + dir * 8.0)
			ex.append(q.x)
			ez.append(q.y)
		var eh := design.design_heights(ex, ez)
		for a2 in RING:
			if absf(eh[a2] - y) > float(cl["drop_m"]) + float(row["relief"]) * 0.5:
				return _no(g + ":edge_drop")
	if g == "shore":                                      # its front meets the water
		var tip := c + Poi.turn_yaw(yaw, Vector2(0.0, lh.y + 6.0))
		if not Poi.wet(design, tip.x, tip.y):
			return _no(g + ":dry")
	var pads := PackedFloat64Array()
	if bool(row.get("level", false)):
		var ap := float(cl["apron_m"])
		var pc := c
		var ph := lh
		if dug and not row.has("floor"):                  # only the porch: what stands there goes over the hill behind
			ph.y = lh.y * (1.0 - PORCH_FROM) * 0.5
			pc += Poi.turn_yaw(yaw, Vector2(0.0, lh.y - ph.y))
		if absf(fmod(yaw, PI * 0.5)) > 0.001:
			pads = Poi._disc_chain(pc, yaw, ph, y, -1.0, ap)
		else:
			var pa := Poi.turn_yaw(yaw, ph).abs()
			pads = PackedFloat64Array([pc.x, pc.y, 0.0, y, -1.0, pa.x, pa.y, ap])
		for p2 in range(0, pads.size(), RegionPageField.PAD_N):
			if not RegionSites.pad_allowed(design, pads, p2):
				return _no(g + ":pad")
			# A pad's rim lies on no road and in no water.
			var rim := maxf(pads[p2 + 2], 0.0) + ap
			if by_road and g != "shallow":
				for a3 in RING:
					var q2 := Vector2(pads[p2], pads[p2 + 1]) + Vector2.from_angle(TAU * a3 / RING) * (rim + pads[p2 + 5])
					if RegionSites._road_at(design, q2.x, q2.y).x < 0.5:
						return _no(g + ":pad_road")
	if x.has("water_at") and g in ["shallow", "shore", "mire"]:
		x["edge_z"] = ((x["water_at"] as Vector2) - c).dot(Poi.turn_yaw(yaw, Vector2(0.0, 1.0)))      # where along it the water begins
		if String(row.get("faces", "")) == "land":           # its front is the way in, the water behind it
			yaw = wrapf(yaw + PI, -PI, PI)
			x["edge_z"] = -float(x["edge_z"])
	if not front_is_water(row):                            # a man walks up to it
		var fq := c + Poi.turn_yaw(yaw, Vector2(0.0, lh.y + float(cl["apron_m"])))
		if Poi.wet(design, fq.x, fq.y) or absf(design.design_height(fq.x, fq.y) - y) > FRONT_FALL:
			return _no(g + ":front")
		var fx := PackedFloat64Array()
		var fz := PackedFloat64Array()
		var near := 0 if not pads.is_empty() else ceili(float(cl["apron_m"]) * 2.0)      # nothing is levelled there: from its very foot on
		for q0 in 8 + near:
			var fp := fq + Poi.turn_yaw(yaw, Vector2(0.0, 0.5 * (q0 - near)))
			fx.append(fp.x)
			fz.append(fp.y)
		var fh := design.design_heights(fx, fz)
		for q1 in range(1, fh.size()):
			if absf(fh[q1] - fh[q1 - 1]) > FRONT_STEP:
				return _no(g + ":front")
	x["road"] = String(road[1])
	if (road[0] as Vector2).is_finite() and float(road[2]) < 70.0 and not g in ["bridge"]:
		x["way"] = PackedVector2Array([c + Poi.turn_yaw(yaw, Vector2(0.0, lh.y)), road[0]])
	return _record(kind, row, c, y, yaw, lh, pads, x)


var _site_rects := {}                   # Vector2i (SITE_CELL_M) -> the kept ground of what the design has laid there; asked for every spot, and no site is added while places are sought
var _site_rects_of := -1
const SITE_CELL_M := 64.0

## Does any site keep ground that `rc` would take?
func _near_sites(rc: Rect2) -> bool:
	if _site_rects_of != design.sites.size():
		_site_rects_of = design.sites.size()
		_site_rects.clear()
		for st: Dictionary in design.sites:
			for kr: Rect2 in st["keep_rects"]:
				for j in range(floori(kr.position.y / SITE_CELL_M), floori(kr.end.y / SITE_CELL_M) + 1):
					for i in range(floori(kr.position.x / SITE_CELL_M), floori(kr.end.x / SITE_CELL_M) + 1):
						var key := Vector2i(i, j)
						if not _site_rects.has(key):
							_site_rects[key] = []
						(_site_rects[key] as Array).append(kr)
	for j in range(floori(rc.position.y / SITE_CELL_M), floori(rc.end.y / SITE_CELL_M) + 1):
		for i in range(floori(rc.position.x / SITE_CELL_M), floori(rc.end.x / SITE_CELL_M) + 1):
			for kr: Rect2 in _site_rects.get(Vector2i(i, j), []):
				if kr.intersects(rc):
					return true
	return false


## The two banks of a channel: dry, off the roads, near one level, and made level where a thing stands on them.
func _banks(kind: String, row: Dictionary, c: Vector2, yaw: float, lh: Vector2, x: Dictionary, by_road: bool) -> Dictionary:
	var span := float(x["span_half"])
	var lo := INF
	var hi := -INF
	var sum := 0.0
	var n := 0
	for sd: float in [-1.0, 1.0]:
		for i in 4:
			for z: float in [-5.0, 0.0, 5.0]:
				var p := c + Poi.turn_yaw(yaw, Vector2(sd * (span + 1.5 + 2.0 * i), z))
				if Poi.wet(design, p.x, p.y):
					return _no("channel:water")
				if by_road and RegionSites._road_at(design, p.x, p.y).x < 1.0:
					return _no("channel:road")
				var h := design.design_height(p.x, p.y)
				lo = minf(lo, h)
				hi = maxf(hi, h)
				sum += h
				n += 1
	if hi - lo > float(row["relief"]):
		return _no("channel:relief")
	var y := snappedf(sum / n, 0.25)
	var bed := y
	for k in 9:
		var q := c + Poi.turn_yaw(yaw, Vector2(lerpf(-span, span, k / 8.0), 0.0))
		bed = minf(bed, design.design_height(q.x, q.y))
	x["drop_m"] = y - bed
	var pads := PackedFloat64Array()
	for sd2: float in [-1.0, 1.0]:
		var bp := c + Poi.turn_yaw(yaw, Vector2(sd2 * (span + 5.0), 0.0))
		pads.append_array(PackedFloat64Array([bp.x, bp.y, 4.0, y, -1.0, 0.0, 0.0, 2.0]))
	for p2 in range(0, pads.size(), RegionPageField.PAD_N):
		if not RegionSites.pad_allowed(design, pads, p2):
			return _no("channel:pad")
	lh.x = maxf(lh.x, span + 9.0)
	return _record(kind, row, c, y, yaw, lh, pads, x)


## Is it the water its front looks to, and the land behind it from where one comes?
static func front_is_water(row: Dictionary) -> bool:
	return String(row["ground"]) in ["shore", "shallow", "mire"] and String(row.get("faces", "")) != "land"


func _record(kind: String, row: Dictionary, c: Vector2, y: float, yaw: float, lh: Vector2, pads: PackedFloat64Array, x: Dictionary) -> Dictionary:
	var ca := absf(cos(yaw))
	var sa := absf(sin(yaw))
	var half := Vector2(ca * lh.x + sa * lh.y, sa * lh.x + ca * lh.y)
	var out := {"kind": kind, "id": "place_%s_%d_%d" % [kind, int(c.x), int(c.y)], "ground": String(row["ground"]), "pos": c, "y": y, "yaw": yaw, "half": lh,
		"level": bool(row.get("level", false)), "biome": design.biome_at(c.x, c.y), "road": "", "way": PackedVector2Array(), "pads": pads,
		"keep_rects": [Rect2(c - half, half * 2.0).grow(KEEP_M)], "keep_clear": [], "parts": []}
	out.merge(x, true)
	# Where one who comes to it stands: before its front, or on the land behind it where its front is water.
	var fr := Poi.turn_yaw(yaw, Vector2(0.0, 1.0)) * (-1.0 if front_is_water(row) else 1.0)
	var at := (c + fr * (lh.y + 1.5)).snapped(SNAP)
	if String(row["ground"]) == "channel":
		at = (c + Poi.turn_yaw(yaw, Vector2(lh.x, 0.0))).snapped(SNAP)
	out["call"] = at
	# Nothing grows where one stands before it, nor in the way to it.
	var clear: Array[Vector3] = [Vector3(at.x, at.y, KEEP_M)]
	for m in range(0, 9, 3):
		var w0 := c + fr * (lh.y + float(m))
		clear.append(Vector3(w0.x, w0.y, WAY_HALF))
	var way: PackedVector2Array = out["way"]
	if way.size() == 2:
		for m2 in range(3, int(way[0].distance_to(way[1])) + 1, 3):
			var w1 := way[0].move_toward(way[1], float(m2))
			clear.append(Vector3(w1.x, w1.y, WAY_HALF))
	out["keep_clear"] = clear
	out["call_y"] = y if bool(out["level"]) or String(row["ground"]) == "bridge" else design.design_height(at.x, at.y)
	return out
