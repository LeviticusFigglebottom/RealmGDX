class_name SiteLayouts
extends RefCounted
## One level of a site dungeon: its rooms and connections, laid out by the kind's layout style
## (data/dungeons/site_rules.json `styles`). Every style works on a coarse cell grid (pitch from the kind) so rooms
## never overlap and corridors stay in the rock between their own two rooms, but each style decides the topology,
## sizes, shapes, floor tiers and connection kinds its own way, so a barrow, a mine and a sewer differ in structure,
## not only in dressing. Pure data, abstract ids only (the kind's purposes are filled in by SiteDungeonPlanner).
##
## Output (level-local voxels): {size, rooms {id: Room}, edges [Edge], entry, exit_down, boss, cols, rows, pitch}
## in the shape of docs/slice/site-dungeons/PLAN_FORMAT.md. Determinism: SiteRng only.

const STAIR_RUN := 36            # 16 voxels of rise = 4 risers x going 6 = 24, plus a 6-voxel landing at each end
const MIN_W := 20                # corridor clear width floor (SCALE D1 doors >= 12; capsule 9 + margin)


## Lays out one level. `ctx`: {style, level, n, kind (Dictionary), geo (Dictionary), first, last, rng (SiteRng),
## loop_ratio, prefix}.
static func build(ctx: Dictionary) -> Dictionary:
	var L := Lay.new(ctx)
	match String(ctx.style):
		"axial": _axial(L)
		"lattice": _lattice(L)
		"organic": _organic(L)
		"drift": _drift(L)
		"compound": _compound(L)
		"concentric": _concentric(L)
		"great_halls": _great_halls(L)
		"stack": _stack(L)
		"channel_grid": _channel_grid(L)
		"burrow": _burrow(L)
		"terraced": _terraced(L)
		"den": _den(L)
		_: _organic(L)
	return L.finish()


# ------------------------------------------------------------------------------------------------ the grid builder

