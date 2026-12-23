extends RefCounted
## The burial plain (biome necropolis_plain) as places: where its old processional way runs, the rows of graves along it, the
## barrows, the broken tombs, the great stela the way leads to and the stones on the skyline. Data only, from the design and
## the seed; the ground is drawn, the plants are set and the stones are cut from it (RegionDesign.necropolis).
##
## A field: {box: Rect2 (all of it, 12 m more),
##   way: {pts: PackedVector2Array (from the plain's edge to the stela, at most STEP_M apart), width: metres (CLEAR_M of it kept free)},
##   stela: {pos, yaw, height},
##   rows: [{pos: its middle, dir: unit vector along it, length, n: graves in it, face: unit vector the stones look to}],
##   barrows: [{pos, r, h}],  tombs: [{pos, yaw, broken: 0..1}],  stones: [{pos, yaw, height}]}

const BIOME := "necropolis_plain"
const CELL_M := 20.0                   # the plain is found on this grid
const MIN_CELLS := 90                  # a smaller patch is only grass (0.036 square kilometres)
const NODE_M := 10.0                   # the way is sought on this one
const STEP_M := 6.0
const WIDTH_M := 4.0
const MIN_GRAVES := 30                 # with less room than this for them a plain is left to the grass
const CLEAR_M := 3.0
const WAY_MIN_M := 110.0
const WAY_MAX_M := 420.0
const STEEP := 0.26                    # the way climbs no more than this, a little over one in four
const ROW_STEEP := 0.22
const ENT := 7600                      # RealmRng entity of its draws
const STREAM := 0x010B                 # RealmRng.STREAM_WG_POI
const Poi := preload("res://world/pois/setpieces/poi_setpiece_plan.gd")
const GraveProps := preload("res://world/structures/grave_props.gd")
const PLOT_M := 48.0                   # its stones are sites of this size, each built with the block that holds it


static func _d(s: int, key: int, n: int) -> float:
	return RealmRng.draw_f01(s, ENT, STREAM, key, n)


## Fills design.necropolis. After the sites and the places of interest, whose ground it keeps off.
static func plan_into(design: RegionDesign) -> void:
	var out: Array[Dictionary] = []
	var bi := design.biome_ids.find(BIOME)
	if bi >= 0:
		var segs := Poi._road_segments(design)
		for patch: Array in _patches(design, bi):
			var f := _field(design, patch, segs, out.size())
			if not f.is_empty():
				out.append(f)
	design.necropolis = out


