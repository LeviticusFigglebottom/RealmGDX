class_name SettlementDress
extends RefCounted
## The dressing of an outlying settlement: what makes the planner's houses a village. Runs after SettlementPlanner
## (RegionSites.plan), region on only, pure in the design and the seed (every draw is RealmRng's, from the
## settlement's own entity). It adds, and never moves, what the planner laid:
##   - per home a fenced, hedged or walled yard (a closed ring but for the gate on the door path), with a garden bed,
##     a woodpile, a washing line and the trade's own things inside; open ground with the trade's stock round the
##     inn and the work buildings; a hitching rail and trough at the inn; a paddock round the animals' horse pens;
##   - the worn ground: irregular dirt round each building in place of the planner's yard rectangle, and a worn edge
##     where a lane meets the grass;
##   - trees and shrubs between the plots and on the green; the trade's outskirts (racks, nets and boats; strip
##     fields and stooks; stumps and log piles); the name board and its lantern at the road; chimney smoke;
##   - the materials: a trade builds in its own (data), the inn in its own, and no house model stands more than
##     twice in one settlement.
## Nothing of it stands on a street, a door path, a door cell or a centre piece (`audit` is the rule, and the test's).
## The plan is `st["dress"]` on the planner's sites and `rec["dress"]` on the record; `build` draws a site's share
## as ONE mesh (the site's own small props merged into it), one smoke set and its lights.

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const PostRail := preload("res://world/grammar/post_rail.gd")
const QuarterEdge := preload("res://world/settlement/dress/quarter_edge.gd")
const DressProps := preload("res://world/settlement/dress/dress_props.gd")
const DATA_REL := "world/settlement_dress.json"
const S_DRESS := RealmRng.STREAM_CRF_PROFILE
const BACK_LEAST_M := 3.0              # a yard behind a house is so deep at least
const BY_HOUSE_M := 2.2                # so near a house's wall a fence's end is at it, or its gate is
const GATE_MOST_M := 3.6               # between a fence's end and the next one's, or the house's wall: a gate, no more
const PATH_R := 1.6                    # a door path's keep-clear half width
const RANGE_M := 260.0
const _BOARD_FONT := preload("res://fonts/IMFellEnglishSC-Regular.ttf")

static var _doc := {}
static var _doc_key := ""
static var _mutex := Mutex.new()
static var _prefabs := {}                # "type|seed" -> its piece, the one used longest ago first
const KEEP_BYTES := 4 * 1048576          # more is let go: a piece is merged into its town, and made again on the worker if one more town asks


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


class _Cx:
	extends RefCounted
	var design: RegionDesign
	var rec: Dictionary
	var doc: Dictionary
	var tr: Dictionary
	var pcx: SettlementPlanner._Ctx
	var c := Vector2.ZERO
	var gy := 0.0
	var level_r := 0.0
	var s := 0
	var ent := 0
	var clutter := 1.0             # content.clutter: how much stands about
	var k := 0
	var sites: Array = []
	var solid: Array = []          # [Rect2, tag]
	var paths: Array = []          # [a, b, building id]
	var out := {}                  # site id -> dress dict
	var dug := {}                  # building id -> how far behind it its garden's tree stands, 0: none (TownQuarters.beds)
	var gardens := {}              # building id -> how deep its garden runs (rec.town_gardens)
	var lined := {}                # quarter id -> true: it has an edge of its own, its homes no yard rings
	var rings := {}                # home id -> its yard ring's Rect2 (the rings pass)
	var n_props := 0
	var laid := false              # what is set down asks the ground as it is laid (SettlementDress.on_laid)
	var street_bb: Array[Rect2] = []

	func f() -> float:
		k += 1
		return RealmRng.draw_f01(s, ent, S_DRESS, k)

	func rng(lo: float, hi: float) -> float:
		return lerpf(lo, hi, f())

	func span(a: Array) -> float:
		return rng(float(a[0]), float(a[1]))

	func site_at(p: Vector2) -> Dictionary:
		var best: Dictionary = sites[0]
		var bd := INF
		for st: Dictionary in sites:
			var d := (st["pos"] as Vector2).distance_squared_to(p)
			if d < bd:
				bd = d
				best = st
		return best

	func dress_of(p: Vector2) -> Dictionary:
		var st := site_at(p)
		var id := String(st["id"])
		if not out.has(id):
			out[id] = {"props": [], "chains": [], "trees": [], "pads": PackedFloat64Array(), "smoke_p": float(doc.get("smoke_p", 0.75))}
		return out[id]

	func in_disc(p: Vector2, m := 0.0) -> bool:
		return p.distance_to(c) <= level_r - m

	## What is solid and the door paths, by cells of 16 m: a city holds thousands, and a yard asks a hundred times.
	const CELL := 16.0
	var solid_cells := {}
	var path_cells := {}
	var paths_in := 0

	## `house`: the building this rectangle is a piece of, when it stands at an angle.
	func add_solid(rc: Rect2, tag: String, house := {}) -> void:
		var id := solid.size()
		solid.append([rc, tag, house])
		for i in range(int(floor(rc.position.x / CELL)), int(floor(rc.end.x / CELL)) + 1):
			for j in range(int(floor(rc.position.y / CELL)), int(floor(rc.end.y / CELL)) + 1):
				var k2 := Vector2i(i, j)
				if not solid_cells.has(k2):
					solid_cells[k2] = PackedInt32Array()
				var a: PackedInt32Array = solid_cells[k2]
				a.append(id)
				solid_cells[k2] = a

	## The solids whose cells `rc` touches, in the order they were added.
	func solids_near(rc: Rect2) -> Array:
		return _near(solid_cells, solid, rc)

	func _near(cells: Dictionary, rows: Array, rc: Rect2) -> Array:
		var ids := {}
		for i in range(int(floor(rc.position.x / CELL)), int(floor(rc.end.x / CELL)) + 1):
			for j in range(int(floor(rc.position.y / CELL)), int(floor(rc.end.y / CELL)) + 1):
				for id: int in cells.get(Vector2i(i, j), PackedInt32Array()):
					ids[id] = true
		var ks: Array = ids.keys()
		ks.sort()
		return ks.map(func(q: int) -> Array: return rows[q])

	func paths_near(rc: Rect2) -> Array:
		while paths_in < paths.size():
			var pr := Rect2(paths[paths_in][0], Vector2.ZERO).expand(paths[paths_in][1])
			for i in range(int(floor(pr.position.x / CELL)), int(floor(pr.end.x / CELL)) + 1):
				for j in range(int(floor(pr.position.y / CELL)), int(floor(pr.end.y / CELL)) + 1):
					var k2 := Vector2i(i, j)
					if not path_cells.has(k2):
						path_cells[k2] = PackedInt32Array()
					var a: PackedInt32Array = path_cells[k2]
					a.append(paths_in)
					path_cells[k2] = a
			paths_in += 1
		return _near(path_cells, paths, rc)

	func path_hit(rc: Rect2, r: float, skip := "") -> bool:
		for pa: Array in paths_near(rc.grow(r + 0.5)):
			if skip != "" and String(pa[2]) == skip:
				continue
			if SettlementDress.seg_hits(pa[0], pa[1], rc, r):
				return true
		return false

	## `dir` and `half`: the thing's own front and half sizes when it stands at an angle; `rc` is then the square round it.
	func solid_hit(rc: Rect2, skip := "", dir := Vector2.ZERO, half := Vector2.ZERO) -> bool:
		for so: Array in solids_near(rc):
			if skip != "" and (String(so[1]) == skip or String(so[1]).begins_with(skip + "_")):      # not house 12 for house 1
				continue
			if not (so[2] as Dictionary).is_empty():      # the house itself: its upright pieces reach past its walls
				if SettlementDress.in_house(so[2], rc, dir, half, 0.0):
					return true
			elif (so[0] as Rect2).intersects(rc):
				return true
		return false

	## A free spot for a thing of this footprint: no building, prop or pen under it, off the streets and door paths,
	## on dry and (outside the level disc) even ground.
	func clear(rc: Rect2, street_m: float, skip := "", dir := Vector2.ZERO, half := Vector2.ZERO) -> bool:
		if solid_hit(rc, skip, dir, half) or path_hit(rc, PATH_R) or not off_streets(rc, street_m):
			return false
		if laid and SettlementDress._rise(design, rc.get_center(), half if half != Vector2.ZERO else rc.size * 0.5, dir) > 0.5:
			return false                             # the ground as it is laid: a house's level foot, its bank; the middle is not level everywhere either
		if in_disc(rc.get_center(), rc.size.length() * 0.5):
			return true
		if not pcx.dry(rc):
			return false
		if laid:
			return true
		var lo := INF
		var hi := -INF
		for p: Vector2 in [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y), rc.get_center()]:
			var h := design.design_height(p.x, p.y)
			lo = minf(lo, h)
			hi = maxf(hi, h)
		return hi - lo <= 0.5

	## No street within `m` of the rectangle: exact on the streets' own lines (the planner's check samples every
	## 1.5 m and misses a rectangle's far edge), then the planner's for the plan's other roads.
	func off_streets(rc: Rect2, m: float) -> bool:
		if street_bb.is_empty():
			for st0: Dictionary in rec["streets"]:
				var pts0: PackedVector2Array = st0["points"]
				var bb := Rect2(pts0[0], Vector2.ZERO)
				for q0 in pts0:
					bb = bb.expand(q0)
				street_bb.append(bb.grow(float(st0["half_width"])))
		var i := -1
		for st: Dictionary in rec["streets"]:
			i += 1
			if not street_bb[i].intersects(rc.grow(m + 0.01)):
				continue
			if SettlementDress.rect_poly_dist(rc, st["points"]) < float(st["half_width"]) + m:
				return false
		return pcx.street_clear(rc, m)

	func half_of(type: String, rot: int) -> Vector2:
		var h := SettlementDress.prop_half(doc, type)
		return h if (rot & 1) == 0 else Vector2(h.y, h.x)

	func put(type: String, pos: Vector2, rot: int, of: String, tag := "", dir := Vector2.ZERO) -> void:
		var h := half_of(type, rot)
		if dir != Vector2.ZERO:
			var l := half_of(type, 0)                       # square to a house that stands at an angle: the square round it
			h = Vector2(absf(dir.y) * l.x + absf(dir.x) * l.y, absf(dir.x) * l.x + absf(dir.y) * l.y)
		var d := dress_of(pos)
		(d["props"] as Array).append({"type": type, "pos": pos, "rot": rot & 3, "seed": 1 + (k + n_props) % 4, "y": gy, "of": of, "half": h})
		if dir != Vector2.ZERO:
			((d["props"] as Array)[-1] as Dictionary)["dir"] = dir
		add_solid(Rect2(pos - h, h * 2.0).grow(0.3), tag if tag != "" else "dress")
		n_props += 1

	## Stands a prop against a wall of its building, its back to the wall and its front to whoever uses it (the owner,
	## 2026-12-21: "random stuff everywhere, not even oriented correctly"; it was a drawn spot and a drawn turn near the
	## house). `sides`: which walls, in the order tried, of "back", "left", "right", "front"; beside a door it keeps its
	## swing clear. `inside`: the yard it must stay in. True when it stands.
	func lean(type: String, b: Dictionary, sides: Array, street_m: float, inside: Rect2 = Rect2(), more := 0.0, past := 0.0) -> bool:
		var bp: Vector2 = b["pos"]
		var hl := SettlementPlanner.own_half(b)
		var fd := SettlementDress._facing(b)
		var gap := float((doc.get("lean_gap_m", {}) as Dictionary).get(type, 0.1))
		for side: String in sides:
			var n := fd
			match side:
				"back": n = -fd
				"left": n = Vector2(-fd.y, fd.x)
				"right": n = Vector2(fd.y, -fd.x)
			var rot := SitePlan.quarter(n)
			var pl := half_of(type, 0)                       # across, deep
			var h := Vector2(absf(n.y) * pl.x + absf(n.x) * pl.y, absf(n.x) * pl.x + absf(n.y) * pl.y)      # as `put` keeps it
			var a := Vector2(-n.y, n.x)
			var gable := side == "left" or side == "right"
			var room := (hl.y if gable else hl.x) - pl.x + past      # past: round the corner of the wall
			if room < 0.0:
				continue
			var off := (hl.x if gable else hl.y) + pl.y + gap + more
			var every := 0.75 if past <= 0.0 else 0.375
			var steps := int(floor(room * 2.0 / every)) + 1
			var from := int(f() * float(steps))
			for q in steps:
				var t := -room + float((from + q) % steps) * every
				var pos := bp + n * off + a * t
				pos = Vector2(snappedf(pos.x, 0.125), snappedf(pos.y, 0.125))
				if side == "front" and absf((pos - (b["door"] as Vector2)).dot(a)) < pl.x + 1.3:
					continue
				var rc := Rect2(pos - h, h * 2.0)
				if inside.size != Vector2.ZERO and not inside.encloses(rc):
					continue
				if not clear(rc, street_m, "", n if b.has("dir") else Vector2.ZERO, pl):
					continue
				put(type, pos, rot, String(b["id"]), "", n if b.has("dir") else Vector2.ZERO)
				return true
		return false

	## Does a circle touch the place's own open ground (rec.space)? Its paving and its green take no worn spots.
	func on_space(p: Vector2, r: float) -> bool:
		for q0: Dictionary in rec.get(TownQuarters.KEY, []):      # a town's quarters have their yards beside its square
			for yard: Dictionary in [q0] + (q0.get("yards", []) as Array):
				if _on(p, r, yard["poly"]):
					return true
		return _on(p, r, (rec.get("space", {}) as Dictionary).get("poly", PackedVector2Array()))

	static func _on(p: Vector2, r: float, poly: PackedVector2Array) -> bool:
		if poly.size() < 3:
			return false
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
		for q in poly.size():
			if Geometry2D.get_closest_point_to_segment(p, poly[q], poly[(q + 1) % poly.size()]).distance_to(p) < r:
				return true
		return false

	func pad(p: Vector2, r: float, y: float, mat: int, apron: float) -> bool:
		var pd := PackedFloat64Array([snappedf(p.x, 0.25), snappedf(p.y, 0.25), r, y, float(mat), 0.0, 0.0, apron])
		if not pcx.pads_ok(pd):
			return false
		var d := dress_of(p)
		var pads: PackedFloat64Array = d["pads"]
		pads.append_array(pd)
		d["pads"] = pads
		return true


