extends RefCounted
## Where a rider can take his horse down from a road and not get her up to one again. Every metre of a rectangle is a square, and from
## each she goes to its eight neighbours when HorseBody._blocked_along lets her, asked every half metre of the way as a ridden horse asks
## it: she wades, swims where she would, and near water scrambles up a ledge. Where she was last wet goes with her (the nearest such
## place to a square is kept, so a square is looked at again when she can come to it from nearer water); so does the ledge she last went down.

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const DRY := Vector2i(1 << 20, 1 << 20)
const ON_ROAD := -0.9                 # so far inside the road's edge a square counts as road

var vw: Object                       # ValleyWorld
var hb: HorseBody
var road := {}                       # squares of road she has room to stand on
var fwd := {}                        # square -> where she was last wet when she comes there
var down := {}                       # square -> where she last went down a ledge she cannot walk up, when she comes there
var traps: Array[Vector2i] = []
var why := {}                        # [square, direction] -> why she would not
var asked := 0
var way_out: Array = []              # where she was turned on the way `rides_out` found, last the square she came home to
var home := {}                       # squares she comes back to a road from
var came := {}                       # square -> the square she first came to it from
var stuck := ""                      # what `rides_back` met


func _init(world: Object, probe: HorseBody) -> void:
	vw = world
	hb = probe
	hb.set_physics_process(false)
	hb.mode = &"ridden"


## A road square with room for her body on it: the edge of a bridge's deck lies in its parapet's stone.
func _stands(c: Vector2i) -> bool:
	var p := Vector3(c.x, vw.ground_y_at(c.x, c.y), c.y)
	for yaw: float in [0.0, PI * 0.25, PI * 0.5, PI * 0.75]:
		if not hb.refuses_at(p, yaw, true):
			return true
	return false


## From c along d to the next square: &"" or why not; hb._wet_at goes in as `wet` and comes out as it is then.
func _way(c: Vector2i, d: Vector2i, wet: Vector2i, fell := DRY) -> StringName:
	var dir := Vector3(d.x, 0.0, d.y).normalized()
	var n := ceili(Vector2(d).length() / 0.5)
	hb._wet_at = Vector2.INF if wet == DRY else Vector2(wet)
	hb._down_at = Vector2.INF if fell == DRY else Vector2(fell)
	for k in n:
		var p := Vector3(c.x + d.x * float(k) / n, 0.0, c.y + d.y * float(k) / n)
		p.y = hb.foot_y(p.x, p.z)
		asked += 1
		var r := hb._blocked_along(dir, 1.0, p)
		if r != &"":
			return r
		if hb._ledge:
			hb._down_at = Vector2(p.x, p.z)
	return &""


## Fills `road`, `fwd`, `home` and `traps` for the squares of `area`. With `open` she is out of a trap as well when she can leave the
## area over its edge.
func look(area: Rect2i, open := false) -> void:
	road.clear()
	fwd.clear()
	down.clear()
	traps.clear()
	why.clear()
	home.clear()
	came.clear()
	for z in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if vw.road_edge_at(x, z) < ON_ROAD and _stands(Vector2i(x, z)):
				road[Vector2i(x, z)] = true
	var back := {}                    # square -> the squares it is come to from
	var q: Array[Vector2i] = []
	for c: Vector2i in road.keys():
		fwd[c] = DRY
		down[c] = DRY
		q.append(c)
	var at := 0
	while at < q.size():
		var c := q[at]
		at += 1
		var wet: Vector2i = fwd[c]
		var fell: Vector2i = down[c]
		for d in DIRS:
			var e := c + d
			if not area.has_point(e):
				if open and not home.has(c) and _way(c, d, wet, fell) == &"":
					home[c] = true
				continue
			var r := _way(c, d, wet, fell)
			if r != &"":
				why[[c, d]] = r
				continue
			why.erase([c, d])
			var w := DRY if not hb._wet_at.is_finite() else Vector2i(hb._wet_at.round())
			if w != DRY and w.distance_to(e) > HorseBody.SCRAMBLE_M:
				w = DRY
			if not back.has(e):
				back[e] = {}
			back[e][c] = true
			var f := DRY if not hb._down_at.is_finite() else Vector2i(hb._down_at.round())
			if f != DRY and f.distance_to(e) > HorseBody.SCRAMBLE_M:
				f = DRY
			var new := not fwd.has(e)
			if new:
				came[e] = c
			if new or _nearer(w, fwd[e], e):
				fwd[e] = w
				if not new:
					q.append(e)
			if new or _nearer(f, down[e], e):
				down[e] = f
				q.append(e)
	var r2: Array[Vector2i] = []
	r2.assign(home.keys())
	for c: Vector2i in road:
		home[c] = true
		r2.append(c)
	at = 0
	while at < r2.size():
		for b: Vector2i in back.get(r2[at], {}):
			if not home.has(b):
				home[b] = true
				r2.append(b)
		at += 1
	for c: Vector2i in fwd:
		if not home.has(c):
			traps.append(c)


static func _nearer(a: Vector2i, b: Vector2i, to: Vector2i) -> bool:
	return a != DRY and (b == DRY or a.distance_to(to) < b.distance_to(to) - 0.5)