## The stones of all fields as sites (RegionSites' format; pieces of GraveProps), a plot of ground each. They change no ground: no
## pads, and only what stands wide keeps the plants off, the grass comes up between the graves.
static func sites_of(design: RegionDesign) -> Array:
	var out: Array = []
	for no in design.necropolis.size():
		var f: Dictionary = design.necropolis[no]
		var plots := {}                        # plot -> [parts, circles]
		var put := func(kind: String, p: Vector2, yaw: float, y: float, wide: float) -> void:
			var k := Vector2i((p / PLOT_M).floor())
			if not plots.has(k):
				plots[k] = [[], []]
			var parts: Array = plots[k][0]
			parts.append({"id": "necropolis_%d_%d_%d_%d" % [no, k.x, k.y, parts.size()], "kind": "prop", "type": kind, "pos": p, "rot": 0, "yaw": yaw, "seed": 1, "y": y})
			if wide > 0.0:
				(plots[k][1] as Array).append(Vector3(p.x, p.y, wide))
		var st: Dictionary = f["stela"]
		put.call("stela_great", st["pos"], st["yaw"], _low(design, st["pos"], 1.6) + 0.1, 2.8)
		for t: Dictionary in f["tombs"]:
			put.call("tomb_%d" % int(float(t["broken"]) > 0.65), t["pos"], t["yaw"], design.sample_height(t["pos"].x, t["pos"].y), 3.8)
		for b: Dictionary in f["barrows"]:
			var way: PackedVector2Array = f["way"]["pts"]                     # its door looks to the way
			var near := way[0]
			for q in way:
				if q.distance_to(b["pos"]) < near.distance_to(b["pos"]):
					near = q
			var to: Vector2 = near - (b["pos"] as Vector2)
			put.call("barrow_%d" % GraveProps.BARROW_R.find(b["r"]), b["pos"], atan2(to.x, to.y), _low(design, b["pos"], float(b["r"])) + 0.35, float(b["r"]) + 0.2)
		for sn: Dictionary in f["stones"]:
			put.call("menhir_%d" % clampi(int((float(sn["height"]) - 4.0) / 0.7), 0, 2), sn["pos"], sn["yaw"], _low(design, sn["pos"], 0.8) + 0.1, 1.1)
		for ri in (f["rows"] as Array).size():
			var r: Dictionary = f["rows"][ri]
			for k2 in int(r["n"]):
				var draw := no * 65536 + ri * 64 + k2
				if _d(design.seed_val, 20, draw) < 0.13:
					continue                       # a gap: gone, or never filled
				var p2: Vector2 = (r["pos"] as Vector2) + (r["dir"] as Vector2) * float(r["length"]) * ((float(k2) + 0.5) / float(r["n"]) - 0.5)
				var face: Vector2 = r["face"]
				put.call("grave_%d" % mini(int(_d(design.seed_val, 21, draw) * 8.0), 7), p2, atan2(face.x, face.y) + 0.2 * (_d(design.seed_val, 22, draw) - 0.5), design.sample_height(p2.x, p2.y), 0.0)
		var keys: Array = plots.keys()
		keys.sort()
		for k3: Vector2i in keys:
			var c := (Vector2(k3) + Vector2(0.5, 0.5)) * PLOT_M
			var half := Vector2(PLOT_M, PLOT_M) * 0.5
			out.append({"id": "necropolis_%d_%d_%d" % [no, k3.x, k3.y], "kind": "necropolis", "pos": c, "rot": 0, "seed": design.seed_val, "y": design.sample_height(c.x, c.y), "half": half, "local_half": half,
				"parts": plots[k3][0], "hedge": PackedVector2Array(), "posts": PackedVector2Array(), "gate": c, "door": c, "track": PackedVector2Array(), "keep_rects": [], "keep_clear": plots[k3][1],
				"pads": PackedFloat64Array(), "road": "", "biome": BIOME, "extras": {}})
	return out


## The lowest ground within `r` of p.
static func _low(design: RegionDesign, p: Vector2, r: float) -> float:
	var y := design.sample_height(p.x, p.y)
	for k in 8:
		var q := p + Vector2.from_angle(TAU * float(k) / 8.0) * r
		y = minf(y, design.sample_height(q.x, q.y))
	return y


## Metres from the edge of a field's way, negative on it.
static func way_m(f: Dictionary, p: Vector2) -> float:
	var pts: PackedVector2Array = f["way"]["pts"]
	var best := INF
	for i in range(1, pts.size()):
		best = minf(best, SettlementPlanner.seg_dist(p, pts[i - 1], pts[i]))
	return best - float(f["way"]["width"]) * 0.5


## The plain's patches: [cells: {Vector2i: true}] of one piece each, the largest first.
static func _patches(design: RegionDesign, bi: int) -> Array:
	var n := int(floor((design.half - 40.0) / CELL_M))
	var on := {}
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			if maxi(absi(i), absi(j)) * CELL_M > RegionDesign.HALF_B + 40.0 and design.biome_weights(i * CELL_M, j * CELL_M)[bi] >= 0.55:
				on[Vector2i(i, j)] = true
	var out: Array = []
	for c: Vector2i in on.keys():
		if not on.has(c):
			continue
		var cells: Array[Vector2i] = [c]
		on.erase(c)
		var k := 0
		while k < cells.size():
			for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var e := cells[k] + dv
				if on.has(e):
					on.erase(e)
					cells.append(e)
			k += 1
		if cells.size() >= MIN_CELLS:
			out.append(cells)
	out.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size() or (a.size() == b.size() and (a[0] as Vector2i) < (b[0] as Vector2i)))
	return out


