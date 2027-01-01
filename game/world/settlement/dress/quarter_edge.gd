extends RefCounted
## The edge of a quarter (rec["quarters"], docs/cloud/TOWNS_PLAN.md): the line one sees round a close, a yard, a clan's court, and
## the way in on every street that leads there. Where a house stands on the line the house is the edge, and the line meets its walls.
## Which form a kind and a people take: data/world/quarter_edges.json; a kind it does not name has no line.
## Use: const QuarterEdge := preload("res://world/settlement/dress/quarter_edge.gd"). plan() is pure; build() puts it into a site's batch and collision, on any worker with a craft of its own.
## Proof: leaks(), a flood from the quarter's middle that may leave by the ways in and nowhere else.

const PostRail := preload("res://world/grammar/post_rail.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const DressProps := preload("res://world/settlement/dress/dress_props.gd")
const DATA_REL := "world/quarter_edges.json"
const STEP_M := 0.25
const WAY_CLEAR_M := 0.3               # a gate's post so far from the street's edge
const INTO_M := 0.45                   # a line runs so far into the wall of the house it meets
const VERGE_M := 0.8                   # and the line so far beside a road it goes along
const DOOR_M := 1.0                    # half a door's path
const SLIT_M := 0.4                    # between two houses so near nobody passes, and nothing is put
const ALONG := 2.5                     # a street on the line for longer than so many times its width runs along it: no way in
const DROP_M := 1.25                   # so much from one step to the next is a cliff: it closes the quarter itself
const FIELD_M := 0.3                   # a field's fence so far outside its strips
const BESIDE_M := 4.0                  # two fields nearer than that lie side by side: a track between them and no fence
const WET_WAY_M := 1.0                 # half the gap where the path to the water goes through
const HIGH := {"court": 2.1, "wall": 0.9, "hedge": 0.9, "wattle": 1.1, "fence": 0.9}

static var _doc := {}
static var _doc_key := ""
static var _mutex := Mutex.new()


static func data() -> Dictionary:
	_mutex.lock()
	var key := DataRoot.path(DATA_REL)
	if _doc_key != key:
		var v: Variant = DataRoot.load_json(DATA_REL)
		_doc = v if v is Dictionary else {}
		_doc_key = key
	var d := _doc
	_mutex.unlock()
	return d


## {line, gate, out_m} for a kind of quarter of this people, where it lies (q.lies): in a clearing the wood is at hand, and what stands is
## a loose hurdle.
static func form_of(kind: String, people: String, lies := "") -> Dictionary:
	var d := data()
	var own: Dictionary = (d["people"] as Dictionary).get(people, {})
	var form: Dictionary = own.get(kind, (d["kinds"] as Dictionary).get(kind, d["none"]))
	var there: Dictionary = (d["lies"] as Dictionary).get(lies, {})
	if (there.get("instead_of", []) as Array).has(form["line"]):
		form = form.duplicate()
		form["line"] = there["line"]
	return form


## The outline: round its houses and its common thing, `out_m` outside them.
static func outline(q: Dictionary, houses: Array, out_m: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for b: Dictionary in houses:
		var h := SettlementPlanner.own_half(b) + Vector2(out_m, out_m)
		for c: Vector2 in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)]:
			pts.append((b["pos"] as Vector2) + SettlementPlanner.in_world(b, c))
	var common: Dictionary = q.get("common", {})
	if common.has("pos"):
		for k in 8:
			pts.append((common["pos"] as Vector2) + Vector2.from_angle(TAU * k / 8.0) * (2.5 + out_m))
	if pts.size() < 3:
		return PackedVector2Array()
	var hull := Geometry2D.convex_hull(pts)
	hull.remove_at(hull.size() - 1)       # (its first point once more)
	return hull


static func _in_house(b: Dictionary, p: Vector2, grow: float) -> bool:
	var d := p - (b["pos"] as Vector2)
	var h := SettlementPlanner.own_half(b)
	return absf(d.dot(SettlementPlanner.in_world(b, Vector2(1, 0)))) < h.x + grow and absf(d.dot(SettlementPlanner.in_world(b, Vector2(0, 1)))) < h.y + grow


## Where the edge of quarter `q` runs. `all`: every building of the settlement; `streets`: rec["streets"]; `height`: Callable(x, z) -> m;
## `dry`: Callable(Vector2) -> bool.
## {form, ring, runs: [PackedVector2Array], gates: [{a, b, mid, dir, width, street}], open: [PackedVector2Array], faults: [String]}
## `doors`: [[from, to]] the paths from the houses' doors: one that leaves by the line gets a gap of its own between two posts.
## `space`: rec["space"] where this quarter's common ground is described there: its fields (acres), what stands at its rim (edge_at, with
## its half size in `edge_half`) and its path to the water (watering). The line goes round the one, over none of the others.
static func plan(q: Dictionary, all: Array, streets: Array, height: Callable, dry: Callable, doors: Array = [], space := {}) -> Dictionary:
	var out := _plan(q, all, streets, height, dry, doors, space)
	var was := leaks(q, out, all, height, dry).size()
	if was == 0:
		return out
	# A road that ends in its middle and that the record names no way in: the edge was drawn back along it, up to the very yard. It leads in.
	var hull := outline(q, all.filter(func(b: Dictionary) -> bool: return String(b.get("quarter", "")) == String(q["id"])), float((out["form"] as Dictionary)["out_m"]))
	var into := PackedInt32Array()
	for i in streets.size():
		var pts: PackedVector2Array = streets[i]["points"]
		if not (q.get("way_streets", []) as Array).has(i) and (Geometry2D.is_point_in_polygon(pts[0], hull) or Geometry2D.is_point_in_polygon(pts[pts.size() - 1], hull)):
			into.append(i)
	if into.is_empty():
		return out
	var q2 := q.duplicate()
	q2["way_streets"] = Array(q.get("way_streets", [])) + Array(into)
	var out2 := _plan(q2, all, streets, height, dry, doors, space)
	return out2 if leaks(q2, out2, all, height, dry).size() + (out2["faults"] as Array).size() < was + (out["faults"] as Array).size() else out