## Half sizes (across, deep) of a prop with its front to +Z.
static func prop_half(doc: Dictionary, type: String) -> Vector2:
	if DressProps.HALF.has(type):
		return DressProps.HALF[type]
	var a: Array = (doc.get("sizes", {}) as Dictionary).get(type, [1.5, 1.5])
	return Vector2(float(a[0]), float(a[1]))


## Does a thing stand in house `b`, by their true turned outlines? The house grown by `grow`; the thing is `rc`, or, with a
## front `dir` of its own, its half sizes `half` turned to it about the middle of `rc`.
static func in_house(b: Dictionary, rc: Rect2, dir: Vector2, half: Vector2, grow: float) -> bool:
	return SettlementCity.crosses(b["pos"], _facing(b), SettlementPlanner.own_half(b), rc.get_center(),
			dir if dir != Vector2.ZERO else Vector2(0, 1), half if dir != Vector2.ZERO else rc.size * 0.5, grow)


static func seg_hits(a: Vector2, b: Vector2, rc: Rect2, r: float) -> bool:
	var g := rc.grow(r)
	var n := maxi(1, int(ceil(a.distance_to(b) / 0.5)))
	for i in n + 1:
		if g.has_point(a.lerp(b, float(i) / float(n))):
			return true
	return false


## The least distance from a rectangle to a polyline (0 where they touch).
static func rect_poly_dist(rc: Rect2, pts: PackedVector2Array) -> float:
	var best := INF
	var cs := [rc.position, Vector2(rc.end.x, rc.position.y), rc.end, Vector2(rc.position.x, rc.end.y)]
	for i in pts.size():
		var a := pts[i]
		if rc.has_point(a):
			return 0.0
		best = minf(best, Vector2(maxf(maxf(rc.position.x - a.x, a.x - rc.end.x), 0.0), maxf(maxf(rc.position.y - a.y, a.y - rc.end.y), 0.0)).length())
		if i + 1 >= pts.size():
			break
		var b := pts[i + 1]
		for q in 4:
			var c0: Vector2 = cs[q]
			var c1: Vector2 = cs[(q + 1) % 4]
			if Geometry2D.segment_intersects_segment(a, b, c0, c1) != null:
				return 0.0
			best = minf(best, Geometry2D.get_closest_point_to_segment(c0, a, b).distance_to(c0))
	return best


static func _facing(b: Dictionary) -> Vector2:
	return SettlementPlanner.in_world(b, Vector2(0, 1))


static func _yard_rect(b: Dictionary, e: Array) -> Rect2:
	var rot := int(b["rot"])
	var wh: Vector2 = b["half"]
	var hl := wh if (rot & 1) == 0 else Vector2(wh.y, wh.x)
	var bp: Vector2 = b["pos"]
	var p0 := bp + SitePlan.turn(rot, Vector2(-hl.x - float(e[2]), -hl.y - float(e[1])))
	var p1 := bp + SitePlan.turn(rot, Vector2(hl.x + float(e[3]), hl.y + float(e[0])))
	var lo := Vector2(snappedf(minf(p0.x, p1.x), 0.5), snappedf(minf(p0.y, p1.y), 0.5))
	var hi := Vector2(snappedf(maxf(p0.x, p1.x), 0.5), snappedf(maxf(p0.y, p1.y), 0.5))
	return Rect2(lo, hi - lo)


## The yard's extents (front, back, left, right beyond the footprint) grown to enclose the planner's own yard pieces
## of this building (tag `<id>_own`) with 0.85 m to spare.
static func _own_e(cx: _Cx, b: Dictionary, e: Array) -> Array:
	var id := String(b["id"])
	var rot := int(b["rot"])
	var wh: Vector2 = b["half"]
	var hl := wh if (rot & 1) == 0 else Vector2(wh.y, wh.x)
	var bp: Vector2 = b["pos"]
	var out := e.duplicate()
	for so: Array in cx.solids_near(Rect2(bp - wh, wh * 2.0).grow(16.0)):
		if String(so[1]) != id + "_own":
			continue
		var r: Rect2 = so[0]
		for c: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
			var l := SitePlan.turn((4 - rot) & 3, c - bp)
			out[3] = maxf(float(out[3]), l.x - hl.x + 0.85)
			out[2] = maxf(float(out[2]), -l.x - hl.x + 0.85)
			out[0] = maxf(float(out[0]), l.y - hl.y + 0.85)
			out[1] = maxf(float(out[1]), -l.y - hl.y + 0.85)
	return out


## The cells (0.5 m lattice, world centres) of a rectangle's rim, in order round it.
static func ring_cells(rc: Rect2) -> PackedVector2Array:
	var i0 := int(round(rc.position.x * 2.0))
	var i1 := int(round(rc.end.x * 2.0)) - 1
	var j0 := int(round(rc.position.y * 2.0))
	var j1 := int(round(rc.end.y * 2.0)) - 1
	var out := PackedVector2Array()
	for i in range(i0, i1 + 1):
		out.append(Vector2(i, j0))
	for j in range(j0 + 1, j1 + 1):
		out.append(Vector2(i1, j))
	for i in range(i1 - 1, i0 - 1, -1):
		out.append(Vector2(i, j1))
	for j in range(j1 - 1, j0, -1):
		out.append(Vector2(i0, j))
	for q in out.size():
		out[q] = (out[q] + Vector2(0.5, 0.5)) * 0.5
	return out


## The ring opened at its gate: the cells within `gate_half` of `gate` leave, the rest run from one gate post round
## to the other. Empty when the gate is not on the ring.
static func open_ring(cells: PackedVector2Array, gate: Vector2, gate_half: float) -> PackedVector2Array:
	var first := -1
	for q in cells.size():
		if cells[q].distance_to(gate) <= gate_half and cells[(q + 1) % cells.size()].distance_to(gate) > gate_half:
			first = (q + 1) % cells.size()
			break
	var out := PackedVector2Array()
	if first < 0:
		return out
	for q in cells.size():
		var p := cells[(first + q) % cells.size()]
		if p.distance_to(gate) <= gate_half:
			break
		out.append(p)
	return out


static func _pick_weighted(cx: _Cx, w: Dictionary) -> String:
	var keys: Array = w.keys()
	keys.sort()
	var sum := 0.0
	for kk: String in keys:
		sum += float(w[kk])
	var x := cx.f() * sum
	for kk: String in keys:
		x -= float(w[kk])
		if x <= 0.0:
			return kk
	return String(keys[keys.size() - 1])


# ------------------------------------------------------------------ the plan

## Tests only: places as the planner leaves them, by the same sizes of things (they are in this file's data).
static var tool_bare := false


static func plan_all(design: RegionDesign) -> void:
	var doc := data()
	if doc.is_empty() or tool_bare:
		return
	if on_laid(design):
		design.index_site_pads()                 # (what is set down there stands on the ground as laid: `clear`)
	for rec: Dictionary in design.settlement_recs:
		LoadTrace.tick()
		plan_one(design, rec, doc)
	design.index_site_pads()
	for st: Dictionary in design.sites:
		if st.has("dress"):
			_settle(design, st)


static func plan_one(design: RegionDesign, rec: Dictionary, doc: Dictionary) -> void:
	var cx := _Cx.new()
	cx.design = design
	cx.rec = rec
	cx.laid = on_laid(design)
	cx.doc = doc
	var trade := String(rec.get("trade", ""))
	cx.tr = (doc.get("default", {}) as Dictionary).duplicate()
	var tro: Dictionary = (doc.get("trades", {}) as Dictionary).get(trade, {})
	for tk: String in tro:
		cx.tr[tk] = tro[tk]
	if rec.has("tier") or rec.has("plan"):
		# A people's own fences, gardens and yard things (data "cultures") over its trade's.
		var cul: Dictionary = (doc.get("cultures", {}) as Dictionary).get(String(rec.get("culture", "")), {})
		for ck: String in cul:
			cx.tr[ck] = cul[ck]
	for gd: Dictionary in rec.get("town_gardens", []):
		if gd.has("beds"):                       # dug already, in rows (TownQuarters.beds)
			cx.dug[String(gd["of"])] = float(gd.get("tree", 0.0))
		cx.gardens[String(gd["of"])] = (gd["poly"] as PackedVector2Array)[1].distance_to((gd["poly"] as PackedVector2Array)[2])
	cx.c = rec["pos"]
	cx.gy = float(rec["ground_y"])
	cx.level_r = float(rec["radius"]) - 2.0
	cx.s = design.seed_val
	cx.ent = int(doc.get("entity_base", 5100)) * 100000 + RealmRng.hash_string(String(rec["id"])) % 100000
	for st: Dictionary in design.sites:
		if String(st.get("settlement", "")) == String(rec["id"]):
			cx.sites.append(st)
	if cx.sites.is_empty():
		return
	var pcx := SettlementPlanner._Ctx.new()
	pcx.design = design
	pcx.hm = {"pos": cx.c, "ground_y": cx.gy, "radius_m": float(rec["radius"])}
	pcx.r = SettlementPlanner.rules_of(design)
	pcx.s = cx.s
	pcx.ent = cx.ent
	pcx.level_r = cx.level_r
	pcx.streets = rec["streets"]
	cx.pcx = pcx
	cx.clutter = LookKnobs.num(LookKnobs.of_design(design), "clutter")
	var buildings: Array = rec["buildings"]
	# ---- what already stands: footprints, the planner's props, the centre's pieces, the fields, the animals' pens.
	for b: Dictionary in buildings:
		for fr0: Rect2 in SettlementCity.foot_of(b):
			cx.add_solid(fr0, String(b["id"]), b if b.has("dir") else {})
		var fdir := _facing(b)
		var door: Vector2 = b["door"]
		var stq: Dictionary = rec["streets"][int(b["street"])]
		var reach := maxf(SettlementPlanner.poly_dist(door, stq["points"]) - float(stq["half_width"]), 0.0) + 0.5
		var walk: PackedVector2Array = b.get("path", PackedVector2Array())
		if cx.laid and walk.size() > 1:
			# The path as it is walked. Drawn straight ahead as far as the street is off, it ran through the houses across the way, and an
			# inn four doors along had no wall free of it.
			cx.paths.append([b["pos"], door + fdir * minf(reach, 1.5), String(b["id"])])
			for q0 in range(1, walk.size()):
				cx.paths.append([walk[q0 - 1], walk[q0], String(b["id"])])
		else:
			cx.paths.append([b["pos"], door + fdir * reach, String(b["id"])])
	# The planner's plot hook: what each plot keeps free (the apron before the door, every step of the real door path,
	# the strip along the street). Solid to all the dressing; the plot's own yard ring may close round its own.
	for pl: Dictionary in SettlementPlanner.plots_of(rec):
		var kf: Array = pl["keep_free"]
		for q in range(1, kf.size()):            # [0] is the house grown 0.5 m: the footprint above already holds it
			cx.add_solid(kf[q], String(pl["id"]) + "_keep")
	for st2: Dictionary in cx.sites:
		for p: Dictionary in st2["parts"]:
			if String(p["kind"]) == "prop":
				var ph := cx.half_of(String(p["type"]), int(p["rot"]))
				var pid := String(p["id"])
				cx.add_solid(Rect2((p["pos"] as Vector2) - ph, ph * 2.0).grow(0.25), pid.get_slice("_yard", 0).get_slice("_field", 0) + "_own" if (pid.ends_with("_yard") or pid.ends_with("_field")) else "piece")
	if not (rec.get("quarters", []) as Array).is_empty():      # a quarter's own things (a spoil heap, hide frames) are no props of the planner's: ground taken all the same
		for pc: Dictionary in rec["centre_pieces"]:
			var ch := SettlementCity._square_half(String(pc["type"]), 0)
			var cf := SettlementPlanner.in_world(pc, Vector2(0, 1))
			ch = Vector2(absf(cf.y) * ch.x + absf(cf.x) * ch.y, absf(cf.x) * ch.x + absf(cf.y) * ch.y)
			cx.add_solid(Rect2((pc["pos"] as Vector2) - ch, ch * 2.0).grow(0.25), "piece")
	for fr: Rect2 in rec.get("fields", []):
		cx.add_solid(fr, "field")
	for ac: Dictionary in (rec.get("space", {}) as Dictionary).get("acres", []):      # a farm quarter's own strips, laid already (Quarter.acres)
		for fr9: Rect2 in SettlementCity.foot_rects(ac["pos"], ac["half"], ac["dir"]):
			cx.add_solid(fr9, "field")
	for w: Dictionary in rec.get("walls", []):     # a town's wall runs, towers and gates (cloud F, SettlementTown)
		cx.add_solid(Rect2((w["pos"] as Vector2) - (w["half"] as Vector2), (w["half"] as Vector2) * 2.0).grow(0.5), "wall")
	var pens: Array = []
	for row: Dictionary in SettlementAnimals.plan(rec, design.seed_val):
		if bool(row.get("ring", row.get("pen", false))) and row.get("at") is Vector2:
			pens.append(row)
	var summary := {"yards": [], "paddocks": [], "styles": {}, "repeats": 0, "entrance": Vector2.INF, "rails": 0, "ring_why": {}}
	if fences_before(design):
		summary["fronts"] = []
	_styles(cx, summary)
	_entrance(cx, summary)
	_quarters(cx)
	_paddocks(cx, pens, summary)
	for row3: Dictionary in pens:                 # the animals' plan keeps the inn's horses in a ring of their own
		if String(row3.get("rule", "")) == "inn_horses":
			summary["inn_pen"] = true
	for row2: Dictionary in pens:
		var pr := float(row2.get("radius_m", 3.0)) * 0.6
		cx.add_solid(Rect2((row2["at"] as Vector2) - Vector2(pr, pr), Vector2(pr, pr) * 2.0), "pen")
	for b1: Dictionary in buildings:                # every home's ring first, then what stands in and round them
		_ring(cx, b1, summary)
	for b2: Dictionary in buildings:
		_plot(cx, b2, summary)
	_square(cx, summary)
	_worn(cx)
	_outskirts(cx)
	_trees(cx)
	if cx.design.country_rev >= RegionSwitch.QUARTERED and not (rec.get("quarters", []) as Array).is_empty():
		rec["drifts"] = LeafDrifts.of(rec, cx.design.seed_val, cx.solids_near, _dry.bind(cx.design))
	summary["props"] = cx.n_props
	rec["dress"] = summary
	# ---- hand each site its share: the dress, its keep-outs (no wild tree through a woodpile) and its pads.
	for st3: Dictionary in cx.sites:
		var id := String(st3["id"])
		if not cx.out.has(id):
			continue
		var d: Dictionary = cx.out[id]
		st3["dress"] = d
		var kc: Array = st3["keep_clear"]
		for p2: Dictionary in d["props"]:
			var h2: Vector2 = p2["half"]
			kc.append(Vector3((p2["pos"] as Vector2).x, (p2["pos"] as Vector2).y, maxf(h2.x, h2.y) + 0.5))
		var dp: PackedFloat64Array = d["pads"]
		if not dp.is_empty():
			var sp: PackedFloat64Array = st3["pads"]
			sp.append_array(dp)
			st3["pads"] = sp
			design.site_pads.append_array(dp)