static func _slope(design: RegionDesign, p: Vector2, r: float) -> float:
	var gx := design.sample_height(p.x + r, p.y) - design.sample_height(p.x - r, p.y)
	var gz := design.sample_height(p.x, p.y + r) - design.sample_height(p.x, p.y - r)
	return Vector2(gx, gz).length() / (2.0 * r)


## Whether something of radius `r` may stand at p: dry, off the roads, off every site's ground, no steeper than `steep`.
static func _free(design: RegionDesign, segs: Dictionary, p: Vector2, r: float, steep: float) -> bool:
	if Poi._road_dist(segs, p) < r + 5.0:
		return false
	for st: Dictionary in design.sites:
		if String(st.get("kind", "")) == "necropolis":
			continue                           # its own stones
		var half: Vector2 = st.get("half", Vector2(8, 8))
		if p.distance_to(st["pos"]) < half.length() + r + 4.0:
			return false
	for dv: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if Poi.wet(design, p.x + dv.x, p.y + dv.y, 0.4):
			return false
	return _slope(design, p, maxf(r, 3.0)) <= steep


static func _field(design: RegionDesign, cells: Array, segs: Dictionary, no: int) -> Dictionary:
	var inside := {}
	for c: Vector2i in cells:
		inside[c] = true
	var deep: Array[Vector2i] = []             # cells with the plain all round them
	var rim: Array[Vector2i] = []
	for c2: Vector2i in cells:
		var all := true
		for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			all = all and inside.has(c2 + dv)
		if all:
			deep.append(c2)
		else:
			rim.append(c2)
	# ---- the stela: the highest ground of the plain that will bear it
	var tops: Array = []
	for c3 in deep:
		tops.append([design.sample_height(c3.x * CELL_M, c3.y * CELL_M), c3])
	tops.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and (a[1] as Vector2i) < (b[1] as Vector2i)))
	var best := {}                             # the seat from which most graves find room, of a few far apart
	var most := MIN_GRAVES - 1
	var tried: Array[Vector2] = []
	for t: Array in tops:
		var at := Vector2(t[1]) * CELL_M
		if tried.any(func(q: Vector2) -> bool: return q.distance_to(at) < 110.0) or not _free(design, segs, at, 5.0, ROW_STEEP):
			continue
		tried.append(at)
		var way := _way(design, inside, rim, segs, at)
		if way.size() > 3:
			var f := _layout(design, inside, tops, segs, no, way, at)
			var n := 0
			for rw: Dictionary in f["rows"]:
				n += int(rw["n"])
			if n > most and (f["barrows"] as Array).size() >= 3 and not (f["tombs"] as Array).is_empty():
				most = n
				best = f
		if tried.size() >= 5 or most >= 110:
			break
	return best