static func _plan(q: Dictionary, all: Array, streets: Array, height: Callable, dry: Callable, doors: Array, space: Dictionary) -> Dictionary:
	var form := form_of(String(q["kind"]), String(q.get("people", "")), String(q.get("lies", "")))
	if String(form["line"]) == "none" and String(form["gate"]) == "none":
		return {"form": form, "ring": PackedVector2Array(), "runs": [], "gates": [], "open": [], "through": [], "fields": [], "faults": []}
	var own := all.filter(func(b: Dictionary) -> bool: return String(b.get("quarter", "")) == String(q["id"]))
	var ring := outline(q, own, float(form["out_m"]))
	for i in streets.size():
		if not (q.get("way_streets", []) as Array).has(i):
			ring = _kept_off(ring, streets[i], q, own)
	ring = _round_thing(ring, space)
	var out := _trace(q, form, ring, all, own, streets, height, dry, doors, space)
	var known := q
	for _more in 3:
		if (out["along"] as Array).is_empty():
			break
		for i: int in out["along"]:
			ring = _taken_in(ring, streets[i])
		var new := _met(known, ring, streets)      # out round one road the edge comes upon the next (the same road's other arm): that leads in too
		if not new.is_empty():
			known = known.duplicate()
			known["way_streets"] = Array(known.get("way_streets", [])) + Array(new)
		out = _trace(known, form, ring, all, own, streets, height, dry, doors, space)
		if new.is_empty():
			break
	out.erase("along")
	out["fields"] = _field_runs(ring, all, streets, height, dry, space)
	return out