## The edges of the quarters (rec.quarters, journeys whose places are made of them): each planned once, kept with its quarter as `line`,
## given to the site nearest its middle, and solid to what is put after it.
static func _quarters(cx: _Cx) -> void:
	for q: Dictionary in cx.rec.get("quarters", []):
		var pl := _edge_of(cx.design, cx.rec, q)
		q["line"] = pl
		if String((pl["form"] as Dictionary)["line"]) != "none":
			cx.lined[String(q["id"])] = true
		var sets: Array = [pl]
		if not (pl["fields"] as Array).is_empty():
			sets.append(QuarterEdge.field_plan(pl, String(q.get("lies", ""))))
		if (pl["runs"] as Array).is_empty() and (pl["gates"] as Array).is_empty() and sets.size() < 2:
			continue
		var mid := Vector2.ZERO
		for p: Vector2 in pl["ring"]:
			mid += p / (pl["ring"] as PackedVector2Array).size()
		var d := cx.dress_of(mid)
		if not d.has("edges"):
			d["edges"] = []
		for one: Dictionary in sets:
			(d["edges"] as Array).append({"plan": one, "seed": cx.ent % 9973})
		for run: PackedVector2Array in (pl["runs"] as Array) + (pl["fields"] as Array):
			for k in run.size() - 1:
				var n := maxi(1, ceili(run[k].distance_to(run[k + 1]) * 2.0))
				for i in n + 1:
					cx.add_solid(Rect2(run[k].lerp(run[k + 1], float(i) / n) - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), "ring")
		for g: Dictionary in pl["gates"]:
			for e: Vector2 in [g["a"], g["b"]]:
				cx.add_solid(Rect2(e - Vector2(0.75, 0.75), Vector2(1.5, 1.5)), "ring")


static func _edge_of(design: RegionDesign, rec: Dictionary, q: Dictionary) -> Dictionary:
	var doors: Array = []
	for b: Dictionary in rec["buildings"]:
		if String(b.get("quarter", "")) == String(q["id"]):
			var st: Dictionary = rec["streets"][int(b["street"])]
			doors.append([b["door"], (b["door"] as Vector2) + _facing(b) * maxf(SettlementPlanner.poly_dist(b["door"], st["points"]) - float(st["half_width"]), 0.0)])
	return QuarterEdge.plan(q, rec["buildings"], rec["streets"], _ground.bind(design), _dry.bind(design), doors, _space_of(rec, q))


## What the record says of quarter `q`'s common ground, for its edge; {} where the place has more than one and it is not said whose it is.
static func _space_of(rec: Dictionary, q: Dictionary) -> Dictionary:
	if (rec["quarters"] as Array).size() != 1:
		return q.get("space", {})
	var sp: Dictionary = rec.get("space", {})
	var out := {"acres": sp.get("acres", []), "edge_at": sp.get("edge_at", []), "watering": sp.get("watering", PackedVector2Array())}
	if not (out["edge_at"] as Array).is_empty():
		out["edge_half"] = SettlementCity._square_half(String((q["common"] as Dictionary)["type"]), 0)
	return out


## Dry as the planner has it (SettlementPlanner._Ctx.dry).
static func _dry(p: Vector2, design: RegionDesign) -> bool:
	return design.is_dry(p.x, p.y, float(SettlementPlanner.rules()["plots"]["river_clear_m"]))


static func _ground(x: float, z: float, design: RegionDesign) -> float:
	return roundf(design.sample_height(x, z) * 4.0) * 0.25


## A trade builds in its own materials; the inn in its own; no house model more than twice.
static func _styles(cx: _Cx, summary: Dictionary) -> void:
	# A place is built as its own people build: the planner's forms and looks are its culture's (rules town_cultures). The
	# trade's borrowed styles that stood here made every fishing town the same town.
	for b0: Dictionary in cx.rec["buildings"]:
		(summary["styles"] as Dictionary)[String(b0["id"])] = "%s|%s|%s" % [String(b0["model"]), String(cx.rec.get("culture", "")), String(cx.rec.get("biome", ""))]


## The name board and its lantern, beside the road where a traveller comes in.
static func _entrance(cx: _Cx, summary: Dictionary) -> void:
	var arr: Vector2 = cx.rec.get("arrival", cx.c)
	var d: Vector2 = (arr - cx.c).normalized() if arr.distance_to(cx.c) > 1.0 else Vector2(1, 0)
	var side := Vector2(-d.y, d.x)
	var rot := SitePlan.quarter(d)
	var h := cx.half_of("name_post", rot)
	var cands: Array = []                    # [pos, rot]
	for back: float in [0.0, -3.0, -6.0, 3.0]:
		for lat: float in [3.0, -3.0, 3.75, -3.75, 4.5, -4.5, 5.5, -5.5, 7.0, -7.0]:
			cands.append([arr + d * back + side * lat, rot])
	# Then the verge of the street the traveller comes in by: from its outer end inward, 2-4 m off its edge on
	# either side, the board turned to face along that street (a place with no board is a breach: the audit).
	var best_st: Dictionary = {}
	var best_d := INF
	for st: Dictionary in cx.rec["streets"]:
		var pts: PackedVector2Array = st["points"]
		for q in pts.size():
			if pts[q].distance_to(arr) < best_d:
				best_d = pts[q].distance_to(arr)
				best_st = st
	if not best_st.is_empty():
		var pts2: PackedVector2Array = best_st["points"]
		if pts2[pts2.size() - 1].distance_to(arr) < pts2[0].distance_to(arr):
			pts2 = pts2.duplicate()
			pts2.reverse()                       # from the arrival end inward
		var hw := float(best_st["half_width"])
		var walked := 0.0
		for q2 in range(1, pts2.size()):
			var a2 := pts2[q2 - 1]
			var b2 := pts2[q2]
			var seg := a2.distance_to(b2)
			if seg < 0.01:
				continue
			var dir := (b2 - a2) / seg
			var nrm := Vector2(-dir.y, dir.x)
			var t := 0.0
			while t < seg and walked + t < 30.0:
				for off: float in [2.0, 3.0, 4.0]:
					for sg: float in [1.0, -1.0]:
						cands.append([a2 + dir * t + nrm * sg * (hw + off + 0.5), SitePlan.quarter(-dir)])
				t += 1.5
			walked += seg
	for m: float in [1.5, -6.0, -INF] if cx.laid else [1.5, -6.0]:      # on the levelled disc first; then the verge just past it, where level; then any, for a town's way in lies far out
		for cand: Array in cands:
			var pos: Vector2 = cand[0]
			var r2 := int(cand[1])
			var h2 := cx.half_of("name_post", r2)
			pos = Vector2(snappedf(pos.x, 0.25), snappedf(pos.y, 0.25))
			if cx.in_disc(pos, m) and cx.clear(Rect2(pos - h2, h2 * 2.0).grow(0.3), 0.6) and (m > 0.0 or _level(cx, Rect2(pos - h2, h2 * 2.0))):
				cx.put("name_post", pos, r2, "road")
				((cx.dress_of(pos)["props"] as Array).back() as Dictionary)["seed"] = 3 + int(cx.tr.get("board", 1))
				((cx.dress_of(pos)["props"] as Array).back() as Dictionary)["label"] = String(cx.rec.get("name", ""))
				summary["entrance"] = pos
				return


## Level enough on the final ground for _settle to keep a prop there (its footing spans 0.5 m at most).
static func _level(cx: _Cx, rc: Rect2) -> bool:
	var lo := INF
	var hi := -INF
	for p: Vector2 in [rc.get_center(), rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y)]:
		var y := roundf(cx.design.sample_height(p.x, p.y) * 4.0) * 0.25
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return hi - lo <= 0.25


## A fenced ring round each pen the animals' plan keeps horses, mules or oxen in, its gate toward the nearest street.
static func _paddocks(cx: _Cx, pens: Array, summary: Dictionary) -> void:
	var rules: Array = cx.doc.get("paddock_rules", [])
	for row: Dictionary in pens:
		if not rules.has(String(row.get("rule", ""))):
			continue
		var at: Vector2 = row["at"]
		for grow: float in [0.75, 0.25, -0.25]:
			var hr := float(row.get("radius_m", 3.0)) + grow
			var lo := Vector2(snappedf(at.x - hr, 0.5), snappedf(at.y - hr, 0.5))
			var rc := Rect2(lo, Vector2(snappedf(hr * 2.0, 0.5), snappedf(hr * 2.0, 0.5)))
			if cx.solid_hit(rc.grow(0.5)) or cx.path_hit(rc, PATH_R) or not cx.off_streets(rc.grow(0.25), 0.75):
				continue
			if not cx.in_disc(rc.get_center(), rc.size.length() * 0.5 + 1.0):
				continue
			# The gate: the rim cell nearest a street.
			var cells := ring_cells(rc)
			var gate := cells[0]
			var gd := INF
			for p in cells:
				for st: Dictionary in cx.rec["streets"]:
					var dd := SettlementPlanner.poly_dist(p, st["points"])
					if dd < gd:
						gd = dd
						gate = p
			var chain := open_ring(cells, gate, 0.8)
			if chain.is_empty():
				continue
			(cx.dress_of(at)["chains"] as Array).append({"kind": "fence", "cells": chain, "seed": cx.k})
			(summary["paddocks"] as Array).append({"rule": String(row["rule"]), "rect": rc, "gate": gate, "cells": chain})
			for q in 4:      # the rim is solid to what comes after, the inside stays the animals'
				cx.add_solid(_rim(rc, q), "ring")
			break


static func _rim(rc: Rect2, q: int) -> Rect2:
	match q:
		0: return Rect2(rc.position, Vector2(rc.size.x, 0.5))
		1: return Rect2(Vector2(rc.position.x, rc.end.y - 0.5), Vector2(rc.size.x, 0.5))
		2: return Rect2(rc.position, Vector2(0.5, rc.size.y))
	return Rect2(Vector2(rc.end.x - 0.5, rc.position.y), Vector2(0.5, rc.size.y))


static func _yard_ok(cx: _Cx, b: Dictionary, rc: Rect2) -> bool:
	return _yard_why(cx, b, rc) == ""


## Why a yard ring of this rectangle cannot stand ("" when it can): the first thing in its way.
static func _yard_why(cx: _Cx, b: Dictionary, rc: Rect2) -> String:
	var id := String(b["id"])
	var ydoc: Dictionary = cx.doc.get("yard", {})
	var g := rc.grow(float(ydoc.get("clear_m", 0.5)))
	for so: Array in cx.solids_near(g):
		var tag := String(so[1])
		var r: Rect2 = so[0]
		if tag == id or tag == id + "_keep":
			continue
		if tag == id + "_own":
			if not (rc.grow(-0.75).encloses(r) or not g.intersects(r)):
				return "own"
		elif tag == "ring" and rc.intersects(r):     # a neighbour's ring may run beside this one, not through it
			return "ring"
		elif tag != "ring" and g.intersects(r):
			return "solid " + (tag.substr(tag.find("_b") + 2).lstrip("0123456789") if tag.contains("_b") else tag)
	if cx.path_hit(rc, PATH_R, id):
		return "path"
	if not cx.off_streets(rc.grow(0.25), float(ydoc.get("street_m", 0.75))):
		return "street"
	var relief := float(ydoc.get("relief_m", 0.75))
	for p: Vector2 in [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y)]:
		if not cx.in_disc(p, 1.0):
			if absf(cx.design.design_height(p.x, p.y) - float(b["y"])) > relief or not cx.pcx.dry(Rect2(p, Vector2.ZERO)):
				return "relief"
	return ""