class Lay extends RefCounted:
	var ctx: Dictionary
	var K: Dictionary
	var R: SiteRng
	var prefix := "L0"
	var pitch := 80
	var margin := 12
	var cols := 3
	var rows := 3
	var rooms: Array = []                 # [{id, block: Rect2i, role, floor_y, shape, half?: Vector2i, tags}]
	var by_id := {}
	var cell := {}                        # Vector2i -> room id
	var edges: Array = []                 # [{a, b, loop, kind, w, h}]
	var entry := ""
	var exit_down := ""
	var boss := ""
	var jitter_perp := 0.0                # share of the free space a room may drift across its connections
	var jitter_along := 0.0
	var floors: Array = [24]
	var ceil_rng: Array = [44, 56]
	var half_rng: Array = [16, 24]
	var w_rng: Array = [20, 24]
	var corridor_h := 40
	var min_gap := 28
	var size_y := 128

	func _init(c: Dictionary) -> void:
		ctx = c
		K = c.kind
		R = c.rng
		prefix = "L%d" % int(c.level)
		pitch = int(K.get("pitch", 80))
		var geo: Dictionary = c.get("geo", {})
		margin = int(geo.get("margin", 12))
		size_y = int(geo.get("level_height", 128))
		floors = (K.get("floors", [24]) as Array).duplicate()
		ceil_rng = K.get("ceil", [44, 56])
		half_rng = K.get("room_half", [16, 24])
		w_rng = K.get("corridor_w", [20, 24])
		corridor_h = int(K.get("corridor_h", 40))
		min_gap = int(w_rng[1]) + 8

	func n() -> int:
		return int(ctx.n)

	func grid(c: int, r: int) -> void:
		cols = maxi(c, 1)
		rows = maxi(r, 1)

	func in_grid(c: Vector2i) -> bool:
		return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows

	func is_free(c: Vector2i) -> bool:
		return in_grid(c) and not cell.has(c)

	func block_free(b: Rect2i) -> bool:
		for y in range(b.position.y, b.end.y):
			for x in range(b.position.x, b.end.x):
				if not is_free(Vector2i(x, y)):
					return false
		return true

	## Adds a room on `block` (cells). Returns its id.
	func add(block: Rect2i, role: String, floor_y := -1) -> String:
		var id := "%sR%02d" % [prefix, rooms.size()]
		var r := {id = id, block = block, role = role, floor_y = floor_y if floor_y >= 0 else int(floors[0]), shape = "", tags = [], features = []}
		rooms.append(r)
		by_id[id] = r
		for y in range(block.position.y, block.end.y):
			for x in range(block.position.x, block.end.x):
				cell[Vector2i(x, y)] = id
		return id

	func add1(c: Vector2i, role: String, floor_y := -1) -> String:
		return add(Rect2i(c, Vector2i.ONE), role, floor_y)

	func room(id: String) -> Dictionary:
		return by_id[id]

	func has_edge(a: String, b: String) -> bool:
		for e: Dictionary in edges:
			if (e.a == a and e.b == b) or (e.a == b and e.b == a):
				return true
		return false

	func link(a: String, b: String, loop := false, kind := "open") -> Dictionary:
		if a == b or has_edge(a, b):
			return {}
		var e := {a = a, b = b, loop = loop, kind = kind}
		edges.append(e)
		return e

	## Room ids whose blocks share a side with `id`'s block, sorted.
	func neighbours(id: String) -> Array:
		var r: Dictionary = by_id[id]
		var b: Rect2i = r.block
		var out := {}
		for x in range(b.position.x, b.end.x):
			for c: Vector2i in [Vector2i(x, b.position.y - 1), Vector2i(x, b.end.y)]:
				if cell.has(c) and cell[c] != id:
					out[cell[c]] = true
		for y in range(b.position.y, b.end.y):
			for c: Vector2i in [Vector2i(b.position.x - 1, y), Vector2i(b.end.x, y)]:
				if cell.has(c) and cell[c] != id:
					out[cell[c]] = true
		var ks := out.keys()
		ks.sort()
		return ks

	## Free cells next to `id`'s block, sorted.
	func free_around(id: String) -> Array:
		var b: Rect2i = (by_id[id] as Dictionary).block
		var out := {}
		for x in range(b.position.x, b.end.x):
			for c: Vector2i in [Vector2i(x, b.position.y - 1), Vector2i(x, b.end.y)]:
				if is_free(c):
					out[c] = true
		for y in range(b.position.y, b.end.y):
			for c: Vector2i in [Vector2i(b.position.x - 1, y), Vector2i(b.end.x, y)]:
				if is_free(c):
					out[c] = true
		var ks := out.keys()
		ks.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y or (p.y == q.y and p.x < q.x))
		return ks

	## A spanning tree over block adjacency from `start` (dfs = long winding paths, else breadth-first bushy).
	func tree(start: String, dfs: bool) -> void:
		var seen := {start: true}
		var frontier: Array = [start]
		while not frontier.is_empty():
			var cur: String = frontier[frontier.size() - 1] if dfs else frontier[0]
			var options: Array = []
			for nb: String in neighbours(cur):
				if not seen.has(nb):
					options.append(nb)
			if options.is_empty():
				if dfs:
					frontier.pop_back()
				else:
					frontier.pop_front()
				continue
			var nxt: String = R.pick(options)
			seen[nxt] = true
			link(cur, nxt)
			frontier.append(nxt)
			if not dfs:
				# breadth-first: link every free neighbour of cur before moving on
				for nb: String in options:
					if not seen.has(nb):
						seen[nb] = true
						link(cur, nb)
						frontier.append(nb)

	## Adds non-tree adjacencies as loops, each with chance `p`, never touching `avoid` rooms.
	func loops(p: float, avoid: Array = []) -> void:
		var ids: Array = by_id.keys()
		ids.sort()
		for a: String in ids:
			if avoid.has(a):
				continue
			for b: String in neighbours(a):
				if b <= a or avoid.has(b) or has_edge(a, b):
					continue
				if R.chance(p):
					link(a, b, true)

	func degree(id: String) -> int:
		var d := 0
		for e: Dictionary in edges:
			if e.a == id or e.b == id:
				d += 1
		return d

	## Rooms by graph distance from `from` over the edges so far (unreached = absent).
	func dist_from(from: String) -> Dictionary:
		var d := {from: 0}
		var q: Array = [from]
		while not q.is_empty():
			var cur: String = q.pop_front()
			for e: Dictionary in edges:
				var o := ""
				if e.a == cur:
					o = e.b
				elif e.b == cur:
					o = e.a
				if o != "" and not d.has(o):
					d[o] = int(d[cur]) + 1
					q.append(o)
		return d

	func farthest(from: String, pred: Callable = Callable()) -> String:
		var d := dist_from(from)
		var best := from
		var bd := -1
		var ks: Array = d.keys()
		ks.sort()
		for id: String in ks:
			if pred.is_valid() and not pred.call(id):
				continue
			if int(d[id]) > bd:
				bd = int(d[id])
				best = id
		return best

	## Random growth of `count` occupied single cells from `start` (organic footprints). Returns the room ids.
	func grow(start_id: String, count: int, role: String, merge_p := 0.0) -> Array:
		var made: Array = [start_id]
		var guard := 0
		while made.size() < count and guard < count * 40:
			guard += 1
			var base: String = R.pick(made)
			var fr := free_around(base)
			if fr.is_empty():
				continue
			var c: Vector2i = R.pick(fr)
			var blk := Rect2i(c, Vector2i.ONE)
			if merge_p > 0.0 and R.chance(merge_p):
				# a great chamber: 2x2 when the rock allows (a third of the time), else 2x1
				var b4 := Rect2i(c - Vector2i(R.i(0, 1), R.i(0, 1)), Vector2i(2, 2))
				if R.chance(0.35) and block_free(b4) and _touches_block(b4, base):
					blk = b4
				else:
					var dirs := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
					var dd: Vector2i = R.pick(dirs)
					var b2 := Rect2i(Vector2i(mini(c.x, c.x + dd.x), mini(c.y, c.y + dd.y)), Vector2i(1 + absi(dd.x), 1 + absi(dd.y)))
					if block_free(b2):
						blk = b2
			made.append(add(blk, role))
		return made

	func _touches_block(b: Rect2i, id: String) -> bool:
		var o: Rect2i = (by_id[id] as Dictionary).block
		var gx := b.position.x <= o.end.x and o.position.x <= b.end.x
		var gy := b.position.y <= o.end.y and o.position.y <= b.end.y
		var side_x := (b.end.x == o.position.x or o.end.x == b.position.x) and b.position.y < o.end.y and o.position.y < b.end.y
		var side_y := (b.end.y == o.position.y or o.end.y == b.position.y) and b.position.x < o.end.x and o.position.x < b.end.x
		return gx and gy and (side_x or side_y)

	## Drops empty rows and columns of the grid (organic footprints leave rock all round).
	func _crop() -> void:
		if cell.is_empty():
			return
		var mn := Vector2i(1 << 20, 1 << 20)
		var mx := Vector2i(-1, -1)
		for c: Vector2i in cell.keys():
			mn = Vector2i(mini(mn.x, c.x), mini(mn.y, c.y))
			mx = Vector2i(maxi(mx.x, c.x), maxi(mx.y, c.y))
		if mn == Vector2i.ZERO and mx == Vector2i(cols - 1, rows - 1):
			return
		var nc := {}
		for c: Vector2i in cell.keys():
			nc[c - mn] = cell[c]
		cell = nc
		for r: Dictionary in rooms:
			var b: Rect2i = r.block
			r.block = Rect2i(b.position - mn, b.size)
		cols = mx.x - mn.x + 1
		rows = mx.y - mn.y + 1

	# ------------------------------------------------------------------ geometry

	func _shape_for(role: String) -> String:
		var shapes: Dictionary = K.get("shapes", {})
		var t: Variant = shapes.get(role, shapes.get("room", {"rect": 1}))
		var s := R.pick_w(t)
		return s if s != "" else "rect"

	## Door span (half-length of the wall stretch a door centre may use) for a room box half-extent `h` and width w.
	static func door_span(shape: String, h: int, w: int) -> int:
		match shape:
			"round", "blob", "octagon", "tower", "cross":
				return maxi(0, int(h * 0.45) - w / 2 - 1)
			_:
				return maxi(0, h - w / 2 - 6)

	func finish() -> Dictionary:
		_crop()
		var size := Vector3i(cols * pitch + 2 * margin, size_y, rows * pitch + 2 * margin)
		# 1. boxes
		var wmax := int(w_rng[1])
		for r: Dictionary in rooms:
			if String(r.shape) == "":
				r.shape = _shape_for(String(r.role))
			var b: Rect2i = r.block
			var bw := b.size.x * pitch
			var bd := b.size.y * pitch
			var hx_max := (bw - min_gap) / 2
			var hz_max := (bd - min_gap) / 2
			var hx := mini(R.ir(half_rng) * b.size.x + (b.size.x - 1) * (pitch / 2 - 4), hx_max)
			var hz := mini(R.ir(half_rng) * b.size.y + (b.size.y - 1) * (pitch / 2 - 4), hz_max)
			if r.has("half"):
				hx = mini(int((r.half as Vector2i).x), hx_max)
				hz = mini(int((r.half as Vector2i).y), hz_max)
			if String(r.shape) in ["round", "octagon", "tower"]:
				hx = mini(hx, hz)
				hz = hx
			hx = clampi(hx, wmax / 2 + 8, maxi(hx_max, wmax / 2 + 8))
			hz = clampi(hz, wmax / 2 + 8, maxi(hz_max, wmax / 2 + 8))
			var cx := margin + b.position.x * pitch + bw / 2
			var cz := margin + b.position.y * pitch + bd / 2
			var fx := maxi(0, hx_max - hx)
			var fz := maxi(0, hz_max - hz)
			cx += int(round((R.f() * 2.0 - 1.0) * fx * jitter_along))
			cz += int(round((R.f() * 2.0 - 1.0) * fz * jitter_along))
			var ch := R.ir(ceil_rng)
			if b.size.x * b.size.y > 1:
				ch += 8
			var fy := int(r.floor_y)
			ch = mini(ch, size_y - 8 - fy)
			r.c = Vector2i(cx, cz)
			r.h = Vector2i(hx, hz)
			r.lo = Vector3i(cx - hx, fy, cz - hz)
			r.hi = Vector3i(cx + hx, fy + ch, cz + hz)
		# 2. floors: a child that cannot reach its parent's tier by a straight stair takes the parent's floor
		_fix_floors()
		# 3. corridors
		var out_edges: Array = []
		var k := 0
		for e: Dictionary in edges:
			var p := _path(by_id[e.a], by_id[e.b], e)
			if p.is_empty():
				if bool(e.loop):
					continue
				push_error("SiteLayouts: no corridor for tree edge %s-%s" % [e.a, e.b])
				continue
			var w := int(e.get("w", 0))
			var ed := {id = "%sE%02d" % [prefix, k], a = e.a, b = e.b, kind = String(e.kind), w = int(p.w),
				h = int(e.get("h", corridor_h)), path = p.path, lock = "", loop = bool(e.loop)}
			if w > 0:
				ed.w = w
			out_edges.append(ed)
			k += 1
		var rooms_out := {}
		for r: Dictionary in rooms:
			rooms_out[r.id] = {
				id = r.id, level = int(ctx.level), lo = r.lo, hi = r.hi, floor_y = int(r.floor_y), shape = String(r.shape),
				role = String(r.role), purpose = "", zone = 0, depth = 0, tags = (r.tags as Array).duplicate(),
				features = (r.features as Array).duplicate(true), cell = r.block,
			}
		return {size = size, rooms = rooms_out, edges = out_edges, entry = entry, exit_down = exit_down, boss = boss,
			cols = cols, rows = rows, pitch = pitch, floors = floors.duplicate()}

	func _axis_between(a: Dictionary, b: Dictionary) -> int:
		var ba: Rect2i = a.block
		var bb: Rect2i = b.block
		if ba.end.x == bb.position.x or bb.end.x == ba.position.x:
			return 0
		return 2

	## The straight-stair test between two rooms: aligned door spans and a long enough gap.
	func _stair_ok(a: Dictionary, b: Dictionary, w: int) -> bool:
		var ax := _axis_between(a, b)
		var ca: Vector2i = a.c
		var cb: Vector2i = b.c
		var ha: Vector2i = a.h
		var hb: Vector2i = b.h
		var pa := ca.y if ax == 0 else ca.x
		var pb := cb.y if ax == 0 else cb.x
		var sa := door_span(String(a.shape), ha.y if ax == 0 else ha.x, w)
		var sb := door_span(String(b.shape), hb.y if ax == 0 else hb.x, w)
		if maxi(pa - sa, pb - sb) > mini(pa + sa, pb + sb):
			return false
		var gap := 0
		if ax == 0:
			gap = absi(cb.x - ca.x) - ha.x - hb.x
		else:
			gap = absi(cb.y - ca.y) - ha.y - hb.y
		return gap >= maxi(STAIR_RUN, absi(int(b.floor_y) - int(a.floor_y)) / 4 * 6 + 12)

	func _fix_floors() -> void:
		if entry == "" or not by_id.has(entry):
			return
		var parent := {entry: ""}
		var order: Array = [entry]
		var q: Array = [entry]
		while not q.is_empty():
			var cur: String = q.pop_front()
			for e: Dictionary in edges:
				if bool(e.loop):
					continue
				var o := ""
				if e.a == cur:
					o = e.b
				elif e.b == cur:
					o = e.a
				if o != "" and not parent.has(o):
					parent[o] = cur
					order.append(o)
					q.append(o)
		var wmin := int(w_rng[0])
		for id: String in order:
			var par: String = parent[id]
			if par == "":
				continue
			var r: Dictionary = by_id[id]
			var p: Dictionary = by_id[par]
			if int(r.floor_y) != int(p.floor_y) and not _stair_ok(p, r, wmin):
				_set_floor(r, int(p.floor_y))
		# loops that join two tiers without a straight stair are dropped
		var kept: Array = []
		for e: Dictionary in edges:
			var a: Dictionary = by_id[e.a]
			var b: Dictionary = by_id[e.b]
			if bool(e.loop) and int(a.floor_y) != int(b.floor_y) and not _stair_ok(a, b, wmin):
				continue
			kept.append(e)
		edges = kept

	func _set_floor(r: Dictionary, fy: int) -> void:
		var d := fy - int(r.floor_y)
		r.floor_y = fy
		r.lo = (r.lo as Vector3i) + Vector3i(0, d, 0)
		var hi: Vector3i = (r.hi as Vector3i) + Vector3i(0, d, 0)
		hi.y = mini(hi.y, size_y - 8)
		r.hi = hi

	## Corridor centreline from a's wall to b's wall: straight when the door spans overlap, else a Z jog in the gap.
	## A floor change rides on the straight run as a stair (rise 4 per going 6, 6-voxel landings).
	func _path(a: Dictionary, b: Dictionary, e: Dictionary) -> Dictionary:
		var w := R.ir(w_rng) if not e.has("w") else int(e.w)
		if int(a.floor_y) != int(b.floor_y):
			w = int(w_rng[0])           # a stair rides the narrowest corridor (the floor fix-up tested that width)
		w = maxi(w, MIN_W)
		var ax := _axis_between(a, b)
		var ca: Vector2i = a.c
		var cb: Vector2i = b.c
		var ha: Vector2i = a.h
		var hb: Vector2i = b.h
		var dir := 1
		var pa := 0
		var pb := 0
		var sa := 0
		var sb := 0
		var wa := 0
		var wb := 0
		if ax == 0:
			dir = 1 if cb.x > ca.x else -1
			pa = ca.y
			pb = cb.y
			sa = door_span(String(a.shape), ha.y, w)
			sb = door_span(String(b.shape), hb.y, w)
			wa = ca.x + dir * ha.x
			wb = cb.x - dir * hb.x
		else:
			dir = 1 if cb.y > ca.y else -1
			pa = ca.x
			pb = cb.x
			sa = door_span(String(a.shape), ha.x, w)
			sb = door_span(String(b.shape), hb.x, w)
			wa = ca.y + dir * ha.y
			wb = cb.y - dir * hb.y
		var gap := (wb - wa) * dir
		if gap < 4:
			return {}
		var lo := maxi(pa - sa, pb - sb)
		var hi := mini(pa + sa, pb + sb)
		var ya := int(a.floor_y)
		var yb := int(b.floor_y)
		var pts: Array = []
		if lo <= hi:
			var p := clampi((pa + pb) / 2, lo, hi)
			if ya == yb:
				pts = [_pt(ax, wa, p, ya), _pt(ax, wb, p, yb)]
			else:
				if gap < maxi(STAIR_RUN, absi(yb - ya) / 4 * 6 + 12):
					return {}
				var run := absi(yb - ya) / 4 * 6
				var s0 := wa + dir * ((gap - run) / 2)
				var s1 := s0 + dir * run
				pts = [_pt(ax, wa, p, ya), _pt(ax, s0, p, ya), _pt(ax, s1, p, yb), _pt(ax, wb, p, yb)]
		else:
			if ya != yb or gap < w + 8:
				return {}
			var qa := clampi(pb, pa - sa, pa + sa)
			var qb := clampi(qa, pb - sb, pb + sb)
			# the jog hugs the room whose block spans the jog (the larger across), where only rock can lie
			var ba: Rect2i = a.block
			var bb: Rect2i = b.block
			var span_a := ba.size.y if ax == 0 else ba.size.x
			var span_b := bb.size.y if ax == 0 else bb.size.x
			var mid := wa + dir * (gap / 2)
			if span_a > span_b:
				mid = wa + dir * (w / 2 + 4)
			elif span_b > span_a:
				mid = wb - dir * (w / 2 + 4)
			pts = [_pt(ax, wa, qa, ya), _pt(ax, mid, qa, ya), _pt(ax, mid, qb, ya), _pt(ax, wb, qb, yb)]
		return {path = pts, w = w}

	static func _pt(ax: int, along: int, across: int, y: int) -> Vector3i:
		return Vector3i(along, y, across) if ax == 0 else Vector3i(across, y, along)