## What stands along one way: the field, whole.
static func _layout(design: RegionDesign, inside: Dictionary, tops: Array, segs: Dictionary, no: int, way: PackedVector2Array, stela: Vector2) -> Dictionary:
	var s := design.seed_val
	var f := {"way": {"pts": way, "width": WIDTH_M}}
	var last := way[way.size() - 1]
	var into := (last - way[way.size() - 3]).normalized()
	f["stela"] = {"pos": stela, "yaw": atan2(-into.x, -into.y), "height": 8.6}
	var taken: Array[Vector3] = [Vector3(stela.x, stela.y, 6.0)]          # circles: x, z, radius
	var clear := func(p: Vector2, r: float) -> bool:
		for q in taken:
			if p.distance_to(Vector2(q.x, q.y)) < q.z + r:
				return false
		return true
	var here := func(p: Vector2) -> bool: return inside.has(Vector2i((p / CELL_M).round()))
	# ---- broken tombs: few, by the way, their doors to it
	var tombs: Array[Dictionary] = []
	var len_all := float(way.size() - 1) * STEP_M
	var n_tombs := clampi(int(len_all / 130.0), 1, 3)
	for k in n_tombs:
		for t2 in 14:
			var i := clampi(int((float(k) + 0.25 + 0.5 * _d(s, 2, no * 64 + k * 16 + t2)) / float(n_tombs) * float(way.size())), 1, way.size() - 2)
			var tg := (way[i + 1] - way[i - 1]).normalized()
			var side := -1.0 if _d(s, 3, no * 64 + k * 16 + t2) < 0.5 else 1.0
			var nrm := Vector2(-tg.y, tg.x) * side
			var p := way[i] + nrm * (9.5 + 3.0 * _d(s, 4, no * 64 + k * 16 + t2))
			if here.call(p) and clear.call(p, 5.0) and way_m(f, p) > 5.5 and _free(design, segs, p, 4.5, 0.09):
				tombs.append({"pos": p, "yaw": atan2(-nrm.x, -nrm.y), "broken": 0.35 + 0.6 * _d(s, 5, no * 64 + k)})
				taken.append(Vector3(p.x, p.y, 6.0))
				break
	f["tombs"] = tombs
	# ---- barrows: low round mounds further off, thicker toward the stela
	var barrows: Array[Dictionary] = []
	var n_bar := clampi(int(len_all / 38.0), 4, 11)
	for k2 in n_bar * 9:
		if barrows.size() >= n_bar:
			break
		var i2 := clampi(int(pow(_d(s, 6, no * 256 + k2), 0.75) * float(way.size())), 1, way.size() - 2)
		var tg2 := (way[i2 + 1] - way[i2 - 1]).normalized()
		var side2 := -1.0 if _d(s, 7, no * 256 + k2) < 0.5 else 1.0
		var r2: float = GraveProps.BARROW_R[clampi(int(3.0 * pow(_d(s, 8, no * 256 + k2), 1.4)), 0, 2)]
		var p2 := way[i2] + Vector2(-tg2.y, tg2.x) * side2 * (r2 + 12.0 + 48.0 * _d(s, 9, no * 256 + k2)) + tg2 * 10.0 * (_d(s, 10, no * 256 + k2) - 0.5)
		if here.call(p2) and clear.call(p2, r2 + 2.5) and way_m(f, p2) > r2 + 3.0 and _free(design, segs, p2, r2, 0.11):
			barrows.append({"pos": p2, "r": r2, "h": r2 * 0.35})
			taken.append(Vector3(p2.x, p2.y, r2 + 1.0))
	f["barrows"] = barrows
	# ---- rows of graves beside the way, broken off where the ground or something else stops them
	var rows: Array[Dictionary] = []
	for side3: float in [-1.0, 1.0]:
		for lane in 4:
			var off := 6.0 + 4.4 * float(lane)
			var i3 := 1 + int(5.0 * _d(s, 12, no * 32 + lane * 2 + int(side3 > 0.0)))
			while i3 < way.size() - 4:
				var draw := no * 4096 + lane * 1024 + (512 if side3 > 0.0 else 0) + i3
				var n_seg := 2 + int(3.0 * _d(s, 13, draw))
				var a := way[i3]
				var b := way[mini(i3 + n_seg, way.size() - 1)]
				i3 += n_seg + 1 + int(2.0 * _d(s, 14, draw)) + (3 if _d(s, 15, draw) > 0.62 - 0.1 * lane else 0)
				var dir := (b - a).normalized()
				var out := Vector2(-dir.y, dir.x) * side3
				var mid := (a + b) * 0.5 + out * off
				var long := a.distance_to(b) - 1.0
				var ok := true
				for q2 in range(0, 5):
					var pq := mid + dir * long * (float(q2) / 4.0 - 0.5)
					ok = ok and bool(here.call(pq)) and bool(clear.call(pq, 1.4)) and way_m(f, pq) > 1.6 and _free(design, segs, pq, 1.2, ROW_STEEP)
				for other in rows:                                       # on the inner side of a bend two rows would cross
					ok = ok and not _cross(mid, dir, long, other)
				if ok:
					rows.append({"pos": mid, "dir": dir, "length": long, "n": maxi(int(long / 2.1), 2), "face": -out})
	f["rows"] = rows
	# ---- stones on the skyline: the plain's other tops, well apart
	var stones: Array[Dictionary] = []
	for t3: Array in tops:
		if stones.size() >= 4:
			break
		var p3 := Vector2(t3[1]) * CELL_M
		var far := p3.distance_to(stela) > 60.0 and way_m(f, p3) > 14.0
		for st: Dictionary in stones:
			far = far and p3.distance_to(st["pos"]) > 90.0
		if far and clear.call(p3, 3.0) and _free(design, segs, p3, 3.0, 0.3) and _is_top(design, p3):
			stones.append({"pos": p3, "yaw": TAU * _d(s, 16, no * 8 + stones.size()), "height": 4.0 + 2.1 * _d(s, 17, no * 8 + stones.size())})
			taken.append(Vector3(p3.x, p3.y, 3.0))
	f["stones"] = stones
	var box := Rect2(stela, Vector2.ZERO)
	for q3 in way:
		box = box.expand(q3)
	for q4 in taken:
		box = box.expand(Vector2(q4.x - q4.z, q4.y - q4.z)).expand(Vector2(q4.x + q4.z, q4.y + q4.z))
	for rw in rows:
		box = box.expand((rw["pos"] as Vector2) + (rw["dir"] as Vector2) * float(rw["length"]) * 0.5).expand((rw["pos"] as Vector2) - (rw["dir"] as Vector2) * float(rw["length"]) * 0.5)
	f["box"] = box.grow(12.0)
	return f