## A home's yard ring (the rings pass, before any yard is filled): grown side by side from a strip round the house
## until something is in the way; a fence, hedge, wattle or wall by trade, biome and culture; its gate on the door path.
static func _ring(cx: _Cx, b: Dictionary, summary: Dictionary) -> void:
	var id := String(b["id"])
	if String(b["role"]) != "home" or cx.lined.has(String(b.get("quarter", ""))):      # a close, a clan's court: its line is the fence, the gardens lie open in it
		return
	if b.has("dir") and maxf(absf((b["dir"] as Vector2).x), absf((b["dir"] as Vector2).y)) < 0.999:
		if fences_before(cx.design):
			_back_yard_before(cx, b, summary)
		else:
			_back_yard(cx, b, summary)
		return
	var yd: Dictionary = cx.doc.get("yard", {})
	var bp: Vector2 = b["pos"]
	var fdir := _facing(b)
	var lat := Vector2(-fdir.y, fdir.x)
	var door: Vector2 = b["door"]
	var path_end: Vector2 = door
	for pa: Array in cx.paths:
		if String(pa[2]) == id:
			path_end = pa[1]
	var front_room := door.distance_to(path_end) - 0.5 - 1.25
	var e: Array = (yd.get("min_e", [1.0, 1.0, 0.75, 0.75]) as Array).duplicate()   # front, back, left, right beyond the footprint
	var e_max := [minf(float(yd.get("front_max_m", 3.5)), front_room), cx.span(yd.get("back_m", [4.0, 8.0])),
		cx.span(yd.get("side_m", [1.5, 5.0])), cx.span(yd.get("side_m", [1.5, 5.0]))]
	var kind := _pick_weighted(cx, _boundary_weights(cx))
	e = _own_e(cx, b, e)                         # the planner's own yard things stand inside the ring, not across it
	var ok := front_room >= float(yd.get("front_min_m", 1.0)) and float(e[0]) <= maxf(float(e_max[0]), float((yd.get("min_e", [1.0]) as Array)[0]))
	var why := _yard_why(cx, b, _yard_rect(b, e)) if ok else "front"
	var tally: Dictionary = summary["ring_why"]
	tally[why if why != "" else "ok"] = int(tally.get(why if why != "" else "ok", 0)) + 1
	if why != "":                                # no room for a ring: a house on the street has no garden before it
		if fences_before(cx.design) and _front_before(cx, b, summary, kind):
			tally["front_fence"] = int(tally.get("front_fence", 0)) + 1
		return
	var open := [1, 2, 3, 0]
	while not open.is_empty():
		for side: int in open.duplicate():
			var e2 := e.duplicate()
			e2[side] = float(e[side]) + 0.5
			if float(e2[side]) > float(e_max[side]) or not _yard_ok(cx, b, _yard_rect(b, e2)):
				open.erase(side)
			else:
				e = e2
	var rc := _yard_rect(b, e)
	var cells := ring_cells(rc)
	# The gate: where the door path leaves the yard.
	var gate := door
	var gd := INF
	for p in cells:
		var along := (p - door).dot(fdir)
		var off := absf((p - door).dot(lat))
		if along > 0.0 and off < gd:
			gd = off
			gate = p
	var walk: PackedVector2Array = b.get("path", PackedVector2Array())
	if RegionSwitch.QUARTERED <= cx.design.country_rev and walk.size() > 1:      # the way as it is walked, which may leave the yard round a corner: the gate is where it does
		gd = INF
		for p in cells:
			var by := SettlementPlanner.poly_dist(p, walk)
			if by < gd:
				gd = by
				gate = p
		gd = 0.0 if gd < 0.75 else INF
	var gate_half := float(yd.get("gate_half_m", 1.0))
	var chain := open_ring(cells, gate, gate_half)
	if RegionSwitch.QUARTERED <= cx.design.country_rev and walk.size() > 1:
		for wider: float in [0.5, 1.0, INF]:         # a way that leaves aslant wants more room
			if not _across(chain, walk):
				break
			chain = open_ring(cells, gate, gate_half + wider) if is_finite(wider) else PackedVector2Array()
	if chain.is_empty() or gd > 0.5:
		tally["gate"] = int(tally.get("gate", 0)) + 1
		if fences_before(cx.design) and _front_before(cx, b, summary, kind):
			tally["front_fence"] = int(tally.get("front_fence", 0)) + 1
		return
	(cx.dress_of(bp)["chains"] as Array).append({"kind": kind, "cells": chain, "seed": cx.k})
	(summary["yards"] as Array).append({"building": id, "rect": rc, "kind": kind, "gate": gate, "cells": chain})
	cx.rings[id] = rc
	for q3 in 4:
		cx.add_solid(_rim(rc, q3), "ring")


## Whether a cell of the fence stands in the way that is walked to the door.
static func _across(chain: PackedVector2Array, walk: PackedVector2Array) -> bool:
	for c: Vector2 in chain:
		for q in range(1, walk.size()):
			if seg_hits(walk[q - 1], walk[q], Rect2(c - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), 0.9):
				return true
	return false


## The yard of a house that stands at an angle: a fence, hedge or wall from one back corner round the ground behind it to a gate by
## the other. As deep as there is room for; where it cannot go all the way round, none is raised.
static func _back_yard(cx: _Cx, b: Dictionary, summary: Dictionary) -> void:
	var id := String(b["id"])
	var hl := SettlementPlanner.own_half(b)
	var kind := _pick_weighted(cx, _boundary_weights(cx))
	var deep := cx.span((cx.doc.get("yard", {}) as Dictionary).get("back_m", [4.0, 8.0]))
	deep = float(cx.gardens.get(id, deep))           # a house in a town has the garden the town's plan gives it, to its end
	var side := 1.0 if cx.f() < 0.5 else -1.0
	var cells := PackedVector2Array()
	var line := PackedVector2Array()
	while cells.is_empty() and deep >= BACK_LEAST_M:
		line.clear()
		for v: Vector2 in [Vector2(-(hl.x - 0.4) * side, -hl.y - 0.3), Vector2(-(hl.x - 0.4) * side, -hl.y - deep), Vector2((hl.x - 0.4) * side, -hl.y - deep), Vector2((hl.x - 0.4) * side, -hl.y - 1.6)]:
			line.append((b["pos"] as Vector2) + SettlementPlanner.in_world(b, v))
		cells = _whole(cx, b, line)
		deep -= 0.5
	if cells.is_empty():
		return
	(cx.dress_of(b["pos"])["chains"] as Array).append({"kind": kind, "cells": cells, "seed": cx.k})
	(summary["yards"] as Array).append({"building": id, "kind": kind, "cells": cells, "gate": line[line.size() - 1], "line": true})
	for q2 in cells:
		cx.add_solid(Rect2(q2 - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), "ring")


## The cells along `line` from where it comes out of the house's wall, or none where something stands in the way.
static func _whole(cx: _Cx, b: Dictionary, line: PackedVector2Array) -> PackedVector2Array:
	var cells := PackedVector2Array()
	var length := SettlementPlanner.poly_len(line)
	var k := 0.0
	while k <= length:
		var p: Vector2 = SettlementPlanner.poly_at(line, k)[0]
		k += 0.25
		var q := Vector2(floorf(p.x * 2.0) * 0.5 + 0.25, floorf(p.y * 2.0) * 0.5 + 0.25)
		if not cells.is_empty() and cells[-1] == q:
			continue
		var here := Rect2(q - Vector2(0.25, 0.25), Vector2(0.5, 0.5))
		if cells.is_empty() and in_house(b, here, Vector2.ZERO, Vector2.ZERO, -0.5):
			continue                                         # the house's own corner: the fence starts where it comes out of the wall
		if not cx.clear(here, 0.25, String(b["id"])):
			return PackedVector2Array()
		cells.append(q)
	return cells


## A journey begun before the country's number 3 keeps the fences it was laid out with, those with an end in the open too: the ground worn
## beside them and what stands clear of them hang on them, and an old journey's country stays as it is, bit for bit (tools/country_sums.gd).
static func fences_before(design: RegionDesign) -> bool:
	return design.country_rev < RegionSwitch.GROUNDED


## From number 3 on a thing is set down by the ground as it is laid: a house's level foot, its bank, a terrace. Asked of the bare design
## instead, a woodpile found room on what became a step, and `_settle` left it out again: the plot stood bare.
static func on_laid(design: RegionDesign) -> bool:
	return not fences_before(design)


static func _back_yard_before(cx: _Cx, b: Dictionary, summary: Dictionary) -> void:
	var id := String(b["id"])
	var hl := SettlementPlanner.own_half(b)
	var kind := _pick_weighted(cx, _boundary_weights(cx))
	var deep := cx.span((cx.doc.get("yard", {}) as Dictionary).get("back_m", [4.0, 8.0]))
	var side := 1.0 if cx.f() < 0.5 else -1.0
	var line := PackedVector2Array()
	for v: Vector2 in [Vector2(-(hl.x - 0.4) * side, -hl.y - 0.3), Vector2(-(hl.x - 0.4) * side, -hl.y - deep), Vector2((hl.x - 0.4) * side, -hl.y - deep), Vector2((hl.x - 0.4) * side, -hl.y - 1.8)]:
		line.append((b["pos"] as Vector2) + SettlementPlanner.in_world(b, v))
	var cells := PackedVector2Array()
	var seen := {}
	var L := SettlementPlanner.poly_len(line)
	var k := 0.0
	var all := 0
	while k <= L:
		var p: Vector2 = SettlementPlanner.poly_at(line, k)[0]
		k += 0.25
		var c := Vector2i(floori(p.x * 2.0), floori(p.y * 2.0))
		if seen.has(c):
			continue
		seen[c] = true
		all += 1
		var q := (Vector2(c) + Vector2(0.5, 0.5)) * 0.5
		var here := Rect2(q - Vector2(0.25, 0.25), Vector2(0.5, 0.5))
		if in_house(b, here, Vector2.ZERO, Vector2.ZERO, -0.5):
			continue                                         # the house's own corner: the fence starts where it comes out of the wall
		if cx.clear(here, 0.25, id) and (cells.is_empty() or q.distance_to(cells[-1]) < 0.75):      # and it goes on from the last one
			cells.append(q)
		elif cells.size() > 0:
			break                                            # what is in the way ends it: no loose piece beyond
	if cells.size() * 2 < all:
		return
	(cx.dress_of(b["pos"])["chains"] as Array).append({"kind": kind, "cells": cells, "seed": cx.k})
	(summary["yards"] as Array).append({"building": id, "kind": kind, "cells": cells, "gate": line[line.size() - 1], "line": true})
	for q2 in cells:
		cx.add_solid(Rect2(q2 - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), "ring")


## A home whose full ring has no room: a fence along its front, its gate where the door path crosses it (fences_before).
static func _front_before(cx: _Cx, b: Dictionary, summary: Dictionary, kind: String) -> bool:
	if b.has("dir") and maxf(absf((b["dir"] as Vector2).x), absf((b["dir"] as Vector2).y)) < 0.999:
		return false
	var id := String(b["id"])
	var yd: Dictionary = cx.doc.get("yard", {})
	var rot := int(b["rot"])
	var wh: Vector2 = b["half"]
	var hl := wh if (rot & 1) == 0 else Vector2(wh.y, wh.x)
	var bp: Vector2 = b["pos"]
	var door: Vector2 = b["door"]
	var fdir := _facing(b)
	var lat := Vector2(-fdir.y, fdir.x)
	var path_end: Vector2 = door
	for pa: Array in cx.paths:
		if String(pa[2]) == id:
			path_end = pa[1]
	var room := door.distance_to(path_end) - 0.5 - float(yd.get("street_m", 0.75)) - 0.5
	if room < 0.5:
		return false
	var df := clampf(room, 0.5, float(yd.get("front_fence_m", 2.0)))
	var gate_half := float(yd.get("gate_half_m", 1.0))
	var out := float(yd.get("front_side_m", 1.0))
	# The straight way from the step before the door to the nearest point of its street stays open too (where the door
	# path bends, a fence beside the gate stood across it).
	var step0 := door + fdir * 0.75
	var street_pt := step0
	var sd0 := INF
	if int(b.get("street", -1)) >= 0 and int(b["street"]) < (cx.rec["streets"] as Array).size():
		var spts: PackedVector2Array = cx.rec["streets"][int(b["street"])]["points"]
		for q0 in range(1, spts.size()):
			var cp := Geometry2D.get_closest_point_to_segment(step0, spts[q0 - 1], spts[q0])
			if cp.distance_to(step0) < sd0:
				sd0 = cp.distance_to(step0)
				street_pt = cp
	# The line's cells on the 0.5 m lattice, local x from one corner past the house to the other.
	var pts: Array[Vector2] = []
	var x := -hl.x - out
	while x <= hl.x + out + 0.01:
		pts.append(bp + SitePlan.turn(rot, Vector2(x, hl.y + df)))
		x += 0.5
	var runs: Array = []
	var cur := PackedVector2Array()
	var gate := Vector2.INF
	for p: Vector2 in pts:
		var c := Vector2(floorf(p.x * 2.0) * 0.5 + 0.25, floorf(p.y * 2.0) * 0.5 + 0.25)
		var on_path := absf((c - door).dot(lat)) <= gate_half + 0.25
		var on_line := Geometry2D.get_closest_point_to_segment(c, step0, street_pt).distance_to(c) <= 0.75
		var rc := Rect2(c - Vector2(0.25, 0.25), Vector2(0.5, 0.5))
		var free := not on_path and not on_line and not cx.solid_hit(rc.grow(0.1), id) and not cx.path_hit(rc, PATH_R, id) and cx.off_streets(rc, 0.25)
		if on_path and (gate == Vector2.INF or absf((c - door).dot(lat)) < absf((gate - door).dot(lat))):
			gate = c                                  # the gate's middle: the cell nearest the door's line
		if free and (cur.is_empty() or cur[cur.size() - 1].distance_to(c) <= 0.75):
			if cur.is_empty() or cur[cur.size() - 1] != c:
				cur.append(c)
		else:
			if cur.size() >= 3:
				runs.append(cur)
			cur = PackedVector2Array()
			if free:
				cur.append(c)
	if cur.size() >= 3:
		runs.append(cur)
	if runs.is_empty() or gate == Vector2.INF:
		return false
	for run: PackedVector2Array in runs:
		(cx.dress_of(bp)["chains"] as Array).append({"kind": kind, "cells": run, "seed": cx.k})
		for c2: Vector2 in run:
			cx.add_solid(Rect2(c2 - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), "ring")
	(summary["fronts"] as Array).append({"building": id, "runs": runs, "gate": gate, "kind": kind})
	return true