# ------------------------------------------------------------------------------------------------ styles

static func _fl(L: Lay, i: int) -> int:
	return int(L.floors[clampi(i, 0, L.floors.size() - 1)])


## Barrow: a processional spine from the forecourt to the end chamber, chambers paired off both flanks, the first
## half of the spine on the upper tier so the way in steps down toward the dead.
static func _axial(L: Lay) -> void:
	var n := L.n()
	var wide := n > 11
	var c_cols := 5 if wide else 3
	var mid := c_cols / 2
	var spine_len := clampi(int(ceil(n * 0.45)), 3, 12)
	var big_end := bool(L.ctx.last) and n >= 7
	L.grid(c_cols, spine_len + (1 if big_end else 0))
	L.jitter_along = 0.0
	var rows := L.rows
	var spine: Array = []
	var hi_tier := L.floors.size() > 1
	for i in spine_len:
		var row := rows - 1 - i
		var fy := _fl(L, 1) if (hi_tier and i < spine_len / 2) else _fl(L, 0)
		var role := "entrance" if i == 0 else "hall"
		var id := L.add1(Vector2i(mid, row), role, fy)
		if i > 0:
			L.link(spine[i - 1], id)
		spine.append(id)
	L.entry = spine[0]
	var end_id := ""
	if big_end:
		end_id = L.add(Rect2i(Vector2i(mid - 1, 0), Vector2i(3, 1)), "boss", _fl(L, 0))
		L.link(spine[spine.size() - 1], end_id)
		L.boss = end_id
	# flank chambers in pairs off the spine (not off the forecourt), outward to the second flank on wide barrows
	var left := n - L.rooms.size()
	var order: Array = []
	for i in range(1, spine.size()):
		order.append(i)
	order = L.R.shuffled(order)
	var oi := 0
	while left > 0 and oi < order.size() * 3:
		var si: int = order[oi % order.size()]
		var reach := 1 + oi / order.size()
		oi += 1
		if reach > mid:
			continue
		var sid: String = spine[si]
		var row: int = (L.room(sid).block as Rect2i).position.y
		for side: int in [-1, 1]:
			if left <= 0:
				break
			var c := Vector2i(mid + side * reach, row)
			var inner := Vector2i(mid + side * (reach - 1), row)
			if not L.is_free(c) or not L.cell.has(inner):
				continue
			var fid := L.add1(c, "room", int(L.room(L.cell[inner]).floor_y))
			L.link(L.cell[inner], fid)
			left -= 1
	if not bool(L.ctx.last):
		L.exit_down = spine[spine.size() - 1]
		L.room(L.exit_down).role = "stair_down"
	elif L.boss == "":
		L.boss = spine[spine.size() - 1]
		L.room(L.boss).role = "boss"
	# a few side galleries join neighbouring flank chambers (loops), never through the end chamber
	L.loops(float(L.ctx.loop_ratio) * 0.5, [L.boss, L.entry])