## The streets that go through the edge whatever way it is drawn, though the record names them no way in: a road of the country with houses of
## the quarter on both its sides leads into it (Quarter.record names them so).
static func led_through(q: Dictionary, all: Array, streets: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var known := q.duplicate()
	for _i in streets.size():            # one more way in draws the edge anew, and that may meet the next one
		known["way_streets"] = Array(q.get("way_streets", [])) + Array(out)
		var more := _led_through(known, all, streets)
		if more.is_empty():
			break
		out.append_array(more)
	return out


static func _led_through(q: Dictionary, all: Array, streets: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var form := form_of(String(q["kind"]), String(q.get("people", "")), String(q.get("lies", "")))
	if String(form["line"]) == "none" and String(form["gate"]) == "none":
		return out
	var own := all.filter(func(b: Dictionary) -> bool: return String(b.get("quarter", "")) == String(q["id"]))
	var ring := outline(q, own, float(form["out_m"]))
	for i in streets.size():
		if not (q.get("way_streets", []) as Array).has(i):
			ring = _kept_off(ring, streets[i], q, own)
	return _met(q, _round_thing(ring, q.get("space", {})), streets)


## The streets `outline` meets that the record names no way in.
static func _met(q: Dictionary, outline_: PackedVector2Array, streets: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var ring := outline_.duplicate()
	if ring.is_empty():
		return out
	ring.append(ring[0])
	for i in streets.size():
		if (q.get("way_streets", []) as Array).has(i):
			continue
		var near: Array = _by([streets[i]], ring)[0]
		var hit := false
		for k in range(1, ring.size()):
			var n := maxi(1, ceili(ring[k - 1].distance_to(ring[k]) / STEP_M))
			for s in n:
				hit = hit or not near.is_empty() and _on_way(near, ring[k - 1].lerp(ring[k], float(s) / n))
		if hit:
			out.append(i)
	return out


static func _box(at: Vector2, dir: Vector2, half: Vector2) -> PackedVector2Array:
	var x := Vector2(-dir.y, dir.x) * half.x
	var y := dir * half.y
	return PackedVector2Array([at - x - y, at + x - y, at + x + y, at - x + y])


static func _in_acre(ac: Dictionary, p: Vector2, grow: float) -> bool:
	var d := p - (ac["pos"] as Vector2)
	var dir: Vector2 = ac["dir"]
	var h: Vector2 = ac["half"]
	return absf(d.dot(Vector2(-dir.y, dir.x))) < h.x + grow and absf(d.dot(dir)) < h.y + grow


static func _by_path(way: PackedVector2Array, p: Vector2) -> bool:
	return way.size() > 1 and SettlementPlanner.poly_dist(p, way) < WET_WAY_M


## What stands at the rim is inside: the outline goes out round it. One that stands clear of it (over the road) is left alone.
static func _round_thing(ring: PackedVector2Array, space: Dictionary) -> PackedVector2Array:
	var rim: Array = space.get("edge_at", [])
	if rim.is_empty() or ring.is_empty() or not space.has("edge_half"):
		return ring
	var body := _box(rim[0], (rim[1] as Vector2).normalized(), (space["edge_half"] as Vector2) + Vector2(0.6, 0.6))
	if Geometry2D.intersect_polygons(ring, body).is_empty():
		return ring
	var big := ring
	for piece: PackedVector2Array in Geometry2D.merge_polygons(ring, body):
		if _area(piece) >= _area(big):
			big = piece
	return big


## The fence round the far ends of the fields: along the end of each and down the sides where no other field lies beside it. The side to
## the road is open, for the plough; so is what a house, a road, the water, a cliff, the path to the water or the quarter's own line takes.
static func _field_runs(ring: PackedVector2Array, all: Array, streets: Array, height: Callable, dry: Callable, space: Dictionary) -> Array:
	var out: Array = []
	var acres: Array = space.get("acres", [])
	var path: PackedVector2Array = space.get("watering", PackedVector2Array())
	for ac: Dictionary in acres:
		var dir: Vector2 = ac["dir"]
		var x := Vector2(-dir.y, dir.x)
		var h := (ac["half"] as Vector2) + Vector2(FIELD_M, FIELD_M)
		var mid: Vector2 = ac["pos"]
		var beside := func(side: float) -> bool:
			return acres.any(func(o: Dictionary) -> bool: return o != ac and _in_acre(o, mid + x * side * (h.x + BESIDE_M * 0.5), BESIDE_M * 0.5))
		var line := PackedVector2Array([mid - x * h.x + dir * h.y, mid + x * h.x + dir * h.y])
		if not beside.call(-1.0):
			line.insert(0, mid - x * h.x - dir * (h.y - FIELD_M))
		if not beside.call(1.0):
			line.append(mid + x * h.x - dir * (h.y - FIELD_M))
		var run := PackedVector2Array()
		var last := Vector2.INF
		var steps := PackedVector2Array()
		for j in line.size() - 1:
			var n := maxi(1, ceili(line[j].distance_to(line[j + 1]) / STEP_M))
			for i in n:
				steps.append(line[j].lerp(line[j + 1], float(i) / n))
		steps.append(line[line.size() - 1])
		var ways := _by(streets, steps)
		for p in steps:
			var free := bool(dry.call(p)) and not _by_path(path, p) \
				and not all.any(func(b: Dictionary) -> bool: return _in_house(b, p, 0.4)) \
				and not ways.any(func(runs: Array) -> bool: return _on_way(runs, p)) \
				and not acres.any(func(o: Dictionary) -> bool: return o != ac and _in_acre(o, p, 0.2)) \
				and (ring.is_empty() or not Geometry2D.is_point_in_polygon(p, ring) and at_least(ring, p) > 0.6) \
				and (last == Vector2.INF or absf(float(height.call(p.x, p.y)) - float(height.call(last.x, last.y))) <= DROP_M)
			last = p
			if free:
				run.append(p)
				continue
			if run.size() * STEP_M > 2.0:
				out.append(PostRail.line_of(run))
			run = PackedVector2Array()
		if run.size() * STEP_M > 2.0:
			out.append(PostRail.line_of(run))
	return out


## The fence round the fields as a plan of its own for build().
static func field_plan(planned: Dictionary, lies := "") -> Dictionary:
	var line := String((data().get("acres", {}) as Dictionary).get("line", "fence"))
	var there: Dictionary = (data()["lies"] as Dictionary).get(lies, {})
	if (there.get("instead_of", []) as Array).has(line):
		line = there["line"]
	return {"form": {"line": line, "gate": "none"}, "ring": planned["ring"], "runs": planned.get("fields", []), "gates": [], "open": [], "faults": []}


## Where a line stands in a field, in what is at the rim, or across the path to the water.
static func crossed(id: String, planned: Dictionary, space: Dictionary) -> Array:
	var out: Array = []
	var rim: Array = space.get("edge_at", [])
	var body := PackedVector2Array() if rim.is_empty() or not space.has("edge_half") else _box(rim[0], (rim[1] as Vector2).normalized(), space["edge_half"])
	var path: PackedVector2Array = space.get("watering", PackedVector2Array())
	for run: PackedVector2Array in (planned["runs"] as Array) + (planned.get("fields", []) as Array):
		for j in run.size() - 1:
			var n := maxi(1, ceili(run[j].distance_to(run[j + 1]) / STEP_M))
			for i in n + 1:
				var p := run[j].lerp(run[j + 1], float(i) / n)
				var why := ""
				if (space.get("acres", []) as Array).any(func(ac: Dictionary) -> bool: return _in_acre(ac, p, 0.0)):
					why = "in a field"
				elif not body.is_empty() and Geometry2D.is_point_in_polygon(p, body):
					why = "through what stands at the rim"
				elif path.size() > 1 and SettlementPlanner.poly_dist(p, path) < WET_WAY_M - STEP_M:
					why = "over the path to the water"
				if why != "":
					out.append("%s: its line goes %s at %s" % [id, why, p.snappedf(0.1)])
					break
	return out


## The outline on its own side of a road that does not lead in: what lies beyond the road is not the quarter's. A house of its own over
## there keeps the outline as it was, and the road is named (_trace).
static func _kept_off(ring: PackedVector2Array, st: Dictionary, q: Dictionary, own: Array) -> PackedVector2Array:
	if ring.is_empty():
		return ring
	var best := ring
	for band: PackedVector2Array in Geometry2D.offset_polyline(st["points"], float(st["half_width"]) + WAY_CLEAR_M + VERGE_M, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		var from := best
		var most := -1
		for piece: PackedVector2Array in Geometry2D.clip_polygons(from, band):
			if Geometry2D.is_polygon_clockwise(piece) != Geometry2D.is_polygon_clockwise(from):
				continue                     # a hole
			var n := own.filter(func(b: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(b["pos"], piece)).size()
			if (q.get("common", {}) as Dictionary).has("pos") and Geometry2D.is_point_in_polygon(q["common"]["pos"], piece):
				n += 1
			if n > most:
				most = n
				best = piece
	var kept := best
	if own.any(func(b: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(b["pos"], ring) and not Geometry2D.is_point_in_polygon(b["pos"], kept)):
		return ring
	return kept


## The outline out round a road that leads in but runs along it first: both its verges are inside, and it is crossed square, at its end.
static func _taken_in(ring: PackedVector2Array, st: Dictionary) -> PackedVector2Array:
	var out := ring
	for grown: PackedVector2Array in Geometry2D.offset_polygon(ring, float(st["half_width"]) + WAY_CLEAR_M, Geometry2D.JOIN_ROUND):
		for part: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(st["points"], grown):
			for band: PackedVector2Array in Geometry2D.offset_polyline(part, float(st["half_width"]) + WAY_CLEAR_M + VERGE_M, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
				var big := out
				for piece: PackedVector2Array in Geometry2D.merge_polygons(out, band):
					if _area(piece) > _area(big):
						big = piece
				out = big
	return out


static func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for k in poly.size():
		a += poly[k].cross(poly[(k + 1) % poly.size()]) * 0.5
	return absf(a)


static func _middle(q: Dictionary, ring: PackedVector2Array) -> Vector2:
	var mid := Vector2.ZERO
	for p in ring:
		mid += p / ring.size()
	var at: Vector2 = (q.get("common", {}) as Dictionary).get("pos", mid)
	return at if Geometry2D.is_point_in_polygon(at, ring) else mid       # (a common thing over the road is not its middle)


## The nearest of a house's four walls to `p`, from outside: a point on it.
static func _wall_near(b: Dictionary, p: Vector2) -> Vector2:
	var d := p - (b["pos"] as Vector2)
	var h := SettlementPlanner.own_half(b)
	var x := SettlementPlanner.in_world(b, Vector2(1, 0))
	var y := SettlementPlanner.in_world(b, Vector2(0, 1))
	return (b["pos"] as Vector2) + x * clampf(d.dot(x), -h.x, h.x) + y * clampf(d.dot(y), -h.y, h.y)


## A quarter that lies open on one side (q.open: to the water, the fields, the wood): from the middle of that side no line either way,
## until its last house on each hand. The steps of `at` from the first to the last without one, or [] .
static func _open_side(q: Dictionary, at: PackedVector2Array, own: Array, out_m: float) -> Array[int]:
	var way: Vector2 = q.get("open", Vector2.ZERO)
	if way == Vector2.ZERO or own.is_empty():
		return []
	var mid := _middle(q, at)
	var first := 0
	for k in at.size():
		if (at[k] - mid).normalized().dot(way.normalized()) > (at[first] - mid).normalized().dot(way.normalized()):
			first = k
	var by := func(k: int) -> bool:
		var p := at[posmod(k, at.size())]
		return own.any(func(b: Dictionary) -> bool: return _wall_near(b, p).distance_to(p) < out_m + 0.35)
	var lo := first
	var hi := first
	while hi - lo < at.size() and not by.call(lo):
		lo -= 1
	while hi - lo < at.size() and not by.call(hi):
		hi += 1
	return ([lo + 1, hi - 1] as Array[int]) if hi - lo > 1 else ([] as Array[int])


## The edge along `ring`; `along`: the ways that run beside it instead of crossing it.
## Of each street the stretches about these points: a road of the country is a street of the place too, and has hundreds of pieces.
static func _by(streets: Array, pts: PackedVector2Array) -> Array:
	var rc := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		rc = rc.expand(p)
	return streets.map(func(st: Dictionary) -> Array: return MarketPlace.Stand._near([[st["points"], st["half_width"]]], rc.grow(float(st["half_width"]) + WAY_CLEAR_M + 1.0)))


static func _on_way(runs: Array, p: Vector2) -> bool:
	for w: Array in runs:
		if SettlementPlanner.poly_dist(p, w[0]) < float(w[1]) + WAY_CLEAR_M:
			return true
	return false


## The height at a step of the ring, asked once.
static func _y(ys: Dictionary, height: Callable, at: PackedVector2Array, k: int) -> float:
	if not ys.has(k):
		ys[k] = float(height.call(at[k].x, at[k].y))
	return ys[k]


static func _trace(q: Dictionary, form: Dictionary, ring: PackedVector2Array, all: Array, own: Array, streets: Array, height: Callable, dry: Callable, doors: Array, space := {}) -> Dictionary:
	var out := {"form": form, "ring": ring, "runs": [], "gates": [], "open": [], "through": [], "faults": [], "along": []}
	var acres: Array = space.get("acres", [])
	var path: PackedVector2Array = space.get("watering", PackedVector2Array())
	var id := String(q["id"])
	if ring.is_empty():
		(out["faults"] as Array).append("%s: no house and no middle" % id)
		return out
	# The ring in steps, and what closes it at each: "" (the line itself), a house, a street, the water, a cliff.
	var at := PackedVector2Array()
	for k in ring.size():
		var a := ring[k]
		var b := ring[(k + 1) % ring.size()]
		var n := maxi(1, ceili(a.distance_to(b) / STEP_M))
		for i in n:
			at.append(a.lerp(b, float(i) / float(n)))
	var why: Array[String] = []
	var ways := _by(streets, at)
	var ys := {}
	var near := all.filter(func(b: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(b["pos"], ring) or at[_nearest(at, b["pos"])].distance_to(b["pos"]) < 30.0)
	for k in at.size():
		var p := at[k]
		var w := ""
		for i in streets.size():
			if _on_way(ways[i], p):
				w = "street %d" % i
				if (q.get("way_streets", []) as Array).has(i):      # where two meet, the one that leads in
					break
		if w == "" and near.any(func(b: Dictionary) -> bool: return _in_house(b, p, 0.02)):
			w = "house"
		if w == "" and not bool(dry.call(p)):
			w = "water"
		for i in doors.size():
			if w == "" and Geometry2D.get_closest_point_to_segment(p, doors[i][0], doors[i][1]).distance_to(p) < DOOR_M:
				w = "door %d" % i
		if w == "" and _by_path(path, p):
			w = "door %d" % doors.size()
		if w == "" and acres.any(func(ac: Dictionary) -> bool: return _in_acre(ac, p, 0.4)):
			w = "field"
		if w == "" and absf(_y(ys, height, at, k) - _y(ys, height, at, posmod(k - 1, at.size()))) > DROP_M:
			w = "cliff"
		why.append(w)
	var side := _open_side(q, at, own, float(form["out_m"]))
	if not side.is_empty():
		var gap := PackedVector2Array()
		for k in range(side[0], side[1] + 1):
			why[posmod(k, at.size())] = "open"
			gap.append(at[posmod(k, at.size())])
		(out["open"] as Array).append(gap)
	var from := 0
	while from < why.size() and why[from] == why[from - 1]:
		from += 1
	if from == why.size():
		if why[0] == "" and String(form["line"]) != "none":
			(out["runs"] as Array).append(ring + PackedVector2Array([ring[0]]))
		(out["faults"] as Array).append("%s: no way in" % id)
		return out
	var k := 0
	while k < why.size():
		var s := (from + k) % why.size()
		var n := 1
		while n < why.size() and k + n < why.size() and why[(s + n) % why.size()] == why[s]:
			n += 1
		var e := (s + n - 1) % why.size()
		if why[s] == "":
			if float(n) * STEP_M > SLIT_M and String(form["line"]) != "none":
				var run := PackedVector2Array()
				for i in n:
					run.append(at[(s + i) % at.size()])
				if why[s - 1] == "house":
					run.insert(0, run[0] + (at[s - 1] - run[0]).normalized() * INTO_M)
				if why[s - 1] == "open":              # the open side's line goes in to its last house, and ends at the wall
					run.insert(0, _to_wall(own, run[0]))
				if why[(e + 1) % why.size()] == "open":
					run.append(_to_wall(own, run[run.size() - 1]))
				if why[(e + 1) % why.size()] == "house":
					run.append(run[run.size() - 1] + (at[(e + 1) % at.size()] - run[run.size() - 1]).normalized() * INTO_M)
				(out["runs"] as Array).append(PostRail.line_of(run))
		elif why[s] == "field":                       # the strips begin here: open, and they have a fence of their own
			var gap := PackedVector2Array([at[posmod(s - 1, at.size())]])
			for i in n + 1:
				gap.append(at[(s + i) % at.size()])
			(out["through"] as Array).append(gap)
		elif why[s].begins_with("door"):
			if String(form["line"]) != "none":
				var gd := {"a": at[s], "b": at[e], "mid": at[s].lerp(at[e], 0.5), "dir": Vector2.ZERO, "width": at[s].distance_to(at[e]), "street": -1}
				if int(why[s].get_slice(" ", 1)) < doors.size():
					gd["door"] = doors[int(why[s].get_slice(" ", 1))][0]
				(out["gates"] as Array).append(gd)
		elif why[s].begins_with("street"):
			var i := int(why[s].get_slice(" ", 1))
			var st: Dictionary = streets[i]
			var a := at[s]
			var b := at[e]
			if not (q.get("way_streets", []) as Array).has(i):
				(out["faults"] as Array).append("%s: street %d crosses its edge at %s and is no way in" % [id, i, a.lerp(b, 0.5).snappedf(0.1)])
			elif a.distance_to(b) > 2.0 * (float(st["half_width"]) + WAY_CLEAR_M) * ALONG:
				(out["along"] as Array).append(i)
				(out["faults"] as Array).append("%s: street %d runs along its edge at %s for %.0f m" % [id, i, a.lerp(b, 0.5).snappedf(0.1), a.distance_to(b)])
			elif a.distance_to(b) < SLIT_M:           # a road's end that only touches the line: no way in, and no gate for nobody
				(out["through"] as Array).append(PackedVector2Array([at[posmod(s - 1, at.size())], a, at[(e + 1) % at.size()]]))
			else:
				var pts: PackedVector2Array = st["points"]
				var way := Vector2.ZERO
				var best := INF
				for j in range(1, pts.size()):
					var c := Geometry2D.get_closest_point_to_segment(a.lerp(b, 0.5), pts[j - 1], pts[j])
					if c.distance_to(a.lerp(b, 0.5)) < best:
						best = c.distance_to(a.lerp(b, 0.5))
						way = (pts[j] - pts[j - 1]).normalized()
				(out["gates"] as Array).append({"a": a, "b": b, "mid": a.lerp(b, 0.5), "dir": way, "width": a.distance_to(b), "street": i})
		k += n
	if (out["open"] as Array).is_empty() and not (out["gates"] as Array).any(func(g: Dictionary) -> bool: return int(g["street"]) >= 0):
		(out["faults"] as Array).append("%s: no way in" % id)
	return out


static func _to_wall(own: Array, p: Vector2) -> Vector2:
	var best := Vector2.INF
	for b: Dictionary in own:
		var w := _wall_near(b, p)
		if w.distance_to(p) < best.distance_to(p):
			best = w
	return best + (best - p).normalized() * INTO_M


static func _nearest(at: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	for k in at.size():
		if at[k].distance_squared_to(p) < at[best].distance_squared_to(p):
			best = k
	return best


## Where one gets out of the quarter other than by its ways in, and which way in leads nowhere: a flood in half metres from its middle.
static func leaks(q: Dictionary, planned: Dictionary, all: Array, height: Callable, dry: Callable) -> Array:
	var id := String(q["id"])
	var ring: PackedVector2Array = planned["ring"]
	if ring.is_empty() or String((planned["form"] as Dictionary)["line"]) == "none":
		return []
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	box = box.grow(5.0)
	var bars: Array = []                     # what one walks against, laid as it is built
	for run: PackedVector2Array in planned["runs"]:
		var laid := PostRail.lay(run, height)
		var posts: PackedVector3Array = laid["posts"]
		for bay: Vector2i in laid["bays"]:
			bars.append([Vector2(posts[bay.x].x, posts[bay.x].z), Vector2(posts[bay.y].x, posts[bay.y].z)])
	var gates: Array = planned["gates"]
	var shut: Array = gates.map(func(g: Dictionary) -> Array: return [g["a"], g["b"]])
	for gap: PackedVector2Array in planned.get("open", []):        # the open side is a way out, and nobody has to find it
		for j in range(1, gap.size()):
			shut.append([gap[j - 1], gap[j]])
		for e: Vector2 in [gap[0], gap[gap.size() - 1]]:
			var own := all.filter(func(b: Dictionary) -> bool: return String(b.get("quarter", "")) == id)
			shut.append([e, _to_wall(own, e)])
	for gap: PackedVector2Array in planned.get("through", []):
		for j in range(1, gap.size()):
			shut.append([gap[j - 1], gap[j]])
	var near := all.filter(func(b: Dictionary) -> bool: return box.grow(20.0).has_point(b["pos"]))
	var n := Vector2i(ceili(box.size.x * 2.0), ceili(box.size.y * 2.0))
	var seen := PackedByteArray()
	seen.resize(n.x * n.y)
	for r: Array in bars + shut:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var m := maxi(1, ceili(a.distance_to(b) * 8.0))
		for i in m + 1:
			var c := Vector2i(((a.lerp(b, float(i) / m) - box.position) * 2.0).floor())
			for w: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:      # two cells thick: a flood by sides does not slip through a slanting line
				if c.x + w.x < n.x and c.y + w.y < n.y:
					seen[(c.y + w.y) * n.x + c.x + w.x] = 1
	var mid := _middle(q, ring)
	# (the middle of a bent ring can lie outside it, or in a house: one starts from the nearest spot inside where a man can stand)
	var stands := func(c: Vector2i) -> bool:
		var p0 := box.position + (Vector2(c) + Vector2(0.5, 0.5)) * 0.5
		return seen[c.y * n.x + c.x] == 0 and Geometry2D.is_point_in_polygon(p0, ring) and bool(dry.call(p0)) and not near.any(func(b: Dictionary) -> bool: return _in_house(b, p0, 0.25))
	var start := Vector2i(((mid - box.position) * 2.0).floor())
	var least := 0.0 if stands.call(start) else INF
	for cy in (n.y if least > 0.0 else 0):
		for cx in n.x:
			var p0 := box.position + (Vector2(cx, cy) + Vector2(0.5, 0.5)) * 0.5
			var far := p0.distance_squared_to(mid)
			if far < least and stands.call(Vector2i(cx, cy)):
				least = far
				start = Vector2i(cx, cy)
	var open: Array[Vector2i] = [start]
	var out: Array = []
	var reached := {}
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		if c.x < 0 or c.y < 0 or c.x >= n.x or c.y >= n.y or seen[c.y * n.x + c.x] != 0:
			continue
		seen[c.y * n.x + c.x] = 2
		var p := box.position + (Vector2(c) + Vector2(0.5, 0.5)) * 0.5
		if near.any(func(b: Dictionary) -> bool: return _in_house(b, p, 0.25)) or not bool(dry.call(p)):
			continue
		for g in gates.size():
			if not reached.has(g) and Geometry2D.get_closest_point_to_segment(p, gates[g]["a"], gates[g]["b"]).distance_to(p) < 1.6:
				reached[g] = true
		if not Geometry2D.is_point_in_polygon(p, ring) and at_least(ring, p) > 1.5:
			out.append("%s: open at %s" % [id, p.snappedf(0.1)])
			return out
		for w: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			open.append(c + w)
	for g in gates.size():
		if gates[g].has("door") and not bars.any(func(r: Array) -> bool: return Geometry2D.segment_intersects_segment(r[0], r[1], gates[g]["door"], gates[g]["mid"]) != null):
			continue                                 # a front door on the line has its gate to itself: from the door to the gate is all the way there is
		if not reached.has(g):
			out.append("%s: nobody comes from its middle to the way in at %s" % [id, (gates[g]["mid"] as Vector2).snappedf(0.1)])
	return out


## How far `p` lies from the ring's line.
static func at_least(ring: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for k in ring.size():
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, ring[k], ring[(k + 1) % ring.size()]).distance_to(p))
	return best


# ------------------------------------------------------------------ what is built

## The edge into a site's batch (null: collision alone) and faces, less `origin`.
static func build(planned: Dictionary, height: Callable, craft: Craft, batch: Kit.Batch, faces: PackedVector3Array, origin := Vector3.ZERO, sd := 0) -> void:
	var line := String((planned["form"] as Dictionary)["line"])
	for run: PackedVector2Array in planned["runs"]:
		var laid := PostRail.lay(run, height)
		if line == "fence":
			PostRail.draw(laid, craft, batch, origin)
			PostRail.solid(laid, faces, origin)
			continue
		PostRail.solid(laid, faces, origin, float(HIGH[line]))
		if not is_instance_valid(batch):
			continue
		for pt: Transform3D in PostRail.panels(laid):
			var pick := int(VoxelOverworld._h2(int(floor(pt.origin.x * 2.0)), int(floor(pt.origin.z * 2.0)), sd + 77) * 1000.0)
			var xf := pt.translated(-origin)
			if line == "wattle":
				batch.add_arrays(DressProps.wattle(craft, pick % 3), xf)
				continue
			# Stone and leaf stand level, course by course down the slope; their foot is half a metre in the ground.
			xf = Transform3D(Basis(Vector3.UP, -atan2(pt.basis.x.z, pt.basis.x.x)).scaled_local(Vector3(Vector2(pt.basis.x.x, pt.basis.x.z).length() * 1.01, 1.0, 1.0)),
				Vector3(pt.origin.x, floorf(pt.origin.y * 4.0) * 0.25, pt.origin.z) - origin)
			batch.add_arrays(court(craft, pick % 6) if line == "court" else craft.boundary_piece(line + "_cap" if line == "wall" and pick % 5 == 0 else line, pick % (6 if line == "wall" else 4)), xf)
	for g: Dictionary in planned["gates"]:
		var gate := String((planned["form"] as Dictionary)["gate"]) if int(g["street"]) >= 0 else "posts"
		_gate("piers" if gate == "posts" and (line == "wall" or line == "court") else gate, g, height, craft, batch, faces, origin)


## A way in stands square to its line, on the higher of its two feet; the lower one's goes a metre and a half down.
static func _gate(form: String, g: Dictionary, height: Callable, craft: Craft, batch: Kit.Batch, faces: PackedVector3Array, origin: Vector3) -> void:
	if form == "none":
		return
	var a: Vector2 = g["a"]
	var b: Vector2 = g["b"]
	var y := maxf(float(height.call(a.x, a.y)), float(height.call(b.x, b.y)))
	var wide := roundi(a.distance_to(b) * 2.0) * 0.5
	var xf := Transform3D(Basis(Vector3.UP, -atan2(b.y - a.y, b.x - a.x)), Vector3((a.x + b.x) * 0.5, y, (a.y + b.y) * 0.5) - origin)
	if is_instance_valid(batch):
		batch.add_arrays(gate_piece(craft, form, wide), xf)
	for bx: AABB in gate_boxes(form, wide):
		var f := PackedVector3Array()
		VoxelOverworld._box_faces(f, bx.position, bx.end)
		faces.append_array(xf * f)


const V := 1.0 / 16.0
const DEEP := 24                       # voxels of foot under a gate and a court's wall
const ARCH_RISE := 1.1                 # an arch over a street: springs at ARCH_FOOT, so a rider goes under it anywhere but at its very foot
const ARCH_FOOT := 2.5
const PORTAL_H := 3.4
const POST_H := 1.6


## What of a gate one walks against, from its middle: x across the way.
static func gate_boxes(form: String, wide: float) -> Array[AABB]:
	var out: Array[AABB] = []
	var thick := {"arch": 0.75, "portal": 0.375, "posts": 0.5, "piers": 0.5}[form] as float
	var high := {"arch": ARCH_FOOT, "portal": PORTAL_H, "posts": POST_H + 0.6, "piers": POST_H}[form] as float
	for s: float in [-1.0, 1.0]:
		var x := s * (wide + thick) * 0.5
		out.append(AABB(Vector3(x - thick * 0.5, -1.5, -thick * 0.5), Vector3(thick, high + 1.5, thick)))
	if form == "arch":
		out.append(AABB(Vector3(-wide * 0.5 - thick, ARCH_FOOT + ARCH_RISE, -thick * 0.5), Vector3(wide + thick * 2.0, 0.6, thick)))
	elif form == "portal":
		out.append(AABB(Vector3(-wide * 0.5 - 0.8, PORTAL_H, -0.2), Vector3(wide + 1.6, 0.4, 0.4)))
	return out


static var _pieces := {}


static func _made(craft: Craft, key: String, size: Vector3i, draw: Callable) -> Array:
	_mutex.lock()
	var hit: Variant = _pieces.get(key)
	_mutex.unlock()
	if hit is Array:
		return hit
	var p := Craft.Pen.new(craft.pal, size.x, size.y, size.z, hash(key) & 0xffff)
	draw.call(p.vol, craft.pal.groups)
	var arr: Array = Kit.greedy(p.vol.get_data(), p.size, craft.pal._entries, 1, Vector3(size.x * 0.5, float(DEEP), size.z * 0.5), false)
	_mutex.lock()
	_pieces[key] = arr
	_mutex.unlock()
	return arr


## Half a metre of a court's wall: dressed stone in courses under a coping, two metres high.
static func court(craft: Craft, variant: int) -> Array:
	return _made(craft, "court%d" % variant, Vector3i(8, DEEP + 36, 8), func(vol: VoxelVolume, g: Dictionary) -> void:
		var ids: Array = g[&"ashlar"]
		vol.fill_box(Vector3i(0, 0, 1), Vector3i(7, DEEP - 1, 6), ids[0])
		for c in 8:
			var y := DEEP + c * 4
			var joint := 0 if c % 2 == 0 else 4
			for k in 2:                                      # stones of half the piece, each course set over the joint of the one below
				vol.fill_box(Vector3i(posmod(joint + k * 4, 8), y, 1), Vector3i(posmod(joint + k * 4, 8) + 3, y + 3, 6), ids[int(VoxelVolume.hash3(variant * 7 + k, c, 41) * 97.0) % ids.size()])
		var cope: Array = g[&"dstone"]
		vol.fill_box(Vector3i(0, DEEP + 32, 0), Vector3i(7, DEEP + 33, 7), cope[variant % cope.size()])
		vol.fill_box(Vector3i(0, DEEP + 34, 2), Vector3i(7, DEEP + 34, 5), cope[variant % cope.size()]))


static func gate_piece(craft: Craft, form: String, wide: float) -> Array:
	var w := roundi(wide * 16.0)
	match form:
		"arch":
			var top := DEEP + roundi((ARCH_FOOT + ARCH_RISE) * 16.0)
			return _made(craft, "arch%d" % w, Vector3i(w + 28, top + 14, 14), func(vol: VoxelVolume, g: Dictionary) -> void:
				var ids: Array = g[&"ashlar"]
				var cope: Array = g[&"dstone"]
				var spring := DEEP + roundi(ARCH_FOOT * 16.0)
				for s: int in [2, w + 14]:
					for c in range(0, spring, 5):
						vol.fill_box(Vector3i(s, c, 1), Vector3i(s + 11, mini(c + 4, spring - 1), 12), ids[int(VoxelVolume.hash3(s, c, 5) * 97.0) % ids.size()])
					vol.fill_box(Vector3i(s - 1, DEEP, 0), Vector3i(s + 12, DEEP + 3, 13), cope[0])
					vol.fill_box(Vector3i(s - 1, spring - 2, 0), Vector3i(s + 12, spring - 1, 13), cope[0])
				var half := w * 0.5
				for x in range(2, w + 26):
					var u := (float(x) + 0.5 - 14.0 - half) / half
					var under := spring if absf(u) >= 1.0 else spring + int(sqrt(1.0 - u * u) * ARCH_RISE * 16.0)
					for y in range(under, top + 8):
						var ring := absf(u) < 1.0 and y < under + 5
						var id: int = cope[int(absf(u) * half / 4.0) % cope.size()] if ring else ids[int(VoxelVolume.hash3(x / 9 + (y / 5) % 2, y / 5, 9) * 97.0) % ids.size()]
						vol.fill_box(Vector3i(x, y, 1 if ring else 2), Vector3i(x, y, 12 if ring else 11), id)
				vol.fill_box(Vector3i(0, top + 8, 0), Vector3i(w + 27, top + 9, 13), cope[0])
				vol.fill_box(Vector3i(3, top + 10, 3), Vector3i(w + 24, top + 11, 10), cope[1 % cope.size()]))
		"portal":
			var head := DEEP + roundi(PORTAL_H * 16.0)
			return _made(craft, "portal%d" % w, Vector3i(w + 26, head + 12, 8), func(vol: VoxelVolume, g: Dictionary) -> void:
				var oak: Array = g[&"plank"]
				for s: int in [7, w + 13]:
					vol.fill_box(Vector3i(s, 0, 1), Vector3i(s + 5, head - 1, 6), oak[1])
					vol.fill_box(Vector3i(s - 1, DEEP, 0), Vector3i(s + 6, DEEP + 5, 7), g[&"cobble"][0])
				vol.fill_box(Vector3i(0, head, 1), Vector3i(w + 25, head + 5, 6), oak[0])
				for e in 6:                                  # its ends rise: a carved horn on either side
					vol.fill_box(Vector3i(e, head + 6, 2), Vector3i(e, head + 11 - e, 5), oak[0])
					vol.fill_box(Vector3i(w + 25 - e, head + 6, 2), Vector3i(w + 25 - e, head + 11 - e, 5), oak[0])
				for k in 12:                                 # braces from post to beam
					vol.fill_box(Vector3i(13 + k, head - 12 + k, 3), Vector3i(14 + k, head - 11 + k, 4), oak[1])
					vol.fill_box(Vector3i(w + 11 - k, head - 12 + k, 3), Vector3i(w + 12 - k, head - 11 + k, 4), oak[1]))
	if form == "piers":                              # by a wall: two piers of its own stone, the joints broken course by course
		return _made(craft, "piers%d" % w, Vector3i(w + 20, DEEP + 30, 12), func(vol: VoxelVolume, g: Dictionary) -> void:
			var st: Array = g[&"cobble"]
			for s: int in [2, w + 10]:
				for c in range(0, DEEP + 24, 3):
					var cut := 2 + int(VoxelVolume.hash3(s, c, 4) * 4.0)
					for half: Array in [[0, cut], [cut + 1, 7]]:
						vol.fill_box(Vector3i(s + int(half[0]), c, 2), Vector3i(s + int(half[1]), c + 2, 9), st[int(VoxelVolume.hash3(s + int(half[0]), c, 3) * 97.0) % st.size()])
				vol.fill_box(Vector3i(s - 1, DEEP + 24, 1), Vector3i(s + 8, DEEP + 25, 10), g[&"dstone"][0])
				vol.fill_box(Vector3i(s + 1, DEEP + 26, 3), Vector3i(s + 6, DEEP + 28, 8), g[&"dstone"][0]))
	# By a fence, a hurdle or a hedge: two oaks set deep in the earth, their edges hewn off, a band of notches cut round the neck
	# and a beast's head looking down the way.
	return _made(craft, "posts%d" % w, Vector3i(w + 20, DEEP + 42, 16), func(vol: VoxelVolume, g: Dictionary) -> void:
		var oak: Array = g[&"plank"]
		var dark: int = g[&"dark"][0]
		for s: int in [2, w + 10]:
			vol.fill_box(Vector3i(s + 1, 0, 5), Vector3i(s + 6, DEEP + 27, 10), oak[0])
			vol.fill_box(Vector3i(s, 0, 6), Vector3i(s + 7, DEEP + 27, 9), oak[1 % oak.size()])
			vol.fill_box(Vector3i(s + 2, 0, 4), Vector3i(s + 5, DEEP + 27, 11), oak[1 % oak.size()])
			for k in 4:                                  # the notches
				vol.fill_box(Vector3i(s + 2 + (k & 1) * 2, DEEP + 18 + k * 2, 4), Vector3i(s + 3 + (k & 1) * 2, DEEP + 18 + k * 2, 4), dark)
				vol.fill_box(Vector3i(s + 2 + (k & 1) * 2, DEEP + 18 + k * 2, 11), Vector3i(s + 3 + (k & 1) * 2, DEEP + 18 + k * 2, 11), dark)
			vol.fill_box(Vector3i(s, DEEP + 28, 4), Vector3i(s + 7, DEEP + 29, 11), oak[0])
			vol.fill_box(Vector3i(s + 2, DEEP + 30, 5), Vector3i(s + 5, DEEP + 36, 10), oak[1 % oak.size()])      # neck and skull,
			vol.fill_box(Vector3i(s + 2, DEEP + 32, 1), Vector3i(s + 5, DEEP + 35, 5), oak[0])                        # the snout,
			vol.fill_box(Vector3i(s + 2, DEEP + 33, 1), Vector3i(s + 5, DEEP + 33, 3), dark)                          # its mouth,
			for x: int in [s + 1, s + 6]:
				vol.fill_box(Vector3i(x, DEEP + 36, 8), Vector3i(x, DEEP + 39, 10), oak[0])                        # the ears
				vol.fill_box(Vector3i(x, DEEP + 35, 6), Vector3i(x, DEEP + 35, 6), dark)                           # and an eye on either side
			for k2 in 3:                                 # a mane down the back
				vol.fill_box(Vector3i(s + 3, DEEP + 30 + k2 * 3, 11), Vector3i(s + 4, DEEP + 31 + k2 * 3, 12), oak[0]))