## The inn's pen kit (rail, trough, hay, mounting block) in the settlement's style: its wealth, moved a step by its culture
## (settlement_dress.json `pen_kit`): 0 rustic timber, 1 planked, 2 dressed stone. Recorded on the prop just put as
## `kit`, with a seed of its own settlement and inn (1..16); the build hands VoxelCraft the seed that carries both
## (VoxelCraft.kit_seed). Placement is not touched.
static func _kit(cx: _Cx, at: Vector2) -> void:
	var pk: Dictionary = cx.doc.get("pen_kit", {})
	if pk.is_empty():
		return
	var by: Array = pk.get("wealth", [0, 1, 1, 2])
	var st := int(by[clampi(int(cx.rec.get("wealth", 1)), 0, by.size() - 1)])
	st += int((pk.get("culture", {}) as Dictionary).get(String(cx.rec.get("culture", "")), 0))
	var pr: Dictionary = (cx.dress_of(at)["props"] as Array).back()
	pr["kit"] = clampi(st, 0, 2)
	# Each inn its own arrangement (the hay, the wear): a seed of its settlement and building, not of the put order,
	# which comes out alike in every settlement.
	pr["seed"] = 1 + posmod(hash("%s/%s/%s" % [String(cx.rec.get("id", "")), String(pr["of"]), String(pr["type"])]), 16)


## The boundary kinds' weights for this place: the trade's, then the biome's (`boundary_biome`, added at full weight
## over half the trade's) and the culture's (`boundary_culture`, multiplied), so one trade fences differently in a fen
## and on a fell.
static func _boundary_weights(cx: _Cx) -> Dictionary:
	var w: Dictionary = (cx.tr.get("boundary", {"fence": 1.0}) as Dictionary).duplicate()
	var bio: Dictionary = (cx.doc.get("boundary_biome", {}) as Dictionary).get(String(cx.rec.get("biome", "")), {})
	if not bio.is_empty():
		for k0: String in w.keys():
			w[k0] = float(w[k0]) * 0.5
		for k: String in bio:
			w[k] = float(w.get(k, 0.0)) + float(bio[k])
	var cul: Dictionary = (cx.doc.get("boundary_culture", {}) as Dictionary).get(String(cx.rec.get("culture", "")), {})
	for k2: String in cul:
		w[k2] = float(w.get(k2, 0.0)) * float(cul[k2])
	return w


## One plot: a home's ringed yard and what stands in it; the inn's rail, trough and bench; a work building's stock.
static func _plot(cx: _Cx, b: Dictionary, summary: Dictionary) -> void:
	var id := String(b["id"])
	var role := String(b["role"])
	if role == "landmark":
		return
	var yd: Dictionary = cx.doc.get("yard", {})
	var wh: Vector2 = b["half"]
	var bp: Vector2 = b["pos"]
	var foot := Rect2(bp - wh, wh * 2.0)
	var fdir := _facing(b)
	var lat := Vector2(-fdir.y, fdir.x)
	var door: Vector2 = b["door"]
	var before := cx.n_props
	if role == "inn":
		for cand: Vector3 in [Vector3(1, 2.0, 4.5), Vector3(1, 1.25, 4.5), Vector3(1, 2.75, 4.5), Vector3(-1, 2.0, 4.5), Vector3(-1, 1.25, 4.5),
				Vector3(-1, 2.75, 4.5), Vector3(1, 1.25, 6.0), Vector3(-1, 1.25, 6.0), Vector3(1, 0.75, 3.75), Vector3(-1, 0.75, 3.75)]:
			var sgn := cand.x
			for out_m: float in [cand.y]:
				var hp := door + fdir * out_m + lat * sgn * cand.z
				hp = Vector2(snappedf(hp.x, 0.25), snappedf(hp.y, 0.25))
				var hh := cx.half_of("hitching_rail", int(b["rot"]))
				if cx.clear(Rect2(hp - hh, hh * 2.0).grow(0.3), 0.3):
					cx.put("hitching_rail", hp, int(b["rot"]), id, "", fdir if b.has("dir") else Vector2.ZERO)
					_kit(cx, hp)
					summary["rails"] = int(summary["rails"]) + 1
					var tp := hp + lat * sgn * 4.0
					var th := cx.half_of("water_trough", int(b["rot"]))
					if cx.clear(Rect2(tp - th, th * 2.0).grow(0.3), 0.3):
						cx.put("water_trough", tp, int(b["rot"]), id, "", fdir if b.has("dir") else Vector2.ZERO)
						_kit(cx, tp)
					break
			if int(summary["rails"]) > 0:
				break
		if int(summary["rails"]) == 0:
			# No room before the front (the inn stands close to its street): the rail along a side wall, by the front corner.
			var side_half := SettlementPlanner.own_half(b).x
			var deep_half := SettlementPlanner.own_half(b).y
			var rr := (int(b["rot"]) + 1) & 3
			var sh := cx.half_of("hitching_rail", rr)
			for sgn2: float in [1.0, -1.0]:
				for back: float in [1.5, 3.0, 4.5]:
					for gap: float in [1.1, 1.6]:
						var sp := bp + lat * sgn2 * (side_half + gap) + fdir * (deep_half - back)
						sp = Vector2(snappedf(sp.x, 0.25), snappedf(sp.y, 0.25))
						if int(summary["rails"]) == 0 and cx.clear(Rect2(sp - sh, sh * 2.0).grow(0.3), 0.3):
							cx.put("hitching_rail", sp, SitePlan.quarter(lat * sgn2), id, "", (lat * sgn2) if b.has("dir") else Vector2.ZERO)
							_kit(cx, sp)
							summary["rails"] = 1
		if cx.laid:                                  # still none (it stands on a slope, or askew): by any wall, wherever there is level room for it
			for off: float in [0.3, 0.8, 1.3, 2.0, 2.8]:
				if int(summary["rails"]) == 0 and cx.lean("hitching_rail", b, ["right", "left", "front", "back"], 0.3, Rect2(), off, 1.5):
					summary["rails"] = 1
		var bh := cx.half_of("bench", int(b["rot"]))
		for blat: float in [-3.2, 3.2, -4.2, 4.2]:          # against the front wall, beside the door's apron
			var bench := door + fdir * 0.6 + lat * blat
			bench = Vector2(snappedf(bench.x, 0.25), snappedf(bench.y, 0.25))
			if cx.design.country_rev >= RegionSwitch.QUARTERED and absf((bench - (b["pos"] as Vector2)).dot(lat)) > SettlementPlanner.own_half(b).x - 0.3:
				continue                                   # past the end of the wall it is to stand against
			if cx.clear(Rect2(bench - bh, bh * 2.0).grow(0.2), 0.3, id + "_own"):
				cx.put("bench", bench, int(b["rot"]), id, "", fdir if b.has("dir") else Vector2.ZERO)
				break
	if String(b.get("district", "")) == "outside" and String(b["type"]) == String(Quarter.plan_words()["first_out"]):      # the first house on the road out: a trough and a rail
		for thing: String in ["water_trough", "hitching_rail"]:
			for off: float in [0.0, 0.6, 1.2]:
				if cx.lean(thing, b, ["front", "right", "left"], 0.4, Rect2(), off, 1.5):
					break
	if role != "home":
		var stock: Array = cx.tr.get("work_props", []) if role == "work" else ["barrels", "crates", "woodpile", "flower_tubs"]
		var want := int(roundf(float(3 + int(cx.f() * 2.0)) * cx.clutter))
		var si := int(cx.f() * float(maxi(stock.size(), 1)))
		for q in stock.size():
			if cx.n_props - before >= want + (2 if role == "inn" and cx.clutter >= 0.5 else 0):
				break
			cx.lean(String(stock[(si + q) % stock.size()]), b, ["right", "left", "back", "front"], 0.6)
		if cx.n_props == before and cx.clutter >= 1.0:
			cx.lean("barrels", b, ["back", "left", "right", "front"], 0.2)
		_never_bare(cx, b, before)
		return
	# ---- a home: its ring was laid in the rings pass (_ring); the yard's things inside it, or round the house.
	var rc0: Variant = cx.rings.get(id)
	var ringed := rc0 is Rect2
	if ringed:
		var inner := (rc0 as Rect2).grow(-0.6)
		var plist: Array = cx.tr.get("yard_props", [])
		var want2 := int(round(cx.span(yd.get("props", [2, 4])) * cx.clutter))
		var s0 := 1 + int(cx.f() * float(maxi(plist.size() - 1, 1)))
		for q2 in plist.size():
			if cx.n_props - before >= want2:
				break
			# The garden bed first, then the trade's things from a drawn start.
			var type: String = String(plist[0]) if q2 == 0 else String(plist[1 + (s0 + q2 - 1) % maxi(plist.size() - 1, 1)])
			cx.lean(type, b, ["back", "left", "right"], 0.4, inner)
		if cx.n_props - before < 1 and cx.clutter >= 1.0:
			cx.lean("barrels", b, ["back", "left", "right", "front"], 0.3)      # a small ring: something small by the wall
	if not ringed:
		var plist2: Array = cx.tr.get("yard_props", [])
		var s1 := int(cx.f() * float(maxi(plist2.size(), 1)))
		for q4 in plist2.size():
			if cx.n_props - before >= int(roundf(2.0 * cx.clutter)):
				break
			cx.lean(String(plist2[(s1 + q4) % plist2.size()]), b, ["back", "left", "right"], 0.5)
		if cx.n_props - before < 1 and cx.clutter >= 1.0:       # a tidy place: a plot with little keeps little
			cx.lean(["flower_tubs", "barrels", "crates", "bench"][s1 % 4], b, ["front", "back", "left", "right"], 0.3)
		var deep := float(cx.gardens.get(id, 0.0))
		var row := 3.2
		if cx.dug.has(id):
			if float(cx.dug[id]) > 0.0:
				cx.lean("tree_ring", b, ["back"], 0.4, Rect2(), float(cx.dug[id]))
			row = deep
		while row + 4.6 < deep:                           # the garden itself: beds one behind the other, a hive or the washing at its end
			cx.lean(String(["garden", "garden", "washing_line", "garden", "beehive_garden"][int(cx.f() * 4.99)]), b, ["back"], 0.4, Rect2(), row)
			row += 4.8
		if not (summary["yards"] as Array).any(func(y: Dictionary) -> bool: return String(y["building"]) == id):
			_never_bare(cx, b, before)


## A plot where nothing found its place by the wall still has one small thing: a little further out, or just round a corner, but
## never so far off that it stands loose (SettlementAudit: two metres).
static func _never_bare(cx: _Cx, b: Dictionary, before: int) -> void:
	for more: float in [0.0, 0.4, 0.8, 1.2, 1.6, 1.8]:
		for small: String in ["barrels", "crates", "woodpile", "flower_tubs"]:
			if cx.n_props == before:
				cx.lean(small, b, ["back", "right", "left", "front"], 0.2, Rect2(), more, 1.5)
	if cx.laid:                                     # a house on a slope has no level ground for a pile: a bench by its wall
		for off: float in [0.0, 0.4, 0.8, 1.2]:
			if cx.n_props == before:
				cx.lean("bench", b, ["front", "back", "right", "left"], 0.2, Rect2(), off, 1.0)
		if cx.n_props == before:
			_next_to_it(cx, b)


## A house in a closed row has no hand of ground of its own: a pile its neighbour set down against this very wall is this house's,
## when the neighbour has others.
static func _next_to_it(cx: _Cx, b: Dictionary) -> void:
	var near: Dictionary = {}
	var best := 0.6
	var turned := false
	var of := {}
	for id: String in cx.out:
		for p: Dictionary in cx.out[id]["props"]:
			of[String(p["of"])] = int(of.get(String(p["of"]), 0)) + 1
	for id2: String in cx.out:
		for p2: Dictionary in cx.out[id2]["props"]:
			if int(of[String(p2["of"])]) < 2 or not ["barrels", "crates", "woodpile", "flower_tubs", "bench", "plank_stack"].has(String(p2["type"])):
				continue
			var h: Vector2 = p2["half"]
			var fd := _facing(b)
			var sd := Vector2(-fd.y, fd.x)
			var v := (p2["pos"] as Vector2) - (b["pos"] as Vector2)
			var hl := SettlementPlanner.own_half(b)
			var n := sd * signf(v.dot(sd)) if absf(v.dot(sd)) - hl.x > absf(v.dot(fd)) - hl.y else fd * signf(v.dot(fd))
			var faces: Vector2 = p2["dir"] if p2.has("dir") else SitePlan.turn(int(p2["rot"]), Vector2(0, 1))
			if absf(faces.dot(n)) < 0.95:
				continue                                 # it stands sideways to this wall
			var off := INF
			for fr: Rect2 in SettlementCity.foot_of(b):
				var gap := ((p2["pos"] as Vector2) - fr.get_center()).abs() - fr.size * 0.5 - h
				off = minf(off, Vector2(maxf(gap.x, 0.0), maxf(gap.y, 0.0)).length())
			if off < best:
				best = off
				near = p2
				turned = faces.dot(n) < 0.0
	if not near.is_empty():
		near["of"] = String(b["id"])
		if turned:                                       # its back to this wall now
			near["rot"] = (int(near["rot"]) + 2) & 3
			if near.has("dir"):
				near["dir"] = -(near["dir"] as Vector2)
		cx.n_props += 1