## Catacomb: a dense lattice of narrow galleries meeting at niche crossings, chapels on merged cells, many loops.
static func _lattice(L: Lay) -> void:
	var n := L.n()
	var side := maxi(3, int(ceil(sqrt(float(n) * 1.15))))
	L.grid(side, maxi(3, int(ceil(float(n) / side)) + 1))
	L.jitter_along = 0.15
	var start := Vector2i(L.cols / 2, L.rows - 1)
	L.entry = L.add1(start, "entrance")
	# chapels: merged 2x2 blocks (tier allowing), placed away from the entrance
	var chapels := clampi(n / 12, 0, 3)
	for k in chapels:
		for t in 12:
			var c := Vector2i(L.R.i(0, L.cols - 2), L.R.i(0, maxi(0, L.rows - 3)))
			var b := Rect2i(c, Vector2i(2, 2))
			if L.block_free(b):
				L.add(b, "room")
				break
	# fill outward from the stair, nearest cells first: a compact block of galleries, rich in cross-links
	var order: Array = []
	for y in L.rows:
		for x in L.cols:
			var c := Vector2i(x, y)
			if L.is_free(c):
				order.append([float(absi(c.x - start.x) + absi(c.y - start.y)) + L.R.f() * 1.5, c])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for it: Array in order:
		if L.rooms.size() >= n:
			break
		var c: Vector2i = it[1]
		var touching := false
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if L.cell.has(c + d):
				touching = true
		if touching and L.is_free(c):
			L.add1(c, "junction")
	if L.rooms.size() < n:
		L.grow(L.entry, n, "junction")
	for r: Dictionary in L.rooms:
		if String(r.role) == "room" and not _touches(L, String(r.id)):
			L.room(String(r.id)).role = "junction"
	L.tree(L.entry, true)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.9), [L.entry])
	_end_rooms(L, true)