## The traps in one piece each: [squares], the largest first.
func pieces() -> Array[Array]:
	var left := {}
	for c in traps:
		left[c] = true
	var out: Array[Array] = []
	for c in traps:
		if not left.has(c):
			continue
		left.erase(c)
		var one: Array = [c]
		var i := 0
		while i < one.size():
			for d in DIRS:
				if left.has(one[i] + d):
					left.erase(one[i] + d)
					one.append(one[i] + d)
			i += 1
		out.append(one)
	out.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	return out


## A rider's own try from `c`: the stick at `to` for `most` seconds, by her own step. True when she comes within a metre and a half.
func ride(c: Vector2, to: Vector2, most := 12.0, wet := Vector2.INF) -> bool:
	hb.place(Vector3(c.x, 0.0, c.y), atan2(to.x - c.x, to.y - c.y))
	hb.mode = &"ridden"
	hb._wet_at = wet
	hb._down_at = Vector2.INF
	for k in int(most * 30.0):
		var go := to - Vector2(hb.global_position.x, hb.global_position.z)
		if go.length() < 1.5:
			return true
		hb._step(Vector3(go.x, 0.0, go.y), false, false, 1.0 / 30.0, true, true)
	return false


## The search's eight headings are stricter than a rider: between walls she needs the one in between. From `one` (a piece of `pieces`)
## her real body is ridden on sixteen headings, three seconds each, forward and reined back, and on from wherever that took her, until she stands on a square with
## a way home. True when she comes out.
func rides_out(one: Array, most := 60) -> bool:
	var seen := {}
	var q: Array[Vector3] = []
	var wets: Array[Vector2] = []
	var fells: Array[Vector2] = []
	var by: Array[int] = []              # from which of them she came there
	way_out.clear()
	for c: Vector2i in one.slice(0, 6):
		q.append(Vector3(c.x, 0.0, c.y))
		wets.append(Vector2.INF)
		fells.append(Vector2.INF if down.get(c, DRY) == DRY else Vector2(down[c]))
		by.append(-1)
	var at := 0
	while at < q.size() and at < most:
		var from := q[at]
		var wet := wets[at]
		var fell := fells[at]
		at += 1
		for k in 32:                                            # sixteen forward, and sixteen reined back: she came in forward
			var way := Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0))
			var back := k >= 16
			hb.place(from, atan2(way.x, way.z))
			hb.mode = &"ridden"
			hb._wet_at = wet
			hb._down_at = fell
			for t in 90:
				hb._step(-way if back else way, false, false, 1.0 / 30.0, true, not back)
				var p := Vector2(hb.global_position.x, hb.global_position.z)
				if home.has(Vector2i(p.round())) and p.distance_to(p.round()) < 0.3:
					way_out.append(Vector2i(p.round()))
					var b := at - 1
					while b >= 0:
						way_out.push_front(q[b].snappedf(0.1))
						b = by[b]
					return true
			var end := Vector2i((Vector2(hb.global_position.x, hb.global_position.z) * 2.0).round())
			if not seen.has(end):
				seen[end] = true
				q.append(hb.global_position)
				wets.append(hb._wet_at)
				fells.append(hb._down_at)
				by.append(at - 1)
	return false


## Into `one` (a piece of `pieces`) by the way the search came, from the last square with a way home on it, and back out by that way: her
## real body, the stick held first toward the next square and then back along where she came. True when she stands on a square with a way home again.
func rides_back(one: Array) -> bool:
	var way: Array[Vector2] = [Vector2(one[0])]
	var c: Vector2i = one[0]
	while came.has(c) and way.size() < 40:
		c = came[c]
		way.push_front(Vector2(c))
		if home.has(c):
			break
	if not home.has(c):
		stuck = "no way in from a square with a way home"
		return false
	hb.place(Vector3(c.x, 0.0, c.y), atan2(way[1].x - way[0].x, way[1].y - way[0].y))
	hb.mode = &"ridden"
	hb._wet_at = Vector2.INF
	hb._down_at = Vector2.INF
	for k in range(1, way.size()):
		var there := false
		for t in 150:
			var go := way[k] - Vector2(hb.global_position.x, hb.global_position.z)
			if go.length() < 0.35:
				there = true
				break
			hb._step(Vector3(go.x, 0.0, go.y), false, true, 1.0 / 30.0, true, true)
		if not there:
			stuck = "her body does not come in past %s: %s" % [hb.global_position.snappedf(0.1), hb.refusal]
			if k == way.size() - 1 or hb._trail.size() < 2:
				break
	for t in 900:
		var here := Vector2(hb.global_position.x, hb.global_position.z)
		if here.distance_to(way[0]) < 0.5:
			return true
		var to := way[0]
		for i in range(hb._trail.size() - 1, -1, -1):
			if hb._trail[i].distance_to(here) >= 0.3:
				to = hb._trail[i]
				break
		hb._step(Vector3(to.x - here.x, 0.0, to.y - here.y), false, true, 1.0 / 30.0, true, false)
	stuck += " she stands at %s, back refused: %s" % [hb.global_position.snappedf(0.1), hb.refusal]
	return false