## The worn ground: irregular dirt round each building (in place of the planner's yard rectangle) and along the
## lanes' edges on the level disc. Pads of the ground's own level: they change a cell's material, not its height.
static func _worn(cx: _Cx) -> void:
	var wd: Dictionary = cx.doc.get("worn", {})
	for b: Dictionary in cx.rec["buildings"]:
		var home := String(b["role"]) == "home"
		var n := int(round(cx.span(wd.get("home" if home else "work", [3, 5]))))
		var wh: Vector2 = b["half"]
		var bp: Vector2 = b["pos"]
		var fdir := _facing(b)
		for q in n:
			var r := cx.span(wd.get("radius_m", [1.5, 2.7])) * (0.8 if home else 1.0)
			# A point on the footprint's rim (a home's mostly at its front), pushed out a little.
			var t := cx.f()
			var u := cx.f()
			var edge: Vector2 = Vector2(lerpf(-wh.x, wh.x, t), wh.y if u < 0.5 else -wh.y) if cx.f() < 0.5 else Vector2(wh.x if u < 0.5 else -wh.x, lerpf(-wh.y, wh.y, t))
			if home and edge.dot(fdir) < 0.0 and cx.f() < 0.7:
				edge = -edge
			var p := bp + edge + edge.normalized() * cx.rng(0.0, 1.2)
			var rc := Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0)
			var flat := cx.in_disc(p, r + 1.5) and absf(float(b["y"]) - cx.gy) < 0.01
			# Its own path at its own level may run through the worn ground; any other keeps the blob's apron off.
			var near_path := cx.path_hit(Rect2(p, Vector2.ZERO), r + 1.75, String(b["id"]))
			for pa: Array in cx.paths:
				if String(pa[2]) == String(b["id"]) and seg_hits(b["door"], pa[1], Rect2(p, Vector2.ZERO), r + (1.5 if flat else 1.75)):
					near_path = true
			if near_path or not cx.off_streets(rc, 1.25):
				continue
			if not flat and (absf(cx.design.design_height(p.x, p.y) - float(b["y"])) > 0.6 or not cx.pcx.dry(rc)):
				continue
			if cx.solid_hit(Rect2(p, Vector2.ZERO).grow(r), String(b["id"])):
				# Another house, a field or a centre piece within the blob: its own ground stays its own.
				var foreign := false
				for so: Array in cx.solids_near(rc):
					var tag := String(so[1])
					if (tag == "field" or tag == "piece" or (tag.contains("_b") and not tag.begins_with(String(b["id"])) and not tag.ends_with("_own"))) and (so[0] as Rect2).intersects(rc):
						foreign = true
				if foreign:
					continue
			if cx.on_space(p, r):
				continue
			cx.pad(p, r, float(b["y"]), F.Mat.DIRT if (home or cx.f() < 0.35) else F.Mat.YARD, 1.0)
	var step := float(wd.get("verge_step_m", 3.0))
	for st: Dictionary in cx.rec["streets"]:
		var pts: PackedVector2Array = st["points"]
		var L := SettlementPlanner.poly_len(pts)
		var along := 1.0
		while along < L:
			var pa: Array = SettlementPlanner.poly_at(pts, along)
			along += step * cx.rng(0.7, 1.4)
			if cx.f() > float(wd.get("verge_p", 0.55)):
				continue
			var tg: Vector2 = pa[1]
			var r2 := cx.rng(1.3, 1.9)
			var p2: Vector2 = (pa[0] as Vector2) + Vector2(-tg.y, tg.x) * (1.0 if cx.f() < 0.5 else -1.0) * (float(st["half_width"]) + cx.rng(0.75, 1.3))
			if not cx.in_disc(p2, r2 + 3.0) or cx.path_hit(Rect2(p2, Vector2.ZERO), r2 + 1.25):
				continue
			var hit := false
			for st9: Dictionary in cx.rec["streets"]:       # a worn edge beside one lane never lies over another
				if SettlementPlanner.poly_dist(p2, st9["points"]) < float(st9["half_width"]) + 0.65:
					hit = true
			for so2: Array in cx.solids_near(Rect2(p2 - Vector2(r2, r2), Vector2(r2, r2) * 2.0)):
				if String(so2[1]) != "ring" and String(so2[1]) != "dress" and not String(so2[1]).ends_with("_keep") and (so2[0] as Rect2).intersects(Rect2(p2 - Vector2(r2, r2), Vector2(r2, r2) * 2.0)):
					hit = true
			if not hit and not cx.on_space(p2, r2):
				# (in a country of quarters a town lies on more than one level: the worn edge is as high as the ground beside its lane)
				cx.pad(p2, r2, cx.gy if cx.design.country_rev < RegionSwitch.QUARTERED else snappedf(cx.design.sample_height(p2.x, p2.y), 0.25), F.Mat.DIRT, 0.5)


## The square's own life: market stalls at the green's rim facing in, and a cart or barrels beside them (data `square`).
static func _square(cx: _Cx, summary: Dictionary) -> void:
	var sq: Dictionary = cx.tr.get("square", {})
	if sq.is_empty():
		return
	var cen: Dictionary = (SettlementPlanner.rules().get("centres", {}) as Dictionary).get(String(cx.rec.get("centre", "")), {})
	var rc0 := float(cen.get("radius", 9.0))
	var want := int(round(cx.span(sq.get("stalls", [1, 2])) * maxf(cx.clutter, 0.5)))
	var got := 0
	if cx.rec.has("square"):
		summary["stalls"] = 0
		return                                    # a town's market is laid out by its plan (SettlementCity._square)
	# Stalls on the green's four sides, square to it, their counters to its middle; their goods behind them.
	var turn0 := int(cx.f() * 4.0) & 3
	for t in 12:
		if got >= want:
			break
		var out := SitePlan.turn((turn0 + t) & 3, Vector2(0, 1))
		var along: Vector2 = Vector2(-out.y, out.x) * float([0.0, 4.75, -4.75][t / 4])
		var p: Vector2 = cx.c + out * (rc0 + 1.75) + along
		p = Vector2(snappedf(p.x, 0.25), snappedf(p.y, 0.25))
		var rot := SitePlan.quarter(-out)
		var h := cx.half_of("market_stall", rot)
		if not cx.clear(Rect2(p - h, h * 2.0).grow(0.4), 0.75):
			continue
		cx.put("market_stall", p, rot, "square")
		got += 1
		var extras: Array = sq.get("beside", ["barrels", "crates"])
		var ex := String(extras[int(cx.f() * float(extras.size())) % extras.size()])
		var eh := cx.half_of(ex, rot)
		var ep: Vector2 = p + out * (absf(out.x) * (h.x + eh.x) + absf(out.y) * (h.y + eh.y) + 0.35)
		ep = Vector2(snappedf(ep.x, 0.25), snappedf(ep.y, 0.25))
		if cx.clear(Rect2(ep - eh, eh * 2.0), 0.75):
			cx.put(ex, ep, rot, "square")
	summary["stalls"] = got


## How far a town's houses reach from its centre (its level disc is the hamlet's measure, not the town's); a hamlet's radius.
static func _reach(rec: Dictionary) -> float:
	if not rec.has("tier"):
		return float(rec["radius"])
	var far := 0.0
	for b: Dictionary in rec["buildings"]:
		far = maxf(far, (b["pos"] as Vector2).distance_to(rec["pos"]))
	return far


## What the trade leaves round the place: racks, nets and boats; strip fields and stooks; stumps and log piles.
static func _outskirts(cx: _Cx) -> void:
	var radius := _reach(cx.rec) + (28.0 if cx.rec.has("tier") else 0.0)      # a town's lie beyond its wall
	for row: Array in cx.tr.get("outskirts", []):
		var type := String(row[0])
		var want := int(row[1])
		var got := 0
		if type == "strips" and (cx.rec.get("space", {}) as Dictionary).has("acres"):
			continue
		if type == "strips":
			# The planner's own fields become ploughed strips where they lie even; more strips beyond the houses.
			for fr: Rect2 in cx.rec.get("fields", []):
				if not cx.path_hit(fr, 2.5) and cx.off_streets(fr, 2.0):
					_strips(cx, fr)
			for _t in 40:
				if got >= want:
					break
				var a := cx.f() * TAU
				var fc := cx.c + Vector2(cos(a), sin(a)) * cx.rng(radius * 0.75, radius + 14.0)
				var wide := cx.f() < 0.5
				var fh := Vector2(8.0, 5.0) if wide else Vector2(5.0, 8.0)
				var fr2 := Rect2(Vector2(snappedf(fc.x - fh.x, 0.5), snappedf(fc.y - fh.y, 0.5)), fh * 2.0)
				if cx.solid_hit(fr2.grow(2.0)) or cx.path_hit(fr2, 2.5) or not cx.off_streets(fr2.grow(1.0), 2.5) or not cx.pcx.dry(fr2.grow(3.0)):
					continue
				if _strips(cx, fr2):
					cx.add_solid(fr2, "field")
					got += 1
			continue
		for _t2 in 60:
			if got >= want:
				break
			var a2 := cx.f() * TAU
			var p := cx.c + Vector2(cos(a2), sin(a2)) * cx.rng(radius * 0.55, radius + 8.0)
			# Stooks stand on the strips; the rest on open ground.
			if type == "stooks":
				var on_field := false
				for so: Array in cx.solids_near(Rect2(p, Vector2.ZERO)):
					if String(so[1]) == "field" and (so[0] as Rect2).grow(-1.0).has_point(p):
						on_field = true
				if not on_field:
					continue
				if _put_on_field(cx, type, p):
					got += 1
				continue
			# A trade's gear stands by the building that uses it, never loose in the open.
			var works: Array = (cx.rec["buildings"] as Array).filter(func(x: Dictionary) -> bool: return String(x["role"]) == "work")
			if works.is_empty() or not cx.lean(type, works[got % works.size()], ["back", "right", "left"], 1.0):
				break
			got += 1


static func _put_on_field(cx: _Cx, type: String, p: Vector2) -> bool:
	var rot := int(cx.f() * 4.0) & 3
	var h := cx.half_of(type, rot)
	var rc := Rect2(p - h, h * 2.0).grow(0.3)
	for so: Array in cx.solids_near(rc):
		if String(so[1]) != "field" and (so[0] as Rect2).intersects(rc):
			return false
	cx.put(type, Vector2(snappedf(p.x, 0.25), snappedf(p.y, 0.25)), rot, "field")
	return true