## Natural caverns: an irregular footprint grown from the mouth, chambers of mixed size and blob shape that drift in
## their cells, winding tunnels, a raised tier where the rock rises, crawls on the side passages.
static func _organic(L: Lay) -> void:
	var n := L.n()
	var side := maxi(3, int(ceil(sqrt(float(n) / float(L.K.get("occupancy", 0.7))))))
	L.grid(side + 1, side)
	L.jitter_along = 0.9
	var start := Vector2i(L.R.i(0, L.cols - 1), L.rows - 1)
	L.entry = L.add1(start, "entrance")
	L.grow(L.entry, n, "room", float(L.K.get("merge", 0.35)))
	L.tree(L.entry, true)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.9), [L.entry])
	_tiers_by_region(L, 0.45)
	for e: Dictionary in L.edges:
		if bool(e.loop) and L.R.chance(0.35):
			e.kind = "crawl"
			e.w = 20
			e.h = 34
	_end_rooms(L, true)


## Mine: one long main drift of junctions, cross-cuts at intervals with stopes at their ends (raised tier where the
## ore lay higher), a return airway joining the cross-cut ends, the shaft at the far end of the drift.
static func _drift(L: Lay) -> void:
	var n := L.n()
	var length := clampi(int(ceil(n * 0.4)), 3, 9)
	var rows := 5 if n > length * 2 + 2 else 3
	L.grid(length, rows)
	L.jitter_along = 0.05
	var mid := rows / 2
	var drift: Array = []
	for x in length:
		var id := L.add1(Vector2i(x, mid), "entrance" if x == 0 else "junction", _fl(L, 0))
		if x > 0:
			L.link(drift[x - 1], id)
		drift.append(id)
	L.entry = drift[0]
	var tier_hi := _fl(L, 1)
	var cross: Array = []
	for x in range(1, length):
		cross.append(x)
	cross = L.R.shuffled(cross)
	var ends := {}
	var guard := 0
	while L.rooms.size() < n and guard < 60:
		guard += 1
		var x: int = cross[guard % cross.size()]
		var dirn: int = -1 if L.R.chance(0.5) else 1
		var reach := 1
		while reach <= mid:
			var c := Vector2i(x, mid + dirn * reach)
			if L.is_free(c):
				var inner: String = L.cell[Vector2i(x, mid + dirn * (reach - 1))]
				var fy := tier_hi if (dirn < 0 and L.floors.size() > 1) else _fl(L, 0)
				var id := L.add1(c, "room", fy)
				L.link(inner, id)
				ends[c] = id
				break
			if not L.cell.has(c):
				break
			reach += 1
	# return airway: neighbouring stopes on the same outer row joined (loops)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.8), drift)
	for e: Dictionary in L.edges:
		if not bool(e.loop):
			continue
		e.kind = "crawl" if L.R.chance(0.3) else "open"
		if e.kind == "crawl":
			e.w = 20
			e.h = 34
	for id: String in drift:
		(L.room(id).features as Array).append({id = "rails"})
	if not bool(L.ctx.last):
		L.exit_down = drift[drift.size() - 1]
		L.room(L.exit_down).role = "stair_down"
		L.boss = ""
	else:
		var best := ""
		for c: Vector2i in ends.keys():
			if best == "" or c.x > (L.room(best).block as Rect2i).position.x:
				best = ends[c]
		L.boss = best if best != "" else drift[drift.size() - 1]
		L.room(L.boss).role = "boss"