static func _is_top(design: RegionDesign, p: Vector2) -> bool:
	var h := design.sample_height(p.x, p.y)
	var lower := 0
	for k in 8:
		var a := TAU * float(k) / 8.0
		lower += 1 if design.sample_height(p.x + cos(a) * 45.0, p.y + sin(a) * 45.0) < h - 0.8 else 0
	return lower >= 5


static func _cross(mid: Vector2, dir: Vector2, long: float, other: Dictionary) -> bool:
	for k in 5:
		var p := mid + dir * long * (float(k) / 4.0 - 0.5)
		var d: Vector2 = (other["dir"] as Vector2) * float(other["length"]) * 0.5
		if SettlementPlanner.seg_dist(p, (other["pos"] as Vector2) - d, (other["pos"] as Vector2) + d) < 3.0:
			return true
	return false


## The course: the easiest line from the stela to the plain's edge, WAY_MIN_M long at least, a road near its outer end when one is.
## In points STEP_M apart, from the edge to the stela.
static func _way(design: RegionDesign, inside: Dictionary, rim: Array[Vector2i], segs: Dictionary, stela: Vector2) -> PackedVector2Array:
	var goal := {}                               # node -> how good an end it is
	for c in rim:
		var e := Vector2(c) * CELL_M
		var d := e.distance_to(stela)
		if d >= WAY_MIN_M and d <= WAY_MAX_M:
			goal[Vector2i((e / NODE_M).round())] = minf(Poi._road_dist(segs, e), 150.0) * 1.5 + maxf(240.0 - d, 0.0) * 1.8
	if goal.is_empty():
		return PackedVector2Array()
	var start := Vector2i((stela / NODE_M).round())
	var cost := {start: 0.0}
	var from := {}
	var shut := {}
	var bad := {}
	var hs := {}
	var height := func(v: Vector2i) -> float:
		if not hs.has(v):
			hs[v] = design.sample_height(v.x * NODE_M, v.y * NODE_M)
		return hs[v]
	var heap: Array = [[0.0, start]]
	var best := INF
	var end := start
	while not heap.is_empty():
		var top := _pop(heap)
		var c2: Vector2i = top[1]
		if shut.has(c2):
			continue
		if float(top[0]) > best:
			break
		shut[c2] = true
		if goal.has(c2) and float(top[0]) + float(goal[c2]) < best:
			best = float(top[0]) + float(goal[c2])
			end = c2
		for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(2, 1), Vector2i(2, -1), Vector2i(-2, 1), Vector2i(-2, -1), Vector2i(1, 2), Vector2i(1, -2), Vector2i(-1, 2), Vector2i(-1, -2)]:
			var e2 := c2 + dv
			if shut.has(e2) or not inside.has(Vector2i((Vector2(e2) * NODE_M / CELL_M).round())):
				continue
			var long := Vector2(dv).length() * NODE_M
			var up := absf(float(height.call(e2)) - float(height.call(c2))) / long
			if up > STEEP:
				continue
			if not bad.has(e2):
				bad[e2] = e2 != start and not _free(design, segs, Vector2(e2) * NODE_M, 3.0, 0.32)
			if bad[e2]:
				continue
			var turn := 0.0                          # it was laid out by people who liked it straight
			if from.has(c2):
				turn = 14.0 * (1.0 - Vector2(c2 - (from[c2] as Vector2i)).normalized().dot(Vector2(dv).normalized()))
			var to := float(cost[c2]) + long * (1.0 + 30.0 * up * up) + turn
			if to < float(cost.get(e2, INF)):
				cost[e2] = to
				from[e2] = c2
				_push(heap, [to, e2])
	if end == start:
		return PackedVector2Array()
	var raw := PackedVector2Array([Vector2(end) * NODE_M])
	while from.has(end):
		end = from[end]
		raw.append(Vector2(end) * NODE_M)
	raw[raw.size() - 1] = stela - (stela - raw[raw.size() - 2]).normalized() * 4.0      # it ends before the stela's foot
	for round_no in 3:                                                                  # corners cut, the ends kept
		var cut := PackedVector2Array([raw[0]])
		for i in range(0, raw.size() - 1):
			cut.append(raw[i].lerp(raw[i + 1], 0.25))
			cut.append(raw[i].lerp(raw[i + 1], 0.75))
		cut.append(raw[raw.size() - 1])
		raw = cut
	var total := 0.0
	for i2 in range(1, raw.size()):
		total += raw[i2].distance_to(raw[i2 - 1])
	var n := ceili(total / STEP_M)
	var out := PackedVector2Array([raw[0]])
	var k := 1
	var run := 0.0
	for m in range(1, n):
		var want := total * float(m) / float(n)
		while k < raw.size() - 1 and run + raw[k].distance_to(raw[k - 1]) < want:
			run += raw[k].distance_to(raw[k - 1])
			k += 1
		out.append(raw[k - 1].lerp(raw[k], clampf((want - run) / maxf(raw[k].distance_to(raw[k - 1]), 0.001), 0.0, 1.0)))
	out.append(raw[raw.size() - 1])
	return out


static func _before(a: Array, b: Array) -> bool:
	return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and (a[1] as Vector2i) < (b[1] as Vector2i))


static func _push(heap: Array, x: Array) -> void:
	heap.append(x)
	var i := heap.size() - 1
	while i > 0 and _before(heap[i], heap[(i - 1) / 2]):
		var t: Array = heap[i]
		heap[i] = heap[(i - 1) / 2]
		heap[(i - 1) / 2] = t
		i = (i - 1) / 2


static func _pop(heap: Array) -> Array:
	var out: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return out
	heap[0] = last
	var i := 0
	while true:
		var c := i * 2 + 1
		if c >= heap.size():
			break
		if c + 1 < heap.size() and _before(heap[c + 1], heap[c]):
			c += 1
		if not _before(heap[c], heap[i]):
			break
		var t: Array = heap[i]
		heap[i] = heap[c]
		heap[c] = t
		i = c
	return out