## A field as strips of turned soil and stubble, levelled where the ground is even enough to plough. False if not.
static func _strips(cx: _Cx, fr: Rect2) -> bool:
	var lo := INF
	var hi := -INF
	for p: Vector2 in [fr.position, fr.end, Vector2(fr.position.x, fr.end.y), Vector2(fr.end.x, fr.position.y), fr.get_center()]:
		var h: float = cx.gy if cx.in_disc(p, 1.0) else cx.design.design_height(p.x, p.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	if hi - lo > 1.0:
		return false
	var y := snappedf((lo + hi) * 0.5, 0.25)
	if cx.in_disc(fr.get_center(), fr.size.length() * 0.5 + 4.0):
		y = cx.gy
	var along_x := fr.size.x >= fr.size.y
	var n := maxi(2, int(round((fr.size.y if along_x else fr.size.x) / 3.0)))
	var w := (fr.size.y if along_x else fr.size.x) / float(n)
	var pads := PackedFloat64Array()
	for q in n:
		var mid := (float(q) + 0.5) * w
		var cpt := fr.position + (Vector2(fr.size.x * 0.5, mid) if along_x else Vector2(mid, fr.size.y * 0.5))
		var hx := fr.size.x * 0.5 if along_x else w * 0.5
		var hz := w * 0.5 if along_x else fr.size.y * 0.5
		pads.append_array(PackedFloat64Array([cpt.x, cpt.y, 0.0, y, float(F.Mat.SOIL if q % 2 == 0 else F.Mat.STUBBLE), hx, hz, 1.5]))
	if not cx.pcx.pads_ok(pads):
		return false
	var d := cx.dress_of(fr.get_center())
	var dp: PackedFloat64Array = d["pads"]
	dp.append_array(pads)
	d["pads"] = dp
	return true


## Trees and shrubs between the plots, and a few at the green's edge. They join the block's own flora (add_trees).
const TREE_OFF_M := 1.0                  # a trunk so far from a lane's edge

## Whether p lies on one of the trodden lanes of a place of quarters (Quarter.lanes), or nearer to its edge than `m`.
static func on_lane(rec: Dictionary, p: Vector2, m: float) -> bool:
	for q: Dictionary in rec.get("quarters", []):
		for ln: Dictionary in q.get("lanes", []):
			var pts: PackedVector2Array = ln["points"]
			for i in range(1, pts.size()):
				if SettlementPlanner.seg_dist(p, pts[i - 1], pts[i]) < maxf(float(ln["half"][i - 1]), float(ln["half"][i])) + m:
					return true
	return false


static func _trees(cx: _Cx) -> void:
	var td: Dictionary = cx.tr.get("trees", {})
	var kinds: Array = td.get("kinds", ["oak_a"])
	var radius := _reach(cx.rec)
	var more := clampf(float((cx.rec["buildings"] as Array).size()) / 14.0, 1.0, 9.0) if cx.rec.has("tier") else 1.0   # a town's yards
	var rc0 := 9.0
	var cen: Dictionary = (SettlementPlanner.rules().get("centres", {}) as Dictionary).get(String(cx.rec.get("centre", "")), {})
	rc0 = float(cen.get("radius", 9.0))
	var jobs := [[int(td.get("green", 2)), rc0 - 1.5, rc0 + 2.0, 1.9, false], [int(float(td.get("n", 8)) * more), rc0 + 5.0, radius + 4.0, 2.2, false],
		[int(float(td.get("shrubs", 6)) * more), rc0 + 4.0, radius, 1.2, true]]
	for job: Array in jobs:
		var got := 0
		for _t in int(job[0]) * 14:
			if got >= int(job[0]):
				break
			var a := cx.f() * TAU
			var p := cx.c + Vector2(cos(a), sin(a)) * cx.rng(float(job[1]), float(job[2]))
			var kind: String = "thicket" if bool(job[4]) else String(kinds[int(cx.f() * float(kinds.size())) % kinds.size()])
			var h := float(job[3])
			var rc := Rect2(p - Vector2(h, h), Vector2(h, h) * 2.0)
			if not cx.clear(rc, 1.25) or on_lane(cx.rec, p, TREE_OFF_M):
				continue
			(cx.dress_of(p)["trees"] as Array).append([snappedf(p.x, 0.25), snappedf(p.y, 0.25), kind, int(cx.f() * 4.0) & 3])
			cx.add_solid(rc.grow(1.0 if not bool(job[4]) else 0.0), "tree")
			got += 1


## Where a thing of these half sizes meets the ground, from its middle; `dir`: the way its front looks when it stands at an angle.
static func _feet(h: Vector2, dir: Vector2) -> Array:
	var x := (dir.orthogonal() if dir != Vector2.ZERO else Vector2(1, 0)) * h.x * 0.8
	var y := (dir if dir != Vector2.ZERO else Vector2(0, 1)) * h.y * 0.8
	return [Vector2.ZERO, x + y, y - x, x - y, -x - y]


## How much the ground, as laid, rises under it.
static func _rise(design: RegionDesign, at: Vector2, h: Vector2, dir: Vector2) -> float:
	var lo := INF
	var hi := -INF
	for o: Vector2 in _feet(h, dir):
		var y := roundf(design.sample_height(at.x + o.x, at.y + o.y) * 4.0) * 0.25
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return hi - lo


## Heights, once the pads are indexed: each piece stands on the ground the cell pass will make. A prop on a step
## too high for its footing is left out; a ring that would climb more than a footing between cells is left out whole.
static func _settle(design: RegionDesign, st: Dictionary) -> void:
	var d: Dictionary = st["dress"]
	var keep: Array = []
	var laid := on_laid(design)
	for p: Dictionary in d["props"]:
		var pos: Vector2 = p["pos"]
		var h: Vector2 = p["half"]
		var lo := INF
		var hi := -INF
		for o: Vector2 in _feet(prop_half(data(), String(p["type"])), p["dir"]) if laid and p.has("dir") else _feet(h, Vector2.ZERO):
			var y := roundf(design.sample_height(pos.x + o.x, pos.y + o.y) * 4.0) * 0.25
			lo = minf(lo, y)
			hi = maxf(hi, y)
		if hi - lo > 0.5:
			continue
		p["y"] = lo
		keep.append(p)
	d["props"] = keep
	var chains: Array = []
	for ch: Dictionary in d["chains"]:
		var cells: PackedVector2Array = ch["cells"]
		var ys := PackedFloat32Array()
		var ok := true
		for q in cells.size():
			ys.append(roundf(design.sample_height(cells[q].x, cells[q].y) * 4.0) * 0.25)
			if q > 0 and absf(ys[q] - ys[q - 1]) > 0.5:
				ok = false
		if ok:
			ch["ys"] = ys
			chains.append(ch)
	d["chains"] = chains
	for ed: Dictionary in d.get("edges", []):      # the ground under it, for the build (a worker without the design)
		var at := PackedVector2Array()
		for run: PackedVector2Array in ed["plan"]["runs"]:
			for k in run.size() - 1:
				var n := maxi(1, ceili(run[k].distance_to(run[k + 1]) * 2.0))
				for i in n + 1:
					at.append(run[k].lerp(run[k + 1], float(i) / n))
		for g: Dictionary in ed["plan"]["gates"]:
			at.append(g["a"])
			at.append(g["b"])
		var ats := PackedFloat32Array()
		for p2 in at:
			ats.append(_ground(p2.x, p2.y, design))
		ed["at"] = at
		ed["ys"] = ats


# ------------------------------------------------------------------ the rule (the test's, with planted faults)

## Every breach of the dressing's rules in this design, as lines of text; empty when it holds.
static func audit(design: RegionDesign) -> Array:
	var out: Array = []
	var by_set := {}
	for st: Dictionary in design.sites:
		if st.has("dress"):
			var sid := String(st.get("settlement", ""))
			if not by_set.has(sid):
				by_set[sid] = []
			(by_set[sid] as Array).append(st)
	for rec: Dictionary in design.settlement_recs:
		var id := String(rec["id"])
		var sum: Dictionary = rec.get("dress", {})
		if sum.is_empty():
			out.append("%s: not dressed" % id)
			continue
		var boards := 0
		for st1: Dictionary in by_set.get(id, []):
			for p1: Dictionary in st1["dress"]["props"]:
				if String(p1["type"]) == "name_post":
					boards += 1
					if String(p1.get("label", "")) != String(rec.get("name", "")):
						out.append("%s: its board reads '%s', not its name '%s'" % [id, String(p1.get("label", "")), String(rec.get("name", ""))])
		if boards != 1:
			out.append("%s: %d name boards (one wanted)" % [id, boards])
		var things: Array = []           # [label, Rect2 (upright, round it), its front if it has one of its own, half sizes to that front]
		var per_plot := {}
		var laid0 := on_laid(design)
		for st2: Dictionary in by_set.get(id, []):
			for p: Dictionary in st2["dress"]["props"]:
				var h: Vector2 = p["half"]
				things.append(["%s at %s" % [String(p["type"]), str(p["pos"])], Rect2((p["pos"] as Vector2) - h, h * 2.0), p.get("dir", Vector2.ZERO), prop_half(data(), String(p["type"]))])
				if String(p["of"]) != "":
					per_plot[String(p["of"])] = int(per_plot.get(String(p["of"]), 0)) + 1
			for ch: Dictionary in st2["dress"]["chains"]:
				for cc: Vector2 in ch["cells"]:
					things.append(["%s cell at %s" % [String(ch["kind"]), str(cc)], Rect2(cc - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), Vector2.ZERO, Vector2.ZERO])
			for t: Array in st2["dress"]["trees"]:
				things.append(["%s at (%s, %s)" % [String(t[2]), str(t[0]), str(t[1])], Rect2(float(t[0]) - 0.4, float(t[1]) - 0.4, 0.8, 0.8), Vector2.ZERO, Vector2.ZERO])
		var keeps: Array = []               # [building id, Rect2]: the plot hook's keep_free, the house itself aside
		for pl: Dictionary in SettlementPlanner.plots_of(rec):
			var kf: Array = pl["keep_free"]
			for q in range(1, kf.size()):
				keeps.append([String(pl["id"]), kf[q]])
		var yard_cells := {}                # ring cell -> the building whose yard it closes
		for yd0: Dictionary in sum.get("yards", []):
			for yc: Vector2 in yd0["cells"]:
				yard_cells[yc] = String(yd0["building"])
		for fr0: Dictionary in sum.get("fronts", []):
			for run0: PackedVector2Array in fr0["runs"]:
				for fc: Vector2 in run0:
					yard_cells[fc] = String(fr0["building"])
		for th: Array in things:
			var rc: Rect2 = th[1]
			var mid := rc.get_center()
			for kp: Array in keeps:
				# A yard's own ring meets its own path at the gate: that is the gate, not a breach.
				if String(th[0]).contains(" cell at ") and yard_cells.get(mid, "") == String(kp[0]):
					continue
				if (kp[1] as Rect2).intersects(rc.grow(-0.05)):
					out.append("%s: %s stands in what the plot of %s keeps free" % [id, String(th[0]), String(kp[0])])
					break
			for sti in (rec["streets"] as Array).size():
				var stq: Dictionary = rec["streets"][sti]
				for pt: Vector2 in [mid, rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y)]:
					if SettlementPlanner.poly_dist(pt, stq["points"]) < float(stq["half_width"]):
						out.append("%s: %s stands on street %d" % [id, String(th[0]), sti])
						break
			for b: Dictionary in rec["buildings"]:
				var door: Vector2 = b["door"]
				var fdir := _facing(b)
				var stb: Dictionary = rec["streets"][int(b["street"])]
				var reach := maxf(SettlementPlanner.poly_dist(door, stb["points"]) - float(stb["half_width"]), 0.0)
				if rc.grow(0.75).has_point(door):
					out.append("%s: %s blocks the door of %s" % [id, String(th[0]), String(b["id"])])
				elif laid0 and (b.get("path", PackedVector2Array()) as PackedVector2Array).size() > 1:      # the path that is walked, not the bee's line to its street
					var walk: PackedVector2Array = b["path"]
					if range(1, walk.size()).any(func(q0: int) -> bool: return seg_hits(walk[q0 - 1], walk[q0], rc, 0.9)):
						out.append("%s: %s stands on the door path of %s" % [id, String(th[0]), String(b["id"])])
				elif seg_hits(door, door + fdir * reach, rc, 0.9):
					out.append("%s: %s stands on the door path of %s" % [id, String(th[0]), String(b["id"])])
				if (b["pos"] as Vector2).distance_to(mid) < 40.0 and in_house(b, rc, th[2], th[3], -0.5):
					out.append("%s: %s stands in the house %s" % [id, String(th[0]), String(b["id"])])
			for pc: Dictionary in rec.get("centre_pieces", []):
				if rc.grow(0.9).has_point(pc["pos"]):
					out.append("%s: %s stands on the %s" % [id, String(th[0]), String(pc["type"])])
		var gate_half := float((data().get("yard", {}) as Dictionary).get("gate_half_m", 1.0))
		var ringed := {}
		for yd: Dictionary in (sum.get("yards", []) as Array) + (sum.get("paddocks", []) as Array):
			var nm := String(yd.get("building", yd.get("rule", "")))
			ringed[nm] = true
			var cells: PackedVector2Array = yd["cells"]
			if bool(yd.get("line", false)):          # the back yard of a house at an angle (_back_yard): one unbroken run
				for ql in range(1, cells.size()):
					if cells[ql].distance_to(cells[ql - 1]) > 0.75:
						out.append("%s: the ring of %s is not closed" % [id, nm])
						break
				continue
			var all := ring_cells(yd["rect"])
			var gate: Vector2 = yd["gate"]
			var gap := 0
			for cc2 in all:
				if cc2.distance_to(gate) <= gate_half:
					gap += 1
			var closed := cells.size() >= 4 and cells.size() + gap >= all.size()
			for q in range(1, cells.size()):
				if cells[q].distance_to(cells[q - 1]) > 0.51:
					closed = false
			if cells.size() >= 2 and (cells[0].distance_to(gate) > gate_half + 0.51 or cells[cells.size() - 1].distance_to(gate) > gate_half + 0.51):
				closed = false
			if not closed:
				out.append("%s: the ring of %s is not closed" % [id, nm])
		for fr1: Dictionary in sum.get("fronts", []):
			# A front fence: unbroken runs, and its gate where the door path crosses (no run within the gate's half).
			for run1: PackedVector2Array in fr1["runs"]:
				for q1 in range(1, run1.size()):
					if run1[q1].distance_to(run1[q1 - 1]) > 0.51:
						out.append("%s: the front fence of %s is broken" % [id, String(fr1["building"])])
						break
				for c1: Vector2 in run1:
					if c1.distance_to(fr1["gate"]) < gate_half:
						out.append("%s: the front fence of %s has no gate" % [id, String(fr1["building"])])
						break
		if not fences_before(design):
			out.append_array(free_ends(rec, by_set.get(id, [])))
		out.append_array(LeafDrifts.faults(rec, _dry.bind(design)))
		for q9: Dictionary in rec.get("quarters", []):
			var pl9: Dictionary = q9.get("line", {})
			if not pl9.is_empty():
				out.append_array((pl9["faults"] as Array).map(func(f9: String) -> String: return "%s: %s" % [id, f9]))
				out.append_array(QuarterEdge.crossed("%s %s" % [id, q9["id"]], pl9, _space_of(rec, q9)))
				out.append_array(QuarterEdge.leaks(q9, pl9, rec["buildings"], _ground.bind(design), _dry.bind(design)))
		for b2: Dictionary in rec["buildings"]:
			if String(b2["role"]) == "landmark":
				continue
			var n := int(per_plot.get(String(b2["id"]), 0)) + (2 if ringed.has(String(b2["id"])) else 0)
			if n < 1:                      # one thing by the wall, or a yard: a bare corner is better than a loose barrel
				out.append("%s: the plot of %s is bare (%d pieces)" % [id, String(b2["id"]), n])
			# A rider ties up at a rail, or the inn keeps its horses in a ring beside it (the animals' plan).
			var paddock := bool(sum.get("inn_pen", false))
			if String(b2["role"]) == "inn" and int(sum.get("rails", 0)) < 1 and not paddock:
				out.append("%s: the inn %s has no hitching rail" % [id, String(b2["id"])])
		if (sum.get("entrance", Vector2.INF) as Vector2) == Vector2.INF:
			out.append("%s: no name board at the road" % id)
	return out


## The ends of a settlement's fences, hedges and walls that stand in the open: no gate's width from another end, nor from a house.
static func free_ends(rec: Dictionary, sites: Array) -> Array:
	var ends := PackedVector2Array()
	var of: Array[String] = []
	for st: Dictionary in sites:
		for ch: Dictionary in st["dress"]["chains"]:
			var cells: PackedVector2Array = ch["cells"]
			for p: Vector2 in [cells[0], cells[cells.size() - 1]]:
				ends.append(p)
				of.append(String(ch["kind"]))
	var out: Array = []
	for q in ends.size():
		var held := false
		for q2 in ends.size():
			held = held or (q2 != q and ends[q2].distance_to(ends[q]) <= GATE_MOST_M)
		for b: Dictionary in rec["buildings"]:
			if held:
				break
			if (b["pos"] as Vector2).distance_to(ends[q]) < 40.0:
				var d := ends[q] - (b["pos"] as Vector2)
				var h := SettlementPlanner.own_half(b)
				var u := Vector2(absf(d.dot(SettlementPlanner.in_world(b, Vector2(1, 0)))) - h.x, absf(d.dot(_facing(b))) - h.y)
				held = u.max(Vector2.ZERO).length() <= BY_HOUSE_M
		if not held:
			out.append("%s: a %s ends in the open at %s" % [String(rec["id"]), of[q], str(ends[q])])
	return out


## SHA-256 prefix of the whole dressing (sites' shares and records' summaries).
static func digest(design: RegionDesign) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	for st: Dictionary in design.sites:
		if st.has("dress"):
			c.update(var_to_bytes(st["dress"]))
	for rec: Dictionary in design.settlement_recs:
		c.update(var_to_bytes(rec.get("dress", {})))
	return c.finish().hex_encode().substr(0, 16)


# ------------------------------------------------------------------ the build (a block's worker) and the flora