## Ruined compound: rooms wall to wall around a central yard, doors straight through short passages, collapsed wings
## you climb through, the cellar stair in a back room.
static func _compound(L: Lay) -> void:
	var n := L.n()
	var side := maxi(3, int(ceil(sqrt(float(n) + 3.0))))
	L.grid(side, side)
	L.jitter_along = 0.0
	L.min_gap = 12
	var yard_size := 2 if side >= 4 else 1
	var yc := Vector2i((side - yard_size) / 2, (side - yard_size) / 2)
	var yard := L.add(Rect2i(yc, Vector2i(yard_size, yard_size)), "hall")
	(L.room(yard).features as Array).append({id = "open_sky"})
	var gate := Vector2i(yc.x, side - 1)
	L.entry = L.add1(gate, "entrance")
	for y in range(yc.y + yard_size, side - 1):
		L.add1(Vector2i(gate.x, y), "room")
	L.grow(yard, n, "room")
	L.tree(L.entry, false)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.8), [L.entry])
	for e: Dictionary in L.edges:
		e.kind = "door" if e.kind == "open" else e.kind
		if e.a == L.entry or e.b == L.entry:
			e.kind = "open"
	# collapsed wings: some loop doors are rubble you scramble through
	for e: Dictionary in L.edges:
		if bool(e.loop) and L.R.chance(0.4):
			e.kind = "collapse"
	_end_rooms(L, false)


## Temple: a sanctum at the heart, a cloister of rooms ringing it (a loop by nature), the way in from the outer
## side and the sanctum door on the far side, so you walk the cloister first; the cloister stands above the sunken
## sanctum.
static func _concentric(L: Lay) -> void:
	var n := L.n()
	var big := n > 10
	var side := 5 if big else 3
	L.grid(side, side)
	L.jitter_along = 0.0
	var centre_b := Rect2i(Vector2i(1, 1), Vector2i(3, 3)) if big else Rect2i(Vector2i(1, 1), Vector2i(1, 1))
	var hi_tier := _fl(L, 1)
	var sanctum := L.add(centre_b, "boss" if bool(L.ctx.last) else "hall", _fl(L, 0))
	# the ring: cells around the centre block, in order around
	var ring: Array = []
	for x in range(side):
		ring.append(Vector2i(x, 0))
	for y in range(1, side):
		ring.append(Vector2i(side - 1, y))
	for x in range(side - 2, -1, -1):
		ring.append(Vector2i(x, side - 1))
	for y in range(side - 2, 0, -1):
		ring.append(Vector2i(0, y))
	var gate_i := ring.find(Vector2i(side / 2, side - 1))
	var keep := mini(n - 1, ring.size())
	# keep a contiguous arc both ways from the gate so the cloister is a path, closing the ring when all fit
	var ids := {}
	var arc: Array = [gate_i]
	var step := 1
	while arc.size() < keep:
		for s: int in [step, -step]:
			var ri := posmod(gate_i + s, ring.size())
			if arc.size() < keep and not arc.has(ri):
				arc.append(ri)
		step += 1
	arc.sort()
	for i: int in arc:
		var c: Vector2i = ring[i]
		ids[i] = L.add1(c, "entrance" if i == gate_i else "room", hi_tier)
	L.entry = ids[gate_i]
	for i: int in arc:
		var j := posmod(i + 1, ring.size())
		if ids.has(j):
			var loop := arc.size() == ring.size() and i == posmod(gate_i - 1, ring.size())
			L.link(ids[i], ids[j], loop)
	# the sanctum door: on the side opposite the gate when that cell is in the arc
	var far := Vector2i(side / 2, 0)
	var door_id := ""
	if L.cell.has(far):
		door_id = L.cell[far]
	else:
		var best := 0
		for i: int in arc:
			var c: Vector2i = ring[i]
			var nb := L.neighbours(ids[i])
			if nb.has(sanctum):
				var d := absi(c.y - (side - 1)) + absi(c.x - side / 2)
				if d > best:
					best = d
					door_id = ids[i]
	if door_id == "":
		door_id = L.entry
	L.link(door_id, sanctum)
	(L.room(sanctum).features as Array).append({id = "sunken_pool"})
	if not bool(L.ctx.last):
		L.exit_down = sanctum
		L.room(sanctum).role = "stair_down"
	else:
		L.boss = sanctum