static func _prefab(sites: Object, craft: Craft, type: String, sd: int, drawn := true) -> Dictionary:
	if not DressProps.has(type):
		# RegionSites holds a prop's surfaces, not its mesh: they come with it, under "arrays".
		var part := {"id": "dress", "kind": "prop", "type": type, "seed": sd}
		if not drawn or not sites.has_method(&"prop_surfaces"):
			return sites.call(&"prefab", part)
		var got: Dictionary = sites.call(&"prop_surfaces", part)
		var with: Dictionary = (got["pf"] as Dictionary).duplicate()
		with["arrays"] = got["arrays"]
		return with
	var key := "%s|%d" % [type, sd]
	_mutex.lock()
	var pf: Dictionary = _prefabs.get(key, {})
	if not pf.is_empty():
		_prefabs.erase(key)                      # used now: to the end of the line
		_prefabs[key] = pf
	_mutex.unlock()
	if pf.is_empty():
		craft.surfaces_only = true               # merged into its town, never drawn by itself: arrays, no mesh to be read back
		pf = DressProps.build(craft, type, sd)
		pf["arrays"] = pf["surfaces"]
		pf.erase("surfaces")
		pf["weighs"] = _bytes(pf)
		_mutex.lock()
		_prefabs[key] = pf
		var all := 0
		for one: Dictionary in _prefabs.values():
			all += int(one["weighs"])
		for old: String in _prefabs.keys():
			if all <= KEEP_BYTES or old == key:
				break
			all -= int(_prefabs[old]["weighs"])
			_prefabs.erase(old)
		_mutex.unlock()
	return pf


## The bytes of the arrays in `v`. Workers run this side by side: only typed values are compared and counted, and no `match`
## with names, whose first run by two threads at once can end the game (tools/op_lint).
static func _bytes(v: Variant) -> int:
	var t: int = typeof(v)
	var n: int = 0
	if t == TYPE_ARRAY:
		var a: Array = v
		for x: Variant in a:
			n += _bytes(x)
		n += a.size() * 24
	elif t == TYPE_DICTIONARY:
		var d: Dictionary = v
		for k: Variant in d:
			n += 48 + _bytes(d[k])
	elif t == TYPE_PACKED_BYTE_ARRAY:
		n = (v as PackedByteArray).size()
	elif t == TYPE_PACKED_INT32_ARRAY:
		n = (v as PackedInt32Array).size() * 4
	elif t == TYPE_PACKED_FLOAT32_ARRAY:
		n = (v as PackedFloat32Array).size() * 4
	elif t == TYPE_PACKED_VECTOR2_ARRAY:
		n = (v as PackedVector2Array).size() * 8
	elif t == TYPE_PACKED_FLOAT64_ARRAY:
		n = (v as PackedFloat64Array).size() * 8
	elif t == TYPE_PACKED_INT64_ARRAY:
		n = (v as PackedInt64Array).size() * 8
	elif t == TYPE_PACKED_VECTOR3_ARRAY:
		n = (v as PackedVector3Array).size() * 12
	elif t == TYPE_PACKED_VECTOR4_ARRAY:
		n = (v as PackedVector4Array).size() * 16
	elif t == TYPE_PACKED_COLOR_ARRAY:
		n = (v as PackedColorArray).size() * 16
	return n


## A site's share, into `batch` (which RegionSites.build has already given the site's own small props): the dress
## props and the rings' pieces, then ONE mesh for all of it, the chimneys' smoke as one set, and the lights.
## The settlement's name on both faces of its board at the road (DressProps._name_post: the board is 1.4 m wide, its
## faces 0.13 m either side of the post line, its middle 2.2 m up), in the codex's title letter (UiArt.FONT_TITLE),
## painted: dark on the pale boards, cream with a dark edge on the dark one. Lit by the scene, so it is dark at night.
static func _board_names(node: Node3D, xf: Transform3D, name: String, sd: int) -> void:
	var font: Font = _BOARD_FONT
	var size := 96
	var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var px := minf(0.0034, 1.25 / maxf(w, 1.0))
	var dark_board := (sd - 3) % 3 == 2
	for side: int in [1, -1]:
		var lb := Label3D.new()
		lb.name = "BoardName"
		lb.text = name
		lb.font = font
		lb.font_size = size
		lb.pixel_size = px
		lb.double_sided = false
		lb.shaded = true
		lb.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		lb.modulate = Color(0.93, 0.86, 0.7) if dark_board else Color(0.17, 0.11, 0.07)
		lb.outline_size = 8 if dark_board else 0
		lb.outline_modulate = Color(0.1, 0.07, 0.05)
		var local := Transform3D(Basis(Vector3.UP, 0.0 if side == 1 else PI), Vector3(0.0, 2.19, 0.14 * float(side)))
		lb.transform = xf * local
		lb.visibility_range_end = 60.0
		node.add_child(lb)


static func build(st: Dictionary, sites: Object, node: Node3D, faces: PackedVector3Array, visuals: bool, mat: Material, glow_mat: Material,
		craft: Craft, batch: Kit.Batch, chimneys: PackedVector3Array, ups: Variant = null) -> PackedVector3Array:
	var d: Dictionary = st["dress"]
	var hung := Kit.Batch.new()              # cloud WE: the washing, a mesh of its own: it is taken in from the rain (HamletSky)
	for p: Dictionary in d["props"]:
		var pf := _prefab(sites, craft, String(p["type"]), Craft.kit_seed(int(p["kit"]), int(p["seed"])) if p.has("kit") else int(p["seed"]), visuals)
		if pf.is_empty():
			continue
		var xf := RegionSites.part_xf(p)
		var cf: PackedVector3Array = pf.get("col", PackedVector3Array())
		if not cf.is_empty():
			faces.append_array(xf * cf)
		if not visuals or not pf.has("arrays"):
			continue
		for sa: Array in pf["arrays"]:
			if String(p["type"]) == HamletSky.LINE and not bool(sa[1]):
				var line := HamletSky.split_washing(sa[0] as Array)
				batch.add_arrays(line[0] as Array, xf)
				if not (line[1] as Array).is_empty():
					hung.add_arrays(line[1] as Array, xf)
				continue
			batch.add_arrays(sa[0] as Array, xf, bool(sa[1]))
		if String(p.get("label", "")) != "":
			_board_names(node, xf, String(p["label"]), int(p["seed"]))
		for l: Dictionary in pf.get("lights", []):
			var ol := OmniLight3D.new()
			ol.light_color = l["color"]
			ol.light_energy = float(l["energy"])
			ol.omni_range = float(l["range"])
			ol.shadow_enabled = false
			ol.distance_fade_enabled = true
			ol.distance_fade_begin = VoxelOverworld.LIGHT_FADE_M
			ol.distance_fade_length = 10.0
			ol.position = xf * (l["pos"] as Vector3)
			ol.add_to_group(VoxelOverworld.WINDOW_LIGHTS)   # first look r10: reaches further at night
			node.add_child(ol)
	for ch: Dictionary in d["chains"]:
		var cells: PackedVector2Array = ch["cells"]
		var ys: PackedFloat32Array = ch["ys"]
		var kind := String(ch["kind"])
		if (kind == "fence" or kind == "wattle") and RegionSwitch.rails():
			var foot := func(x: float, z: float) -> float:
				var near := INF
				var y0 := 0.0
				for q0 in cells.size():
					var d0 := cells[q0].distance_squared_to(Vector2(x, z))
					if d0 < near:
						near = d0
						y0 = ys[q0]
				return y0
			var laid := PostRail.lay(PostRail.line_of(cells), foot)
			if kind == "fence":
				PostRail.draw(laid, craft, batch if visuals else null)
				PostRail.solid(laid, faces)
				continue
			for pt: Transform3D in PostRail.panels(laid):      # the dressing's own hurdles (DressProps.wattle)
				if visuals:
					var hw := int(VoxelOverworld._h2(int(floor(pt.origin.x * 2.0)), int(floor(pt.origin.z * 2.0)), int(ch["seed"]) + 77) * 1000.0)
					batch.add_arrays(DressProps.wattle(craft, hw % 3), pt)
			PostRail.solid(laid, faces, Vector3.ZERO, 1.1)
			continue
		var chain: Array[Vector2i] = []
		for w: Vector2 in cells:
			chain.append(Vector2i(int(floor(w.x * 2.0)), int(floor(w.y * 2.0))))
		for q in chain.size():
			var c2 := chain[q]
			var ends := q == 0 or q == chain.size() - 1
			var hsh := int(VoxelOverworld._h2(c2.x, c2.y, int(ch["seed"]) + 77) * 1000.0)
			var pick: Array = []
			if kind == "wattle":                     # (before the rails: hurdle by hurdle, turned along the run)
				var nb := chain[q + 1] if q + 1 < chain.size() else (chain[q - 1] if q > 0 else c2)
				pick = [DressProps.wattle(craft, hsh % 3), 0 if nb.y == c2.y else 1, 1.1]
			elif ends and kind != "wall":
				pick = [craft.boundary_piece("rail_post" if RegionSwitch.rails() else "fence_post", 0), 0, 0.9]
			else:
				pick = VoxelOverworld.boundary_pick(craft, kind, chain, q, hsh)
			if pick.is_empty():
				continue
			var y := float(ys[q])
			if visuals:
				batch.add_arrays(pick[0], Transform3D(Basis(Vector3.UP, float(int(pick[1])) * PI * 0.5), Vector3(cells[q].x, y, cells[q].y)))
			VoxelOverworld._box_faces(faces, Vector3(cells[q].x - 0.25, y - 0.25, cells[q].y - 0.25), Vector3(cells[q].x + 0.25, y + float(pick[2]), cells[q].y + 0.25))
	for ed: Dictionary in d.get("edges", []):
		var at: PackedVector2Array = ed["at"]
		var ats: PackedFloat32Array = ed["ys"]
		var under := func(x: float, z: float) -> float:
			var best := 0
			for q3 in at.size():
				if at[q3].distance_squared_to(Vector2(x, z)) < at[best].distance_squared_to(Vector2(x, z)):
					best = q3
			return ats[best]
		QuarterEdge.build(ed["plan"], under, craft, batch if visuals else null, faces, Vector3.ZERO, int(ed["seed"]))
	if not visuals:
		return faces
	if not batch.is_empty():
		var mi := MeshInstance3D.new()
		mi.name = "Dress"
		RegionPager.pend_mesh(mi, RegionPager.batch_surfaces(batch, mat, glow_mat), ups)      # in the pager's upload budget
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = RANGE_M
		mi.visibility_range_end_margin = 10.0
		node.add_child(mi)
	if not hung.is_empty():
		var wmi := MeshInstance3D.new()
		wmi.name = HamletSky.WASHING
		RegionPager.pend_mesh(wmi, RegionPager.batch_surfaces(hung, mat, glow_mat), ups)
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wmi.visibility_range_end = RANGE_M
		wmi.visibility_range_end_margin = 10.0
		node.add_child(wmi)
	var smoking := PackedVector3Array()
	for q2 in chimneys.size():
		if VoxelOverworld._h2(int(chimneys[q2].x * 4.0), int(chimneys[q2].z * 4.0), int(st["seed"]) + 5) < float(d.get("smoke_p", 0.75)):
			smoking.append(chimneys[q2])
	if not smoking.is_empty():
		node.add_child(_smoke(smoking))
	return faces


## VoxelOverworld._build_smoke's set for these chimneys (one MultiMesh, one draw, no shadows).
static func _smoke(chimneys: PackedVector3Array) -> MultiMeshInstance3D:
	const PUFFS := 26
	var quad := QuadMesh.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://world/grammar/voxel_smoke.gdshader")
	quad.material = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = chimneys.size() * PUFFS
	var centre := Vector3.ZERO
	for c: Vector3 in chimneys:
		centre += c
	centre /= float(chimneys.size())
	for ci in chimneys.size():
		for k in PUFFS:
			var i := ci * PUFFS + k
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, chimneys[ci] - centre))
			mm.set_instance_custom_data(i, Color(float(k) / float(PUFFS) + VoxelOverworld._h2(ci, k, 5) * 0.03, 0.8 + 0.4 * VoxelOverworld._h2(ci, k, 9), VoxelOverworld._h2(ci, k, 13), VoxelOverworld._h2(k, ci, 17)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "DressSmoke"
	mmi.visibility_range_end = RANGE_M
	mmi.multimesh = mm
	mmi.position = centre
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-40, -4, -40), Vector3(80, 40, 80))
	return mmi


## The dress trees and shrubs inside `r`, into a block's flora buckets as its own scatter writes them (the pager
## calls this after VoxelOverworld.scatter_flora, for a block and for its far-tree quad alike).
static func add_trees(sites: Array, gen: VoxelOverworld, buckets: Dictionary, r: Rect2) -> void:
	for st: Dictionary in sites:
		if not st.has("dress"):
			continue
		for t: Array in st["dress"]["trees"]:
			var x := float(t[0])
			var z := float(t[1])
			if not r.has_point(Vector2(x, z)):
				continue
			var vname := String(t[2])
			var is_tree := vname in Bank.TREES
			var hr: Vector2 = gen.field.height_range(x, z, 0.7, 0.7)
			if hr.y - hr.x > 0.55:
				continue
			var xf: Transform3D = gen._xf(x, z, int(t[3]))
			var foot: Vector2 = gen.field.surface_range(x, z, 0.35, 0.35)
			xf.origin.y = foot.x - (0.0 if foot.x == foot.y else 0.06)
			if is_instance_valid(gen.page_flora):
				vname = String(gen.page_flora.call(&"kept_tree", vname, is_tree, x, z, foot.x))
				if vname == "":
					continue
			if is_tree:
				xf.basis = xf.basis.scaled(Vector3.ONE * Bank.TREE_SCALE)
			var key := "%d|%d|%s" % [int((x + 256.0) / VoxelOverworld.REGION_M), int((z + 256.0) / VoxelOverworld.REGION_M), vname]
			if not buckets.has(key):
				buckets[key] = []
			(buckets[key] as Array).append(xf)