## Hold: the great hall on the main axis (split by a chasm with a winch bridge on bigger holds), halls opening off
## both flanks on raised galleries, the throne or the deep stair at the far end.
static func _great_halls(L: Lay) -> void:
	var n := L.n()
	var rows := clampi(int(ceil(n / 3.0)), 3, 8)
	var c_cols := 5 if n > rows * 3 - 1 else 3
	L.grid(c_cols, rows)
	L.jitter_along = 0.0
	var mid := c_cols / 2
	L.entry = L.add1(Vector2i(mid, rows - 1), "entrance", _fl(L, 0))
	var chasm_row := -1
	if rows >= 5 and n >= 10:
		chasm_row = rows / 2
	var segs: Array = []
	var top := 1
	var bottom := rows - 2
	if chasm_row > 0:
		var s1 := L.add(Rect2i(Vector2i(mid, chasm_row + 1), Vector2i(1, bottom - chasm_row)), "hall", _fl(L, 0))
		var ch := L.add1(Vector2i(mid, chasm_row), "room", _fl(L, 0))
		L.room(ch).shape = "chasm"
		(L.room(ch).features as Array).append({id = "chasm_bridge"})
		var s2 := L.add(Rect2i(Vector2i(mid, top), Vector2i(1, chasm_row - top)), "hall", _fl(L, 0)) if chasm_row - top > 0 else ""
		L.link(L.entry, s1)
		var e := L.link(s1, ch)
		e.kind = "bridge"
		segs = [s1]
		if s2 != "":
			var e2 := L.link(ch, s2)
			e2.kind = "bridge"
			segs.append(s2)
		else:
			segs.append(ch)
	else:
		var s := L.add(Rect2i(Vector2i(mid, top), Vector2i(1, bottom - top + 1)), "hall", _fl(L, 0))
		L.link(L.entry, s)
		segs = [s]
	for sid: String in segs:
		L.room(sid).shape = "hall"
		(L.room(sid).features as Array).append({id = "pillar_rows"})
	var end_id := L.add1(Vector2i(mid, 0), "boss" if bool(L.ctx.last) else "stair_down", _fl(L, 0))
	L.link(segs[segs.size() - 1], end_id)
	if bool(L.ctx.last):
		L.boss = end_id
	else:
		L.exit_down = end_id
	# flanks: halls off the great hall (raised galleries), then the outer flank behind them
	var flank: Array = []
	for y in range(top, bottom + 1):
		for s: int in [-1, 1]:
			flank.append(Vector2i(mid + s, y))
	flank = L.R.shuffled(flank)
	var hi_tier := _fl(L, 1)
	for c: Vector2i in flank:
		if L.rooms.size() >= n:
			break
		var inner: Vector2i = Vector2i(mid, c.y)
		if not L.cell.has(inner) or not L.is_free(c):
			continue
		var id := L.add1(c, "room", hi_tier if L.R.chance(0.5) else _fl(L, 0))
		L.link(L.cell[inner], id)
	if c_cols == 5:
		var outer: Array = []
		for y in range(top, bottom + 1):
			for s: int in [-2, 2]:
				outer.append(Vector2i(mid + s, y))
		outer = L.R.shuffled(outer)
		for c: Vector2i in outer:
			if L.rooms.size() >= n:
				break
			var inner := Vector2i(mid + signi(c.x - mid), c.y)
			if not L.cell.has(inner) or not L.is_free(c):
				continue
			var id := L.add1(c, "room", int(L.room(L.cell[inner]).floor_y))
			L.link(L.cell[inner], id)
	var avoid: Array = segs.duplicate()
	avoid.append(L.entry)
	avoid.append(end_id)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.8), avoid)


## Tower storey: the round stair well at the centre with up to four rooms around it, corner rooms joining them; the
## ground storey's door on the south, the top storey's sanctum behind its own door.
static func _stack(L: Lay) -> void:
	var n := clampi(L.n(), 2, 9)
	L.grid(3, 3)
	L.jitter_along = 0.0
	var well := L.add1(Vector2i(1, 1), "hall")
	L.room(well).shape = "round"
	(L.room(well).features as Array).append({id = "spiral_stair"})
	var first := bool(L.ctx.first)
	var last := bool(L.ctx.last)
	if first:
		L.entry = L.add1(Vector2i(1, 2), "entrance")
		L.link(L.entry, well)
	else:
		L.entry = well
	if last:
		L.boss = L.add(Rect2i(Vector2i(0, 0), Vector2i(3, 1)), "boss")
		L.room(L.boss).shape = "rect"
		L.link(well, L.boss)
	var orth := L.R.shuffled([Vector2i(0, 1), Vector2i(2, 1), Vector2i(1, 0), Vector2i(1, 2)])
	for c: Vector2i in orth:
		if L.rooms.size() >= n:
			break
		if L.is_free(c):
			var id := L.add1(c, "room")
			L.link(well, id)
	var corners := L.R.shuffled([Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)])
	for c: Vector2i in corners:
		if L.rooms.size() >= n:
			break
		if not L.is_free(c):
			continue
		var nbs: Array = []
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var o: Vector2i = c + d
			if L.cell.has(o) and L.cell[o] != well and L.cell[o] != L.boss:
				nbs.append(L.cell[o])
		if nbs.is_empty():
			continue
		var id := L.add1(c, "side")
		L.link(nbs[0], id)
		if nbs.size() > 1 and L.R.chance(float(L.ctx.loop_ratio)):
			L.link(nbs[1], id, true)
	if not last:
		L.exit_down = well


## Sewer: a street grid of long channels between junction chambers; nearly every neighbour is linked (many loops),
## cisterns at the corners, the grate in one corner and the deep drain (or the great cistern) in the far one.
static func _channel_grid(L: Lay) -> void:
	var n := L.n()
	var c_cols := maxi(2, int(ceil(sqrt(float(n) * 1.3))))
	var c_rows := maxi(2, int(ceil(float(n) / c_cols)))
	L.grid(c_cols, c_rows)
	L.jitter_along = 0.0
	L.entry = L.add1(Vector2i(0, c_rows - 1), "entrance")
	if bool(L.ctx.last) and c_cols >= 3 and c_rows >= 3:
		L.boss = L.add(Rect2i(Vector2i(c_cols - 2, 0), Vector2i(2, 2)), "boss")
		L.room(L.boss).shape = "cistern"
	var cells: Array = []
	for y in c_rows:
		for x in c_cols:
			cells.append(Vector2i(x, y))
	for c: Vector2i in cells:
		if L.rooms.size() >= n:
			break
		if L.is_free(c):
			var corner := (c.x == 0 or c.x == c_cols - 1) and (c.y == 0 or c.y == c_rows - 1)
			var id := L.add1(c, "room" if corner else "junction")
			if corner:
				L.room(id).shape = "cistern"
	L.tree(L.entry, false)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.95), [])
	for e: Dictionary in L.edges:
		e["channel"] = true
		if bool(e.loop) and L.R.chance(0.3):
			e.kind = "flooded"
	_end_rooms(L, true)


## Warren: small burrows packed tight in an irregular footprint, twisting tunnels, many loops, low crawls, dead ends.
static func _burrow(L: Lay) -> void:
	var n := L.n()
	var side := maxi(3, int(ceil(sqrt(float(n) / float(L.K.get("occupancy", 0.75))))))
	L.grid(side, side)
	L.jitter_along = 0.8
	var start := Vector2i(L.R.i(0, side - 1), side - 1)
	L.entry = L.add1(start, "entrance")
	L.grow(L.entry, n, "room", 0.06)
	L.tree(L.entry, true)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.95), [])
	for e: Dictionary in L.edges:
		if L.R.chance(0.45 if bool(e.loop) else 0.12):
			e.kind = "crawl"
			e.w = 20
			e.h = 34
	_tiers_by_region(L, 0.35)
	for id: String in L.by_id.keys():
		if L.degree(id) == 1 and id != L.entry and L.R.chance(0.5):
			L.room(id).role = "side"
	_end_rooms(L, true)


## Depth: a great lake (or magma hall) at the heart, ledges round it on falling tiers, causeways out across it.
static func _terraced(L: Lay) -> void:
	var n := L.n()
	var big := n > 9
	var side := 5 if big else 4
	L.grid(side, side)
	L.jitter_along = 0.0
	var hub_b := Rect2i(Vector2i(1, 1), Vector2i(3, 3)) if big else Rect2i(Vector2i(1, 1), Vector2i(2, 2))
	var hub := L.add(hub_b, "boss" if bool(L.ctx.last) else "hall", _fl(L, 0))
	L.room(hub).shape = "chasm"
	(L.room(hub).features as Array).append({id = "lake"})
	(L.room(hub).features as Array).append({id = "causeways"})
	var ring: Array = []
	for y in side:
		for x in side:
			var c := Vector2i(x, y)
			if L.is_free(c):
				ring.append(c)
	var gate := Vector2i(side / 2, side - 1)
	var top_tier := int(L.floors[L.floors.size() - 1])
	L.entry = L.add1(gate, "entrance", top_tier)
	# ledges grow round the rim from the gate, each on a tier of its own
	var grown := L.grow(L.entry, n - 1, "room")
	for id: String in grown:
		if id != L.entry:
			var t := L.R.i(1, L.floors.size() - 1) if L.floors.size() > 1 else 0
			L.room(id).floor_y = _fl(L, t)
	# the ledges join along the ring (tree), then some come down to the lake by stair or winch bridge
	var ring_ids: Array = []
	for r: Dictionary in L.rooms:
		if r.id != hub:
			ring_ids.append(r.id)
	var seen := {L.entry: true}
	var q: Array = [L.entry]
	while not q.is_empty():
		var cur: String = q.pop_front()
		for nb: String in L.neighbours(cur):
			if nb != hub and not seen.has(nb):
				seen[nb] = true
				L.link(cur, nb)
				q.append(nb)
	# ledges cut off from the gate by the hub reach it through the hub
	var down: Array = []
	for id: String in ring_ids:
		if L.neighbours(id).has(hub):
			down.append(id)
	down = L.R.shuffled(down)
	var first_down := ""
	for id: String in down:
		if first_down == "" and seen.has(id):
			first_down = id
			L.link(id, hub)
	if first_down == "":
		L.link(L.entry, hub)
	for id: String in down:
		if id == first_down:
			continue
		if not seen.has(id):
			L.link(hub, id)
			seen[id] = true
		elif L.R.chance(0.5):
			var e := L.link(id, hub, true)
			if not e.is_empty() and L.R.chance(0.5):
				e.kind = "bridge"
	var more := true
	while more:
		more = false
		for id: String in ring_ids:
			if not seen.has(id):
				for nb: String in L.neighbours(id):
					if seen.has(nb) or nb == hub:
						L.link(nb, id)
						seen[id] = true
						more = true
						break
	if bool(L.ctx.last):
		L.boss = hub
	else:
		L.exit_down = hub
		L.room(hub).role = "stair_down"


## Lair: a few huge chambers on a trampled chain, wide tunnels, whelp dens off the side, the great den at the end.
static func _den(L: Lay) -> void:
	var n := L.n()
	var side := maxi(3, int(ceil(sqrt(float(n) * 1.6))))
	L.grid(side, side)
	L.jitter_along = 0.6
	var start := Vector2i(L.R.i(0, side - 1), side - 1)
	L.entry = L.add1(start, "entrance")
	L.grow(L.entry, n, "room", 0.45)
	L.tree(L.entry, true)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.6), [L.entry])
	_tiers_by_region(L, 0.3)
	for id: String in L.by_id.keys():
		if L.degree(id) == 1 and id != L.entry:
			L.room(id).role = "side"
	_end_rooms(L, true)


static func _touches(L: Lay, id: String) -> bool:
	return not L.neighbours(id).is_empty()


## Common: the farthest room is the boss room (last level) or the way down; the biggest block is preferred for the
## boss when `prefer_big`.
static func _end_rooms(L: Lay, prefer_big: bool) -> void:
	if L.boss != "" or L.exit_down != "":
		return
	var d := L.dist_from(L.entry)
	var best := ""
	var bs := -1.0
	var ks: Array = d.keys()
	ks.sort()
	for id: String in ks:
		if id == L.entry:
			continue
		var b: Rect2i = L.room(id).block
		var score := float(d[id]) + (float(b.size.x * b.size.y - 1) * 2.0 if prefer_big else 0.0)
		if score > bs:
			bs = score
			best = id
	if best == "":
		return
	if bool(L.ctx.last):
		L.boss = best
		L.room(best).role = "boss"
	else:
		L.exit_down = best
		L.room(best).role = "stair_down"


## Raises a contiguous region of rooms to the upper tier (rock that rises): rooms nearer a random high point.
static func _tiers_by_region(L: Lay, share: float) -> void:
	if L.floors.size() < 2:
		return
	var hi := Vector2(L.R.f() * L.cols, L.R.f() * L.rows * 0.6)
	var ids: Array = L.by_id.keys()
	ids.sort()
	var scored: Array = []
	for id: String in ids:
		if id == L.entry:
			continue
		var b: Rect2i = L.room(id).block
		var c := Vector2(b.position) + Vector2(b.size) * 0.5
		scored.append([c.distance_to(hi), id])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and String(a[1]) < String(b[1])))
	var k := int(round(scored.size() * share))
	for i in k:
		L.room(scored[i][1]).floor_y = int(L.floors[1])
