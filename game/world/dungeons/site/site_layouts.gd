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

const BOSS_CEIL := 64                  # voxels from floor to roof of a boss's hall, at the least (4.0 m; kinds.json `boss_ceil`)
const WAY_RISE := 16                   # voxels between the floors of two rooms a second way joins
const STAIR_RUN := 36            # 16 voxels of rise = 4 risers x going 6 = 24, plus a 6-voxel landing at each end
const MIN_W := DungeonSpace.CRAWL_W   # nothing is laid narrower than a crawl; a way is DungeonSpace.MAIN_W or SIDE_W and up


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
		"hollow_stone": _hollow_stone(L)
		"rootwork": _rootwork(L)
		"stepped_mount": _stepped_mount(L)
		"roost": return _roost(L)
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
	var side_rng: Array = [38, 44]        # a side way's width (a main way keeps w_rng)
	var boss_rng: Array = [104, 116]      # the boss room's half-extent
	var corridor_h := 40
	var min_gap := 28
	var size_y := 128
	var variant := ""                     # the style's structural variant for this level (weights from site_rules.json)
	var max_cells := 8                    # grid cells per axis that fit geometry.max_level_xz at this pitch
	var blocked := {}                     # Vector2i -> true: cells kept as solid rock (a lattice's cut-away footprint)
	var next_id := 0
	var laid: Array = []                  # corridors laid so far in finish(): [{path, w, a, b}]
	var room_rects := {}                  # id -> Rect2i (xz of the room box)
	var min_rock := 10

	func _init(c: Dictionary) -> void:
		ctx = c
		K = c.kind
		R = c.rng
		prefix = "L%d" % int(c.level)
		pitch = int(K.get("pitch", 80))
		var geo: Dictionary = c.get("geo", {})
		margin = int(geo.get("margin", 12))
		min_rock = int(geo.get("min_rock", 10))
		size_y = int(geo.get("level_height", 128))
		side_rng = geo.get("side_w", side_rng)
		boss_rng = geo.get("boss_half", boss_rng)
		if int(K.get("lord_more", 0)) > 0:       # cloud DB: LordHalls
			boss_rng = [int(boss_rng[0]) + int(K.lord_more), int(boss_rng[1]) + int(K.lord_more)]
		floors = (K.get("floors", [24]) as Array).duplicate()
		ceil_rng = K.get("ceil", [44, 56])
		half_rng = K.get("room_half", [16, 24])
		w_rng = K.get("corridor_w", [20, 24])
		corridor_h = int(K.get("corridor_h", 40))
		min_gap = int(w_rng[1]) + 8
		max_cells = maxi(3, (int(geo.get("max_level_xz", 640)) - 2 * margin) / maxi(pitch, 1))
		variant = R.pick_w(c.get("variants", {}))

	func n() -> int:
		return int(ctx.n)

	func grid(c: int, r: int) -> void:
		cols = maxi(c, 1)
		rows = maxi(r, 1)

	## A grid extent clamped to what fits the level's size limit.
	func cap(v: int) -> int:
		return clampi(v, 1, max_cells)

	func in_grid(c: Vector2i) -> bool:
		return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows

	func is_free(c: Vector2i) -> bool:
		return in_grid(c) and not cell.has(c) and not blocked.has(c)

	func block_free(b: Rect2i) -> bool:
		for y in range(b.position.y, b.end.y):
			for x in range(b.position.x, b.end.x):
				if not is_free(Vector2i(x, y)):
					return false
		return true

	## Adds a room on `block` (cells). Returns its id.
	func add(block: Rect2i, role: String, floor_y := -1) -> String:
		var id := "%sR%02d" % [prefix, next_id]
		next_id += 1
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
			if (String(e.a) == a and String(e.b) == b) or (String(e.a) == b and String(e.b) == a):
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
				if cell.has(c) and String(cell[c]) != id:
					out[cell[c]] = true
		for y in range(b.position.y, b.end.y):
			for c: Vector2i in [Vector2i(b.position.x - 1, y), Vector2i(b.end.x, y)]:
				if cell.has(c) and String(cell[c]) != id:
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

	## Turns or mirrors the whole cell layout (one of the 8 symmetries of the grid; 0 leaves it): the same plan seen
	## from another side. Edges keep their rooms; call before finish().
	func reorient(k: int) -> void:
		if k <= 0:
			return
		var tr := (k & 4) != 0
		var fx := (k & 1) != 0
		var fz := (k & 2) != 0
		var nc := rows if tr else cols
		var nr := cols if tr else rows
		cell = {}
		for r: Dictionary in rooms:
			var b: Rect2i = r.block
			var p0 := b.position
			var p1 := b.end - Vector2i.ONE
			var q0 := Vector2i(p0.y, p0.x) if tr else p0
			var q1 := Vector2i(p1.y, p1.x) if tr else p1
			if fx:
				q0.x = nc - 1 - q0.x
				q1.x = nc - 1 - q1.x
			if fz:
				q0.y = nr - 1 - q0.y
				q1.y = nr - 1 - q1.y
			var lo := Vector2i(mini(q0.x, q1.x), mini(q0.y, q1.y))
			var hi := Vector2i(maxi(q0.x, q1.x), maxi(q0.y, q1.y))
			r.block = Rect2i(lo, hi - lo + Vector2i.ONE)
			for y in range(lo.y, hi.y + 1):
				for x in range(lo.x, hi.x + 1):
					cell[Vector2i(x, y)] = r.id
		var nb := {}
		for c: Vector2i in blocked.keys():
			var q := Vector2i(c.y, c.x) if tr else c
			if fx:
				q.x = nc - 1 - q.x
			if fz:
				q.y = nr - 1 - q.y
			nb[q] = true
		blocked = nb
		cols = nc
		rows = nr

	## A chain of single cells from `from_id` (its block must touch `start`), stepping `dir` up to `length` cells (it
	## stops at rock, a room or the grid edge), each linked to the one before; floor from `fy` or the previous room.
	func chain(from_id: String, start: Vector2i, dir: Vector2i, length: int, role: String, fy := -1) -> Array:
		var out: Array = []
		var prev := from_id
		var c := start
		for k in length:
			if not is_free(c):
				break
			var f := fy
			if f < 0:
				f = int(room(prev).floor_y) if prev != "" else int(floors[0])
			var id := add1(c, role, f)
			if prev != "":
				link(prev, id)
			out.append(id)
			prev = id
			c += dir
		return out

	## Grows single-cell rooms beside the rooms of `from` (every room when empty; never off `avoid`) until `want`
	## rooms stand, each linked to the room it grew from and on its floor. Returns the new ids.
	func fill(want: int, role: String, avoid: Array = [], from: Array = []) -> Array:
		var made: Array = []
		var bases: Array = []
		var src: Array = from if not from.is_empty() else by_id.keys()
		for id: String in src:
			if not avoid.has(id) and by_id.has(id):
				bases.append(id)
		bases.sort()
		var guard := 0
		while rooms.size() < want and not bases.is_empty() and guard < 600:
			guard += 1
			var base: String = R.pick(bases)
			var fr := free_around(base)
			if fr.is_empty():
				bases.erase(base)
				continue
			var id := add1(R.pick(fr), role, int(room(base).floor_y))
			link(base, id)
			made.append(id)
			bases.append(id)
		return made

	## Cuts a line of new single-cell rooms through free cells from beside `from_id` to beside a room of `to`
	## (breadth-first, so the shortest), linked in a chain from `from_id`. Returns the new ids ([] when no way).
	func join(from_id: String, to: Array, role: String, fy: int) -> Array:
		var prev := {}
		var q: Array = []
		for c: Vector2i in free_around(from_id):
			prev[c] = Vector2i(-1, -1)
			q.append(c)
		var goal := Vector2i(-1, -1)
		var hit := ""
		var dirs: Array = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
		while not q.is_empty() and hit == "":
			var c: Vector2i = q.pop_front()
			for d: Vector2i in dirs:
				var o: Vector2i = c + d
				if cell.has(o) and to.has(cell[o]):
					hit = cell[o]
					goal = c
					break
			if hit != "":
				break
			for d: Vector2i in dirs:
				var o: Vector2i = c + d
				if is_free(o) and not prev.has(o):
					prev[o] = c
					q.append(o)
		if hit == "":
			return []
		var path: Array = []
		var c2 := goal
		while c2 != Vector2i(-1, -1):
			path.push_front(c2)
			c2 = prev[c2]
		var ids: Array = []
		var last := from_id
		for pc: Vector2i in path:
			var id := add1(pc, role, fy)
			link(last, id)
			ids.append(id)
			last = id
		link(last, hit)
		return ids

	## A spanning tree grown from a random frontier room each step (branching, neither a chain nor a star).
	func tree_prim(start: String) -> void:
		var seen := {start: true}
		var frontier: Array = [start]
		while not frontier.is_empty():
			var cur: String = R.pick(frontier)
			var options: Array = []
			for nb: String in neighbours(cur):
				if not seen.has(nb):
					options.append(nb)
			if options.is_empty():
				frontier.erase(cur)
				continue
			var nxt: String = R.pick(options)
			seen[nxt] = true
			link(cur, nxt)
			frontier.append(nxt)

	## A spanning tree of `arms` depth-first arms leaving `start` on different sides, grown in turn (a fork).
	func tree_arms(start: String, arms: int, pre: Array = []) -> void:
		var seen := {start: true}
		for id: String in pre:
			seen[id] = true
		var stacks: Array = []
		for nb: String in R.shuffled(neighbours(start)):
			if stacks.size() < arms:
				seen[nb] = true
				link(start, nb)
				stacks.append([nb])
		var alive := true
		while alive:
			alive = false
			for st: Array in stacks:
				while not st.is_empty():
					var cur: String = st[st.size() - 1]
					var options: Array = []
					for nb: String in neighbours(cur):
						if not seen.has(nb):
							options.append(nb)
					if options.is_empty():
						st.pop_back()
						continue
					var nxt: String = R.pick(options)
					seen[nxt] = true
					link(cur, nxt)
					st.append(nxt)
					alive = true
					break
		# rooms only the start touches (beyond the arms) hang off it
		for nb: String in neighbours(start):
			if not seen.has(nb):
				seen[nb] = true
				link(start, nb)

	## A spanning tree over block adjacency from `start` (dfs = long winding paths, else breadth-first bushy).
	func tree(start: String, dfs: bool, pre: Array = []) -> void:
		var seen := {start: true}
		for id: String in pre:
			seen[id] = true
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
			if String(e.a) == id or String(e.b) == id:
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
				if String(e.a) == cur:
					o = e.b
				elif String(e.b) == cur:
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

	## Rooms the edges do not reach from the entry: joined to a reached neighbour when one touches them, else
	## dropped (a style's footprint can leave an island of cells).
	func connect_rest() -> void:
		if entry == "":
			return
		var changed := true
		while changed:
			changed = false
			var d := dist_from(entry)
			var ids: Array = by_id.keys()
			ids.sort()
			for id: String in ids:
				if d.has(id):
					continue
				for nb: String in neighbours(id):
					if d.has(nb):
						link(nb, id)
						changed = true
						break
				if changed:
					break
		var d2 := dist_from(entry)
		var keep: Array = []
		for r: Dictionary in rooms:
			if d2.has(String(r.id)):
				keep.append(r)
				continue
			by_id.erase(r.id)
			var b: Rect2i = r.block
			for y in range(b.position.y, b.end.y):
				for x in range(b.position.x, b.end.x):
					cell.erase(Vector2i(x, y))
		if keep.size() != rooms.size():
			rooms = keep
			edges = edges.filter(func(e: Dictionary) -> bool: return by_id.has(e.a) and by_id.has(e.b))
			if not by_id.has(boss):
				boss = ""
			if not by_id.has(exit_down):
				exit_down = ""

	## The boss's room takes the free cells beside it until it is two by two: room for the fight at the end of the way.
	## It grows only into rock, away from the rooms round it, so every door it has stays where it was.
	func _grow_boss() -> void:
		if boss == "" or not by_id.has(boss):
			return
		var r: Dictionary = by_id[boss]
		_crop()
		# walled in: a dead-end room beside it gives way (never the way in, the way down or a deliberate piece)
		if (r.block as Rect2i).get_area() < 4:
			for id: String in neighbours(boss):
				if rooms.size() > 5 and not _boss_fits(r) and degree(id) == 1 and not has_edge(id, boss) and id != entry and id != exit_down:
					_drop_room(id)
		for ax: int in [0, 1]:
			var b: Rect2i = r.block
			if (b.size.x if ax == 0 else b.size.y) > 1:
				continue
			for sg: int in ([1, -1] if R.chance(0.5) else [-1, 1]):
				var nb := b
				var step := Vector2i(sg, 0) if ax == 0 else Vector2i(0, sg)
				if sg < 0:
					nb.position += step
				nb.size += Vector2i(1, 0) if ax == 0 else Vector2i(0, 1)
				var fits: bool = (nb.position.x >= 0 and nb.end.x <= cols) or cols < max_cells
				fits = fits and ((nb.position.y >= 0 and nb.end.y <= rows) or rows < max_cells)
				for y in range(nb.position.y, nb.end.y):
					for x in range(nb.position.x, nb.end.x):
						if not b.has_point(Vector2i(x, y)) and cell.has(Vector2i(x, y)):
							fits = false
				if not fits:
					continue
				r.block = nb
				for y in range(nb.position.y, nb.end.y):
					for x in range(nb.position.x, nb.end.x):
						cell[Vector2i(x, y)] = boss
				_crop()
				break

	## True when the boss's room can be two cells deep both ways where it stands.
	func _boss_fits(r: Dictionary) -> bool:
		var b: Rect2i = r.block
		for ox: int in ([0, -1] if b.size.x < 2 else [0]):
			for oy: int in ([0, -1] if b.size.y < 2 else [0]):
				var nb := Rect2i(b.position + Vector2i(ox, oy), Vector2i(maxi(2, b.size.x), maxi(2, b.size.y)))
				var ok := (nb.position.x >= 0 and nb.end.x <= cols) or cols < max_cells
				ok = ok and ((nb.position.y >= 0 and nb.end.y <= rows) or rows < max_cells)
				for y in range(nb.position.y, nb.end.y):
					for x in range(nb.position.x, nb.end.x):
						if cell.has(Vector2i(x, y)) and String(cell[Vector2i(x, y)]) != boss:
							ok = false
				if ok:
					return true
		return false

	## The rooms of the main way (entry to the boss or the way down) over the tree edges, in order.
	func _main_way() -> Array:
		var goal := boss if boss != "" else exit_down
		var from := {entry: ""}
		var q: Array = [entry]
		while not q.is_empty():
			var cur: String = q.pop_front()
			for e: Dictionary in edges:
				if bool(e.loop):
					continue
				var o := String(e.b) if String(e.a) == cur else (String(e.a) if String(e.b) == cur else "")
				if o != "" and not from.has(o):
					from[o] = cur
					q.append(o)
		var out: Array = []
		var at := goal
		while at != "" and from.has(at):
			out.push_front(at)
			at = String(from[at])
		return out

	## A choice of way: somewhere the main way can be gone round (SiteContent `ways`), never past the boss's own door. A side
	## room that already touches the main way further on is joined to it; where none does, one to three new rooms are cut
	## through free rock from one room of the way to another.
	func _second_way() -> void:
		if entry == "" or not by_id.has(entry) or not bool(ctx.get("second_way", true)):
			return
		var most_c := max_cells
		max_cells += 1                             # (a level that is full to its edge may grow by one cell for it)
		for _i in (2 if _main_way().size() > 5 else 1):
			_one_way_more()
		max_cells = most_c
		_crop()

	## May two rooms of the way be joined: their floors no further apart than a short stair takes.
	func _near_floors(a: String, b: String) -> bool:
		return absi(int(by_id[a].floor_y) - int(by_id[b].floor_y)) <= WAY_RISE

	func _one_way_more() -> void:
		var way := _main_way()
		var goal := boss if boss != "" else exit_down
		var on: Array = way.filter(func(id: String) -> bool: return id != goal or boss == "")
		var rounded := {}                          # stretches that can be gone round already are left alone
		for i in range(1, on.size()):
			if _goes_round(on[i - 1], on[i]):
				rounded[on[i - 1]] = true
				rounded[on[i]] = true
		on = on.filter(func(id: String) -> bool: return not rounded.has(id))
		if on.size() < 2:
			return
		var made := 0
		var side: Array = []                       # [room, room of the way]: off the way, and touching it where they did not come from
		for id: String in by_id:
			if way.has(id) or id == goal or (by_id[id].tags as Array).has("collapsed"):
				continue
			for nb: String in neighbours(id):
				if on.has(nb) and not has_edge(id, nb) and _near_floors(nb, id):
					side.append([id, nb])
		side.sort_custom(func(p: Array, q: Array) -> bool: return String(p[0]) + String(p[1]) < String(q[0]) + String(q[1]))
		for s: Array in R.shuffled(side):
			if made < 1 and not (link(s[0], s[1], true) as Dictionary).is_empty():
				made += 1
		if made > 0:
			return
		if cols < max_cells:
			cols += 1
		if rows < max_cells:
			rows += 1
		for a: String in R.shuffled(on):
			var prev := {}
			var q2: Array = []
			for c: Vector2i in free_around(a):
				prev[c] = Vector2i(-1, -1)
				q2.append(c)
			while not q2.is_empty():
				var c2: Vector2i = q2.pop_front()
				var hit := ""
				var path: Array = []
				var at := c2
				while at != Vector2i(-1, -1):
					path.push_front(at)
					at = prev[at]
				for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
					var o: Vector2i = c2 + d
					if cell.has(o) and String(cell[o]) != a and on.has(cell[o]) and _near_floors(cell[o], a):
						hit = cell[o]
					elif is_free(o) and not prev.has(o) and path.size() < 3:
						prev[o] = c2
						q2.append(o)
				if hit == "":
					continue
				var last := a
				for pc: Vector2i in path:
					var id2 := add1(pc, "room", int(by_id[a].floor_y))
					link(last, id2)
					last = id2
				link(last, hit, true)
				return

	func _goes_round(a: String, b: String) -> bool:
		var seen := {a: true}
		var q: Array = [a]
		while not q.is_empty():
			var c: String = q.pop_back()
			for e: Dictionary in edges:
				var o := String(e.b) if String(e.a) == c else (String(e.a) if String(e.b) == c else "")
				if o == "" or seen.has(o) or (c == a and o == b):
					continue
				if o == b:
					return true
				seen[o] = true
				q.append(o)
		return false

	func _drop_room(id: String) -> void:
		var b: Rect2i = by_id[id].block
		for y in range(b.position.y, b.end.y):
			for x in range(b.position.x, b.end.x):
				cell.erase(Vector2i(x, y))
		rooms = rooms.filter(func(o: Dictionary) -> bool: return String(o.id) != id)
		edges = edges.filter(func(e: Dictionary) -> bool: return String(e.a) != id and String(e.b) != id)
		by_id.erase(id)

	## The boss's box is smaller than its two-by-two block: it stands in line with the room he is reached from, so that the
	## way in is straight (a bend needs more rock between them than there is).
	func _line_up_boss() -> void:
		if boss == "" or not by_id.has(boss):
			return
		var r: Dictionary = by_id[boss]
		var b: Rect2i = r.block
		var done := {}
		var es := edges.duplicate()
		es.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.has("main") and not q.has("main"))
		for e: Dictionary in es:
			if bool(e.loop) or not (String(e.a) == boss or String(e.b) == boss):
				continue
			var o: Dictionary = by_id[e.b if String(e.a) == boss else e.a]
			var across := 2 - _axis_between(r, o)          # the axis along the shared side: 0 x, 2 z
			if done.has(across):
				# a second way in from that side, too far along for one door in line: the room spans its cells
				var i := 0 if across == 0 else 1
				if absi((r.c as Vector2i)[i] - (o.c as Vector2i)[i]) > (r.h as Vector2i)[i] - int(w_rng[1]) / 2 - 6:
					var full := (b.size[i] * pitch - min_gap) / 2
					var h2: Vector2i = r.h
					var c2: Vector2i = r.c
					h2[i] = full
					c2[i] = margin + b.position[i] * pitch + b.size[i] * pitch / 2
					r.h = h2
					r.c = c2
					r.lo = Vector3i(c2.x - h2.x, int((r.lo as Vector3i).y), c2.y - h2.y)
					r.hi = Vector3i(c2.x + h2.x, int((r.hi as Vector3i).y), c2.y + h2.y)
				continue
			done[across] = true
			var h: Vector2i = r.h
			var c: Vector2i = r.c
			if across == 0:
				var x0 := margin + b.position.x * pitch + min_gap / 2 + h.x
				var x1 := margin + b.end.x * pitch - min_gap / 2 - h.x
				if x1 > x0:
					c.x = clampi(int((o.c as Vector2i).x), x0, x1)
			else:
				var z0 := margin + b.position.y * pitch + min_gap / 2 + h.y
				var z1 := margin + b.end.y * pitch - min_gap / 2 - h.y
				if z1 > z0:
					c.y = clampi(int((o.c as Vector2i).y), z0, z1)
			r.c = c
			r.lo = Vector3i(c.x - h.x, int((r.lo as Vector3i).y), c.y - h.y)
			r.hi = Vector3i(c.x + h.x, int((r.hi as Vector3i).y), c.y + h.y)

	## Which edges are the main way (from the entry to the boss, and to the way down), and how wide each edge is. A
	## crawl is a rare thing off that way: one a level, never to the boss.
	func _grade_ways() -> void:
		var via := {entry: {}}
		var q: Array = [entry]
		while not q.is_empty():
			var cur: String = q.pop_front()
			for e: Dictionary in edges:
				if bool(e.loop):
					continue
				var o := String(e.b) if String(e.a) == cur else (String(e.a) if String(e.b) == cur else "")
				if o != "" and not via.has(o):
					via[o] = {e = e, from = cur}
					q.append(o)
		for goal: String in [boss, exit_down]:
			var at := goal
			while at != "" and via.has(at) and not (via[at] as Dictionary).is_empty():
				via[at].e["main"] = true
				at = via[at].from
		var crawls := 0
		for e: Dictionary in edges:
			if String(e.kind) == "crawl":
				var ok: bool = not e.has("main") and crawls < DungeonSpace.CRAWLS_PER_LEVEL and String(e.a) != boss and String(e.b) != boss
				ok = ok and int((by_id[e.a] as Dictionary).floor_y) == int((by_id[e.b] as Dictionary).floor_y)
				if ok:
					crawls += 1
				else:
					e.kind = "open"
					e.erase("w")
					e.erase("h")
			if not e.has("w"):
				e.w = R.ir(w_rng) if e.has("main") else R.ir(side_rng)

	func finish() -> Dictionary:
		connect_rest()
		_grow_boss()
		_second_way()
		_crop()
		if entry != "" and by_id.has(entry):
			_grade_ways()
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
			elif "great" in (r.tags as Array) or String(r.role) == "boss":
				# the tomb, the throne, the great den: the room fills its cells
				hx = maxi(hx, hx_max - R.i(0, 6))
				hz = maxi(hz, hz_max - R.i(0, 6))
				if String(r.role) == "boss":
					hx = mini(hx, maxi(R.ir(boss_rng), half_rng[1]))
					hz = mini(hz, maxi(R.ir(boss_rng), half_rng[1]))
					# walled in, it cuts a little into the rock round its cell: its neighbours stand back in theirs
					var least := maxi(DungeonSpace.BOSS_R + 6, mini(DungeonSpace.BOSS_R + 20 + int(K.get("lord_more", 0)), pitch / 2 - 8)) if K.has("lord_h") else DungeonSpace.BOSS_R + 6      # cloud DB: LordHalls
					hx = maxi(hx, least)
					hz = maxi(hz, least)
					hx_max = maxi(hx_max, hx)
					hz_max = maxi(hz_max, hz)
			if String(r.shape) in ["chasm", "cistern"] or (r.features as Array).any(func(f: Dictionary) -> bool: return String(f.id) in ["lake", "lava", "chasm_edge", "chasm_bridge"]):
				hx = hx_max                   # room for the fight and for what lies round it
				hz = hz_max
			if String(r.shape) in ["round", "octagon", "tower"] and b.size.x != b.size.y:
				r.shape = "rect"          # a long block keeps its length: a round room in it would be a closet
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
			if String(r.role) == "boss":
				ch = maxi(ch, DungeonSpace.BOSS_H)      # cloud DB: a great body stands to its full height in its hall
			var fy := int(r.floor_y)
			if String(r.role) == "boss":             # a lord stands up in it (creatures: the tallest of them needs 4.8 m)
				ch = maxi(ch, int(K.get("boss_ceil", BOSS_CEIL)))
				if K.has("lord_h"):
					r["lord_h"] = int(K.lord_h)      # cloud DB: the air over the floor he is fought on (LordHalls.kind)
			ch = mini(ch, size_y - 8 - fy)
			r.c = Vector2i(cx, cz)
			r.h = Vector2i(hx, hz)
			r.lo = Vector3i(cx - hx, fy, cz - hz)
			r.hi = Vector3i(cx + hx, fy + ch, cz + hz)
		_line_up_boss()
		# 2. floors: a child that cannot reach its parent's tier by a straight stair takes the parent's floor
		_fix_floors()
		# 3. corridors
		var out_edges: Array = []
		var k := 0
		laid = []
		room_rects = {}
		for r: Dictionary in rooms:
			var lo: Vector3i = r.lo
			var hi: Vector3i = r.hi
			room_rects[r.id] = Rect2i(lo.x, lo.z, hi.x - lo.x, hi.z - lo.z)
		# tree edges are laid first (they must have a corridor), loops fit round them; then corridors that still
		# run too close to another are laid again round everything else, a loop with no clear line is left out,
		# and a tree edge with none is replaced by another way into the rooms it served
		var paths := {}
		for pass_loop: bool in [false, true]:
			for ei in edges.size():
				var e: Dictionary = edges[ei]
				if bool(e.loop) != pass_loop:
					continue
				var p := _path(by_id[e.a], by_id[e.b], e)
				paths[ei] = p
				if not p.is_empty():
					laid.append({ei = ei, path = p.path, w = int(e.get("w", p.w)), a = String(e.a), b = String(e.b)})
		for rnd in 3:
			var any := false
			for ei in edges.size():
				if not _clashes(ei):
					continue
				any = true
				var e: Dictionary = edges[ei]
				var keep: Dictionary = paths[ei]
				_unlay(ei)
				var e2 := e.duplicate()
				e2["w"] = int(e.get("w", keep.w))
				var c := _path(by_id[e.a], by_id[e.b], e2, true)
				if not c.is_empty():
					paths[ei] = c
				elif bool(e.loop) or rnd == 2:
					paths[ei] = {} if bool(e.loop) else keep
				else:
					paths[ei] = keep
				if not (paths[ei] as Dictionary).is_empty():
					laid.append({ei = ei, path = paths[ei].path, w = int(e2.w), a = String(e.a), b = String(e.b)})
			if not any:
				break
		for ei in edges.size():
			if not bool(edges[ei].loop) and ((paths[ei] as Dictionary).is_empty() or _clashes(ei)):
				_reconnect(ei, paths)              # no clear line, or none at all: another way in to what lies behind it
		for ei in edges.size():
			var e: Dictionary = edges[ei]
			var p: Dictionary = paths.get(ei, {})
			if p.is_empty():
				if bool(e.loop) or bool(e.get("drop", false)):
					continue
				push_error("SiteLayouts: no corridor for tree edge %s-%s" % [e.a, e.b])
				continue
			var w := int(e.get("w", 0))
			var ed := {id = "%sE%02d" % [prefix, k], a = e.a, b = e.b, kind = String(e.kind), w = int(p.w),
				h = int(e.get("h", corridor_h)), path = p.path, lock = "", loop = bool(e.loop), main = e.has("main")}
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
			if r.has("lord_h"):
				rooms_out[r.id]["lord_h"] = r.lord_h
		return {size = size, rooms = rooms_out, edges = out_edges, entry = entry, exit_down = exit_down, boss = boss,
			cols = cols, rows = rows, pitch = pitch, floors = floors.duplicate(), variant = variant}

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
				if String(e.a) == cur:
					o = e.b
				elif String(e.b) == cur:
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
	## A floor change rides on the straight run as a stair (rise 4 per going 6, 6-voxel landings). Corridors of
	## different edges keep apart (SiteLayouts.corridors_clash): when the first choice would run within
	## (w_a + w_b) / 2 + min_rock of a corridor already laid, other door points and jog lines are tried; a loop with
	## no clear line is left out, a tree edge keeps its first choice (the lint reports it).
	func _clashes(ei: int) -> bool:
		var me: Dictionary = {}
		for o: Dictionary in laid:
			if int(o.ei) == ei:
				me = o
		if me.is_empty():
			return false
		for o: Dictionary in laid:
			if int(o.ei) == ei:
				continue
			if SiteLayouts.corridors_clash(me.path, int(me.w), String(me.a), String(me.b), o.path, int(o.w), String(o.a), String(o.b), room_rects, min_rock):
				return true
		return false

	func _unlay(ei: int) -> void:
		laid = laid.filter(func(o: Dictionary) -> bool: return int(o.ei) != ei)

	## A tree edge whose corridor cannot keep clear: a loop already laid across the cut becomes the way through, else
	## a new clear corridor between two touching rooms either side of it; failing both the edge stays as it is.
	func _reconnect(ei: int, paths: Dictionary) -> void:
		var reached := {entry: true}
		var q: Array = [entry]
		while not q.is_empty():
			var cur: String = q.pop_front()
			for ej in edges.size():
				if ej == ei or (paths.get(ej, {}) as Dictionary).is_empty() or bool(edges[ej].get("drop", false)):
					continue
				var e: Dictionary = edges[ej]
				var o := ""
				if String(e.a) == cur:
					o = e.b
				elif String(e.b) == cur:
					o = e.a
				if o != "" and not reached.has(o):
					reached[o] = true
					q.append(o)
		for ej in edges.size():
			var e: Dictionary = edges[ej]
			if ej == ei or not bool(e.loop) or (paths.get(ej, {}) as Dictionary).is_empty():
				continue
			if reached.has(e.a) != reached.has(e.b) and not _clashes(ej):
				e.loop = false
				if String(e.kind) == "crawl":
					e.kind = "open"
					e.w = int(side_rng[0])
					e.erase("h")
				edges[ei]["drop"] = true
				_unlay(ei)
				return
		var ids: Array = reached.keys()
		ids.sort()
		for id: String in ids:
			for nb: String in neighbours(id):
				if reached.has(nb) or has_edge(id, nb):
					continue
				var ne := {a = id, b = nb, loop = false, kind = "open", w = R.ir(w_rng)}
				var c := _path(by_id[id], by_id[nb], ne, true)
				if c.is_empty():
					continue
				edges[ei]["drop"] = true
				_unlay(ei)
				edges.append(ne)
				paths[edges.size() - 1] = c
				laid.append({ei = edges.size() - 1, path = c.path, w = int(c.w), a = id, b = nb})
				return

	func _path(a: Dictionary, b: Dictionary, e: Dictionary, strict := false) -> Dictionary:
		var w := R.ir(w_rng) if not e.has("w") else int(e.w)
		if int(a.floor_y) != int(b.floor_y):
			w = mini(w, int(w_rng[0]))        # a stair is no wider than the floor fix-up tried it at
		w = maxi(w, MIN_W)
		var first := _path_try(a, b, w, -1.0, -1.0, -1.0, false, false)
		if not first.is_empty() and _clear(first, a, b):
			return first
		var fw := _path_try(a, b, w, -1.0, -1.0, -1.0, true, false)
		if not fw.is_empty() and _clear(fw, a, b):
			return fw
		var ts: Array = [0.5, 0.0, 1.0, 0.25, 0.75]
		var ms: Array = [0.0, 1.0, 0.5, 0.25, 0.75]
		var any_way := {}                 # a tree edge takes a way that runs close to another before it takes none
		for wide: bool in [false, true]:
			for ta: float in ts:
				var c := _path_try(a, b, w, ta, ta, -1.0, wide, false)
				if not c.is_empty() and _clear(c, a, b):
					return c
				if any_way.is_empty():
					any_way = c
			for ta: float in ts:
				for tb: float in ts:
					for tm: float in ms:
						var c2 := _path_try(a, b, w, ta, tb, tm, wide, true)
						if not c2.is_empty() and _clear(c2, a, b):
							return c2
						if any_way.is_empty():
							any_way = c2
		if bool(e.loop) or strict:
			return {}
		return first if not first.is_empty() else (fw if not fw.is_empty() else any_way)

	## True when `c` (a candidate path of width c.w between rooms a and b) cuts no other room and keeps clear of the
	## corridors laid so far.
	func _clear(c: Dictionary, a: Dictionary, b: Dictionary) -> bool:
		var pts: Array = c.path
		var half := int(c.w) / 2
		for k in range(1, pts.size()):
			var p0: Vector3i = pts[k - 1]
			var p1: Vector3i = pts[k]
			var blo := Vector2i(mini(p0.x, p1.x), mini(p0.z, p1.z))
			var bhi := Vector2i(maxi(p0.x, p1.x), maxi(p0.z, p1.z))
			if p0.x == p1.x:
				blo.x -= half
				bhi.x += half
			else:
				blo.y -= half
				bhi.y += half
			for r: Dictionary in rooms:
				if String(r.id) == String(a.id) or String(r.id) == String(b.id):
					continue
				var lo: Vector3i = r.lo
				var hi: Vector3i = r.hi
				if blo.x < hi.x + 2 and lo.x - 2 < bhi.x and blo.y < hi.z + 2 and lo.z - 2 < bhi.y:
					return false
		for o: Dictionary in laid:
			if (String(o.a) == String(a.id) and String(o.b) == String(b.id)) or (String(o.a) == String(b.id) and String(o.b) == String(a.id)):
				continue
			if SiteLayouts.corridors_clash(pts, int(c.w), String(a.id), String(b.id), o.path, int(o.w), String(o.a), String(o.b), room_rects, min_rock):
				return false
		return true

	## One candidate line. ta / tb: the door point along a's / b's door span (0..1; < 0 the default choice), tm the
	## jog line across the gap (0 next to a, 1 next to b; < 0 the default), wide: door spans of the whole wall (the
	## throat carves through to the room centre), jog: a Z jog even where the spans overlap.
	func _path_try(a: Dictionary, b: Dictionary, w: int, ta: float, tb: float, tm: float, wide: bool, jog: bool) -> Dictionary:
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
		var sha := "rect" if wide else String(a.shape)
		var shb := "rect" if wide else String(b.shape)
		if ax == 0:
			dir = 1 if cb.x > ca.x else -1
			pa = ca.y
			pb = cb.y
			sa = door_span(sha, ha.y, w)
			sb = door_span(shb, hb.y, w)
			wa = ca.x + dir * ha.x
			wb = cb.x - dir * hb.x
		else:
			dir = 1 if cb.y > ca.y else -1
			pa = ca.x
			pb = cb.x
			sa = door_span(sha, ha.x, w)
			sb = door_span(shb, hb.x, w)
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
		if lo <= hi and not jog:
			var p := clampi((pa + pb) / 2, lo, hi)
			if ta >= 0.0:
				p = lo + int(round((hi - lo) * ta))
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
			if ta >= 0.0:
				qa = pa - sa + int(round(2 * sa * ta))
			if tb >= 0.0:
				qb = pb - sb + int(round(2 * sb * tb))
			if qa == qb:
				return {} if jog else {path = [_pt(ax, wa, qa, ya), _pt(ax, wb, qb, yb)], w = w}
			# the jog hugs the room whose block spans the jog (the larger across), where only rock can lie
			var ba: Rect2i = a.block
			var bb: Rect2i = b.block
			var span_a := ba.size.y if ax == 0 else ba.size.x
			var span_b := bb.size.y if ax == 0 else bb.size.x
			var mid := wa + dir * (gap / 2)
			if tm >= 0.0:
				mid = wa + dir * (w / 2 + 4 + int(round((gap - w - 8) * tm)))
			elif span_a > span_b:
				mid = wa + dir * (w / 2 + 4)
			elif span_b > span_a:
				mid = wb - dir * (w / 2 + 4)
			pts = [_pt(ax, wa, qa, ya), _pt(ax, mid, qa, ya), _pt(ax, mid, qb, ya), _pt(ax, wb, qb, yb)]
		return {path = pts, w = w}

	static func _pt(ax: int, along: int, across: int, y: int) -> Vector3i:
		return Vector3i(along, y, across) if ax == 0 else Vector3i(across, y, along)


# ------------------------------------------------------------------------------------------------ corridor clearance

## True when two corridors (centreline paths and clear widths, the rooms they join) leave less than `clear` of rock
## between their bodies (straight across, or corner to corner). At a room both end at: the parts inside its box (grown by 2) are not counted, and two
## corridors leaving it through different walls may meet at its corner; through the same wall they keep the full
## distance apart. Seen from above (xz), so corridors on two floors are kept apart too. `rects`: room id -> Rect2i
## (xz of the room box).
static func corridors_clash(pa: Array, wa: int, a0: String, a1: String, pb: Array, wb: int, b0: String, b1: String, rects: Dictionary, clear: int) -> bool:
	# far apart as wholes: nothing to look at
	var reach := (wa + wb) / 2 + clear
	var amin := Vector2i(1 << 20, 1 << 20)
	var amax := -amin
	for q: Vector3i in pa:
		amin = Vector2i(mini(amin.x, q.x), mini(amin.y, q.z))
		amax = Vector2i(maxi(amax.x, q.x), maxi(amax.y, q.z))
	var bmin := Vector2i(1 << 20, 1 << 20)
	var bmax := -bmin
	for q: Vector3i in pb:
		bmin = Vector2i(mini(bmin.x, q.x), mini(bmin.y, q.z))
		bmax = Vector2i(maxi(bmax.x, q.x), maxi(bmax.y, q.z))
	if amin.x - bmax.x >= reach or bmin.x - amax.x >= reach or amin.y - bmax.y >= reach or bmin.y - amax.y >= reach:
		return false
	var cut: Array = []
	var free_pairs := {}
	for rid: String in [a0, a1]:
		if not (rid == b0 or rid == b1) or not rects.has(rid):
			continue
		cut.append((rects[rid] as Rect2i).grow(2))
		var ia := 0 if rid == a0 else pa.size() - 2
		var ib := 0 if rid == b0 else pb.size() - 2
		var da := _out_dir(pa, rid == a0)
		var db := _out_dir(pb, rid == b0)
		if da != db:
			free_pairs[Vector2i(ia, ib)] = true
	var sa := _segs(pa, cut)
	var sb := _segs(pb, cut)
	var hw := (wa + wb) / 2
	for x: Array in sa:
		var xa: Vector2i = x[0]
		var xb: Vector2i = x[1]
		for y: Array in sb:
			if free_pairs.has(Vector2i(int(x[2]), int(y[2]))):
				continue
			var ya: Vector2i = y[0]
			var yb: Vector2i = y[1]
			# the rock between the two corridor bodies: straight across, or corner to corner
			var gx := maxi(xa.x - yb.x, ya.x - xb.x) - hw
			var gz := maxi(xa.y - yb.y, ya.y - xb.y) - hw
			if gx >= clear or gz >= clear:
				continue
			if gx > 0 and gz > 0 and gx * gx + gz * gz >= clear * clear:
				continue
			return true
	return false


## The xz direction a path leaves its room by (from its first point when `at_start`, else from its last).
static func _out_dir(path: Array, at_start: bool) -> Vector2i:
	var p: Vector3i = path[0] if at_start else path[path.size() - 1]
	var q: Vector3i = path[1] if at_start else path[path.size() - 2]
	return Vector2i(signi(q.x - p.x), signi(q.z - p.z))


## The xz segments of a corridor centreline ([lo, hi] corners, axis-aligned, segment index), less the parts inside
## `cut` rects.
static func _segs(path: Array, cut: Array) -> Array:
	var out: Array = []
	for i in range(path.size() - 1):
		var p: Vector3i = path[i]
		var q: Vector3i = path[i + 1]
		var pieces: Array = [[Vector2i(mini(p.x, q.x), mini(p.z, q.z)), Vector2i(maxi(p.x, q.x), maxi(p.z, q.z))]]
		for r: Rect2i in cut:
			var nxt: Array = []
			for pc: Array in pieces:
				nxt.append_array(_clip(pc[0], pc[1], r))
			pieces = nxt
		for pc: Array in pieces:
			out.append([pc[0], pc[1], i])
	return out


static func _clip(a: Vector2i, b: Vector2i, r: Rect2i) -> Array:
	if a.y == b.y:
		if a.y < r.position.y or a.y >= r.end.y or b.x < r.position.x or a.x >= r.end.x:
			return [[a, b]]
		var out: Array = []
		if a.x < r.position.x:
			out.append([a, Vector2i(r.position.x - 1, a.y)])
		if b.x >= r.end.x:
			out.append([Vector2i(r.end.x, a.y), b])
		return out
	if a.x < r.position.x or a.x >= r.end.x or b.y < r.position.y or a.y >= r.end.y:
		return [[a, b]]
	var out2: Array = []
	if a.y < r.position.y:
		out2.append([a, Vector2i(a.x, r.position.y - 1)])
	if b.y >= r.end.y:
		out2.append([Vector2i(a.x, r.end.y), b])
	return out2


# ------------------------------------------------------------------------------------------------ styles

const UP := Vector2i(0, -1)
const DOWN := Vector2i(0, 1)
const EAST := Vector2i(1, 0)
const WEST := Vector2i(-1, 0)


static func _fl(L: Lay, i: int) -> int:
	return int(L.floors[clampi(i, 0, L.floors.size() - 1)])


static func _pos(L: Lay, id: String) -> Vector2i:
	return (L.room(id).block as Rect2i).position


static func _adj(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


## Single cells in order as one walk of rooms, linked in turn; the first `split` on the upper tier (when the kind has
## one). The first room is the entrance (and the level entry) unless `parent` is given, which it then hangs off.
static func _walk(L: Lay, cells: Array, split: int, parent := "", role := "hall") -> Array:
	var ids: Array = []
	var two := L.floors.size() > 1
	for i in cells.size():
		var fy := _fl(L, 1) if (two and i < split) else _fl(L, 0)
		var first := i == 0 and parent == ""
		var id := L.add1(cells[i], "entrance" if first else role, fy)
		if first:
			L.entry = id
		elif i == 0:
			L.link(parent, id)
		else:
			L.link(ids[i - 1], id)
		ids.append(id)
	return ids


## The way of travel at walk room `i` (toward the next room; the last room keeps the way it came).
static func _dir_at(L: Lay, walk: Array, i: int) -> Vector2i:
	var d := Vector2i.ZERO
	if i + 1 < walk.size():
		d = _pos(L, walk[i + 1]) - _pos(L, walk[i])
	elif i > 0:
		d = _pos(L, walk[i]) - _pos(L, walk[i - 1])
	if d.x != 0 and d.y != 0:
		d = Vector2i(0, d.y)
	return Vector2i(signi(d.x), signi(d.y)) if d != Vector2i.ZERO else UP


## Side chambers off a walk (never off its first room), at uneven spacing and of uneven length (1..reach). `mode`:
## 0 both flanks, 2 each transept picks one flank or both, +1 / -1 only the right / left of the way.
static func _flanks(L: Lay, walk: Array, n: int, mode: int, reach: int, role := "room") -> Array:
	var made: Array = []
	if reach <= 0:
		return made
	var idx: Array = []
	for i in range(1, walk.size()):
		idx.append(i)
	for rnd in 3:
		if L.rooms.size() >= n:
			break
		var added := false
		for i: int in L.R.shuffled(idx):
			if L.rooms.size() >= n:
				break
			if rnd == 0 and L.R.chance(0.3):
				continue
			var sid: String = walk[i]
			var d := _dir_at(L, walk, i)
			var sides: Array = [mode]
			if mode == 0:
				sides = [1, -1]
			elif mode == 2:
				sides = L.R.pick([[1], [-1], [1, -1], [1, -1]])
			for s: int in sides:
				var ln := mini(L.R.i(1, reach), n - L.rooms.size())
				if ln <= 0:
					break
				var perp := Vector2i(-d.y, d.x) * s
				var got := L.chain(sid, _pos(L, sid) + perp, perp, ln, role)
				if not got.is_empty():
					added = true
					made.append_array(got)
		if not added and rnd > 0:
			break
	return made


## Cells of the border of `r` in cyclic order (clockwise from the top-left corner).
static func _ring_cells(r: Rect2i) -> Array:
	var out: Array = []
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x - 1
	var y1 := r.end.y - 1
	for x in range(x0, x1 + 1):
		out.append(Vector2i(x, y0))
	for y in range(y0 + 1, y1 + 1):
		out.append(Vector2i(x1, y))
	for x in range(x1 - 1, x0 - 1, -1):
		out.append(Vector2i(x, y1))
	for y in range(y1 - 1, y0, -1):
		out.append(Vector2i(x0, y))
	return out


## An arc of up to `k` cells of the cyclic `ring` around index `g`, grown both ways at a random balance (it stops at
## rock, a room or the grid edge); linked in order, the ring closed (a loop) when every cell is taken. `gate_id` is
## an existing room standing on ring[g]. Returns {ids {ring index: id}, dist {id: steps from the gate}}.
static func _arc(L: Lay, ring: Array, g: int, k: int, role: String, fy: int, gate_id := "") -> Dictionary:
	var m := ring.size()
	var ids := {}
	var dist := {}
	if gate_id == "":
		if not L.is_free(ring[g]):
			return {ids = ids, dist = dist}
		gate_id = L.add1(ring[g], role, fy)
	ids[g] = gate_id
	dist[gate_id] = 0
	var a := 1
	var b := 1
	var open_a := true
	var open_b := true
	var bias := 0.2 + L.R.f() * 0.6
	var left := k - 1
	while left > 0 and (open_a or open_b) and ids.size() < m:
		var go_a := open_a and (not open_b or L.R.f() < bias)
		var step := a if go_a else -b
		var ri := posmod(g + step, m)
		var pi := posmod(g + (step - 1 if go_a else step + 1), m)
		if ids.has(ri) or not L.is_free(ring[ri]) or not _adj(ring[pi], ring[ri]):
			if go_a:
				open_a = false
			else:
				open_b = false
			continue
		var id := L.add1(ring[ri], role, fy)
		L.link(ids[pi], id)
		ids[ri] = id
		dist[id] = absi(step)
		if go_a:
			a += 1
		else:
			b += 1
		left -= 1
	if ids.size() == m and m > 2:
		L.link(ids[posmod(g + a - 1, m)], ids[posmod(g - b + 1, m)], true)
	return {ids = ids, dist = dist}


## The arc room beside `target` farthest along the arc from its gate (ties at random); "" when none touches it.
static func _far_door(L: Lay, arc: Dictionary, target: String) -> String:
	var best: Array = []
	var bd := -1
	var ids: Array = (arc.dist as Dictionary).keys()
	ids.sort()
	for id: String in ids:
		if not L.neighbours(id).has(target):
			continue
		var d := int(arc.dist[id])
		if d > bd:
			bd = d
			best = [id]
		elif d == bd:
			best.append(id)
	return String(L.R.pick(best)) if not best.is_empty() else ""


## Barrow: a processional way from the forecourt to the end chamber, burial chambers off its flanks, the first part
## of the way on the upper tier so it steps down toward the dead. Variants (site_rules.json styles.axial.variants):
## long_barrow (one straight spine, transepts at uneven spacing and length, sometimes a great end chamber),
## dog_leg (the way bends twice), one_flank (chambers on one side only), twin_passage (two passage graves from one
## forecourt), ring_mound (a ring passage round the central mound chamber), court_cairn (a wide forecourt with
## flanking cists, then a gallery of chambers in series). Any of them may keep a collapsed spur.
static func _axial(L: Lay) -> void:
	var n := L.n()
	var d := {}
	match L.variant:
		"dog_leg": d = _axial_dog_leg(L, n)
		"one_flank": d = _axial_one_flank(L, n)
		"twin_passage": d = _axial_twin(L, n)
		"ring_mound": d = _axial_ring(L, n)
		"court_cairn": d = _axial_court(L, n)
		_: d = _axial_long(L, n)
	L.jitter_along = 0.0
	var spine: Array = d.spine
	var head: String = d.end if String(d.end) != "" else String(spine[spine.size() - 1])
	if L.rooms.size() < n:
		L.fill(n, "room", [L.entry, head])
	if L.rooms.size() < n:
		L.fill(n, "room", [head])
	# a collapsed spur: a crawl through fallen stones to a dead chamber
	if L.R.chance(0.3):
		var ids: Array = L.by_id.keys()
		ids.sort()
		for id: String in L.R.shuffled(ids):
			if id == L.entry or id == head or spine.has(id):
				continue
			var fr := L.free_around(id)
			if fr.is_empty():
				continue
			var sp := L.add1(L.R.pick(fr), "side", int(L.room(id).floor_y))
			(L.room(sp).tags as Array).append("collapsed")
			var e := L.link(id, sp)
			e.kind = "crawl"
			e.w = DungeonSpace.CRAWL_W
			e.h = DungeonSpace.CRAWL_H
			break
	if not bool(L.ctx.last):
		L.exit_down = head
		L.room(head).role = "stair_down"
	else:
		L.boss = head
		L.room(head).role = "boss"
	# a few side galleries join neighbouring chambers (loops), never through the end chamber
	L.loops(float(L.ctx.loop_ratio) * 0.5, [L.boss, L.entry, L.exit_down])


static func _axial_long(L: Lay, n: int) -> Dictionary:
	var big_end := n >= 6 and L.R.chance(0.75 if bool(L.ctx.last) else 0.35)
	var cols := L.cap(5 if (n > 8 or L.R.chance(0.35)) else 3)
	var room_rows := L.max_cells - (1 if big_end else 0)
	var lo := clampi(int(ceil(float(n - (1 if big_end else 0)) / cols)), 2, room_rows)
	var hi := clampi(int(ceil(n * 0.6)), lo, room_rows)
	var slen := L.R.i(lo, hi)
	L.grid(cols, slen + (1 if big_end else 0))
	var mid := cols / 2
	var cells: Array = []
	for i in slen:
		cells.append(Vector2i(mid, L.rows - 1 - i))
	var spine := _walk(L, cells, L.R.i(1, maxi(1, slen - 1)))
	var end_id := ""
	if big_end:
		var w: int = L.R.pick([1, 3]) if cols >= 3 else 1
		end_id = L.add(Rect2i(Vector2i(mid - w / 2, 0), Vector2i(w, 1)), "room", _fl(L, 0))
		(L.room(end_id).tags as Array).append("great")
		L.link(spine[spine.size() - 1], end_id)
	_flanks(L, spine, n, 2, mid)
	return {spine = spine, end = end_id}


static func _axial_dog_leg(L: Lay, n: int) -> Dictionary:
	var cols := L.cap(L.R.i(4, 5))
	var rows := L.cap(L.R.i(4, 5))
	L.grid(cols, rows)
	var t: int = L.R.pick([1, -1])
	var x := L.R.i(0, 1) if t > 0 else cols - 1 - L.R.i(0, 1)
	var y := rows - 1
	var cells: Array = [Vector2i(x, y)]
	for k in L.R.i(1, rows - 2):
		y -= 1
		cells.append(Vector2i(x, y))
	var room_x := (cols - 1 - x) if t > 0 else x
	for k in L.R.i(1, clampi(room_x, 1, 3)):
		x += t
		cells.append(Vector2i(x, y))
	for k in L.R.i(1, maxi(1, y)):
		if y <= 0:
			break
		y -= 1
		cells.append(Vector2i(x, y))
	cells = cells.slice(0, mini(cells.size(), maxi(3, n - 1)))
	var spine := _walk(L, cells, L.R.i(1, cells.size() - 1))
	_flanks(L, spine, n, 2, 2)
	return {spine = spine, end = ""}


static func _axial_one_flank(L: Lay, n: int) -> Dictionary:
	var cols := L.cap(L.R.i(2, 4))
	var s: int = L.R.pick([1, -1])
	var x := 0 if s > 0 else cols - 1
	var lo := clampi(int(ceil(float(n) / cols)), 2, L.max_cells)
	var slen := L.R.i(lo, clampi(int(ceil(n * 0.6)), lo, L.max_cells))
	L.grid(cols, slen)
	var cells: Array = []
	for i in slen:
		cells.append(Vector2i(x, slen - 1 - i))
	var spine := _walk(L, cells, L.R.i(1, maxi(1, slen - 1)))
	_flanks(L, spine, n, s, cols - 1)
	return {spine = spine, end = ""}


static func _axial_twin(L: Lay, n: int) -> Dictionary:
	var cols := L.cap(3 if (n < 10 or L.R.chance(0.4)) else 5)
	var rows := L.cap(L.R.i(3, 5))
	L.grid(cols, rows)
	var a := 0 if cols < 5 else 1
	var b := a + 2
	var fc := L.add(Rect2i(Vector2i(a, rows - 1), Vector2i(3, 1)), "entrance", _fl(L, 1))
	L.entry = fc
	(L.room(fc).tags as Array).append("forecourt")
	var la := L.R.i(1, rows - 1)
	var lb := L.R.i(1, rows - 1)
	var ca: Array = []
	var cb: Array = []
	for i in la:
		ca.append(Vector2i(a, rows - 2 - i))
	for i in lb:
		cb.append(Vector2i(b, rows - 2 - i))
	var pa := _walk(L, ca, L.R.i(0, la - 1), fc)
	var pb := _walk(L, cb, L.R.i(0, lb - 1), fc)
	var long_p := pa if la >= lb else pb
	var short_p := pb if la >= lb else pa
	(L.room(short_p[short_p.size() - 1]).tags as Array).append("great")
	if cols >= 5:
		_flanks(L, pa, n, -1, 1)
		_flanks(L, pb, n, 1, 1)
	var spine: Array = [fc]
	spine.append_array(long_p)
	return {spine = spine, end = ""}


static func _axial_ring(L: Lay, n: int) -> Dictionary:
	var opts: Array = ["small"]
	if L.max_cells >= 5 and n >= 7:
		opts.append("wide")
		opts.append("mound2")
	var o: String = L.R.pick(opts)
	var mound_r := Rect2i(1, 1, 1, 1)
	var ring_r := Rect2i(0, 0, 3, 3)
	var gate := Vector2i(1, 3)
	match o:
		"wide":
			L.grid(5, 5)
			mound_r = Rect2i(2, 2, 1, 1)
			ring_r = Rect2i(1, 1, 3, 3)
			gate = Vector2i(2, 4)
		"mound2":
			L.grid(4, 5)
			mound_r = Rect2i(1, 1, 2, 2)
			ring_r = Rect2i(0, 0, 4, 4)
			gate = Vector2i(L.R.i(1, 2), 4)
		_:
			L.grid(3, 4)
	var hi := _fl(L, 1)
	L.entry = L.add1(gate, "entrance", hi)
	var mound := L.add(mound_r, "room", _fl(L, 0))
	(L.room(mound).tags as Array).append("great")
	L.room(mound).shape = "round" if mound_r.size.x == 1 else ""
	var ring := _ring_cells(ring_r)
	var g := ring.find(gate + UP)
	var k := clampi(L.R.i(3, ring.size()), 2, maxi(2, n - 2))
	var arc := _arc(L, ring, g, k, "hall", hi)
	L.link(L.entry, arc.ids[g])
	var door := _far_door(L, arc, mound)
	if door == "":
		door = String(arc.ids[g])
	L.link(door, mound)
	var ring_ids: Array = (arc.ids as Dictionary).values()
	ring_ids.sort()
	if L.rooms.size() < n:
		L.fill(n, "room", [L.entry, mound], ring_ids)
	return {spine = [L.entry, arc.ids[g], door], end = mound}


static func _axial_court(L: Lay, n: int) -> Dictionary:
	var cols := L.cap(5)
	var rows := L.cap(L.R.i(3, 5))
	L.grid(cols, rows)
	var fw := 3 if cols >= 5 else maxi(1, cols - 2)
	var x0 := (cols - fw) / 2
	var hi := _fl(L, 1)
	var fc := L.add(Rect2i(Vector2i(x0, rows - 1), Vector2i(fw, 1)), "entrance", hi)
	L.entry = fc
	(L.room(fc).tags as Array).append("forecourt")
	for x: int in [x0 - 1, x0 + fw]:
		if x >= 0 and x < cols and L.R.chance(0.75):
			L.link(fc, L.add1(Vector2i(x, rows - 1), "side", hi))
	var gx := x0 + fw / 2 + (L.R.i(-1, 1) if fw == 3 else 0)
	var glen := L.R.i(2, rows - 1)
	var cells: Array = []
	for i in glen:
		cells.append(Vector2i(gx, rows - 2 - i))
	var gal := _walk(L, cells, L.R.i(0, glen - 1), fc)
	var walk: Array = [fc]
	walk.append_array(gal)
	_flanks(L, walk, n, 2, 1)
	return {spine = walk, end = ""}


## Catacomb: a dense lattice of narrow galleries meeting at niche crossings, chapels on merged cells, many loops.
## Variants: block (a compact square), long (galleries twice as long as wide), cross_plan (the corners left in the
## rock), ring (galleries round a core of solid rock), nave (a long central gallery hall with the lattice both sides).
static func _lattice(L: Lay) -> void:
	var n := L.n()
	var v := L.variant
	var cols := 3
	var rows := 3
	match v:
		"long":
			var lng := maxi(3, int(ceil(sqrt(float(n) * 2.4))))
			var sht := maxi(2, int(ceil(float(n) * 1.25 / lng)))
			if L.R.chance(0.5):
				cols = lng
				rows = sht
			else:
				cols = sht
				rows = lng
		"cross_plan":
			cols = maxi(4, int(ceil(sqrt(float(n) * 1.7))))
			rows = cols + L.R.i(-1, 0)
		"ring":
			cols = maxi(4, int(ceil(sqrt(float(n) * 1.5))) + 1)
			rows = maxi(4, cols + L.R.i(-1, 0))
		_:
			var side := maxi(3, int(ceil(sqrt(float(n) * 1.15))))
			cols = side + L.R.i(-1, 1)
			rows = maxi(3, int(ceil(float(n) / maxi(cols, 2))) + 1)
	L.grid(L.cap(maxi(cols, 2)), L.cap(maxi(rows, 2)))
	L.jitter_along = 0.15
	if v == "cross_plan":
		var kx := maxi(1, L.cols / 3)
		var ky := maxi(1, L.rows / 3)
		for y in L.rows:
			for x in L.cols:
				var cx := x < kx or x >= L.cols - kx
				var cy := y < ky or y >= L.rows - ky
				if cx and cy:
					L.blocked[Vector2i(x, y)] = true
	elif v == "ring" and L.cols >= 4 and L.rows >= 4:
		for y in range(1 + (1 if L.rows >= 6 else 0), L.rows - 1 - (1 if L.rows >= 6 else 0)):
			for x in range(1 + (1 if L.cols >= 6 else 0), L.cols - 1 - (1 if L.cols >= 6 else 0)):
				L.blocked[Vector2i(x, y)] = true
	var bottom: Array = []
	for x in L.cols:
		if L.is_free(Vector2i(x, L.rows - 1)):
			bottom.append(Vector2i(x, L.rows - 1))
	var start: Vector2i = L.R.pick(bottom) if not bottom.is_empty() else Vector2i(0, L.rows - 1)
	L.entry = L.add1(start, "entrance")
	if v == "nave" and L.rows >= 3:
		var cells: Array = []
		for k in range(1, L.R.i(2, L.rows - 1) + 1):
			cells.append(start + UP * k)
		var ln := 0
		for c: Vector2i in cells:
			if L.is_free(c):
				ln += 1
			else:
				break
		if ln > 0:
			var top: Vector2i = start + UP * ln
			var nave := L.add(Rect2i(top, Vector2i(1, ln)), "hall")
			L.room(nave).shape = "hall"
	# chapels: merged 2x2 or 2x1 blocks, placed away from the entrance
	var chapels := clampi(L.R.i(0, n / 10 + 1), 0, 3)
	for k in chapels:
		for t in 12:
			var sz: Vector2i = L.R.pick([Vector2i(2, 2), Vector2i(2, 1), Vector2i(1, 2)])
			var c := Vector2i(L.R.i(0, maxi(0, L.cols - sz.x)), L.R.i(0, maxi(0, L.rows - 1 - sz.y)))
			var b := Rect2i(c, sz)
			if L.block_free(b) and b.end.y <= L.rows - 1:
				L.add(b, "room")
				break
	# fill outward from the stair, nearest cells first: a compact block of galleries, rich in cross-links
	var order: Array = []
	for y in L.rows:
		for x in L.cols:
			var c := Vector2i(x, y)
			if L.is_free(c):
				order.append([float(absi(c.x - start.x) + absi(c.y - start.y)) + L.R.f() * 1.5, c])
	order.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for pass_i in 2:
		for it: Array in order:
			if L.rooms.size() >= n:
				break
			var c: Vector2i = it[1]
			var touching := false
			for d: Vector2i in [EAST, WEST, DOWN, UP]:
				if L.cell.has(c + d):
					touching = true
			if touching and L.is_free(c):
				L.add1(c, "junction")
	if L.rooms.size() < n:
		L.grow(L.entry, n, "junction")
	for r: Dictionary in L.rooms:
		if String(r.role) == "room" and not _touches(L, String(r.id)):
			L.room(String(r.id)).role = "junction"
	if L.R.chance(0.5):
		L.tree(L.entry, true)
	else:
		L.tree_prim(L.entry)
	# a chapel the galleries never reached is dropped and the lattice grown on instead
	L.connect_rest()
	if L.rooms.size() < n:
		L.fill(n, "junction", [L.entry])
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.9), [L.entry])
	_end_rooms(L, true)


## Natural caverns: an irregular footprint grown from the mouth, chambers of mixed size and blob shape that drift in
## their cells, winding tunnels, a raised tier where the rock rises, crawls on the side passages.
static func _organic(L: Lay) -> void:
	var n := L.n()
	var side := L.cap(maxi(3, int(ceil(sqrt(float(n) / float(L.K.get("occupancy", 0.7)))))))
	L.grid(L.cap(side + 1), side)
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
			e.w = DungeonSpace.CRAWL_W
			e.h = DungeonSpace.CRAWL_H
	_end_rooms(L, true)


## Ruined compound: rooms wall to wall around a central yard, doors straight through short passages, collapsed wings
## you climb through, the cellar stair in a back room.
static func _compound(L: Lay) -> void:
	var n := L.n()
	var side := L.cap(maxi(3, int(ceil(sqrt(float(n) + 3.0)))))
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
		e.kind = "door" if String(e.kind) == "open" else e.kind
		if String(e.a) == String(L.entry) or String(e.b) == String(L.entry):
			e.kind = "open"
	# collapsed wings: some loop doors are rubble you scramble through
	for e: Dictionary in L.edges:
		if bool(e.loop) and L.R.chance(0.4):
			e.kind = "collapse"
	_end_rooms(L, false)


## Mine: a main drift of junctions, cross-cuts off it with stopes at their ends (stopes on the raised tier where the
## ore lay higher), a return airway joining the cross-cut ends, the shaft at the far end of the drift. Variants:
## straight (one level drift, cross-cuts both sides), bent (the drift turns to follow the vein), twin (a main drift
## and a parallel return drift joined by cross-cuts), incline (every working on one side, climbing).
static func _drift(L: Lay) -> void:
	var n := L.n()
	var v := L.variant
	var share := 0.3 + L.R.f() * 0.2
	var length := clampi(int(ceil(n * share)), 3, L.max_cells)
	var drift: Array = []
	var rows := 3
	var mid := 1
	match v:
		"bent":
			L.grid(L.cap(L.R.i(3, 6)), L.cap(5))
			var t: int = L.R.pick([1, -1])
			var y := 1 if t > 0 else L.rows - 2
			var cells: Array = [Vector2i(0, y)]
			var x := 0
			var run1 := L.R.i(1, L.cols - 2)
			for k in run1:
				x += 1
				cells.append(Vector2i(x, y))
			for k in L.R.i(1, L.rows - 3):
				y += t
				cells.append(Vector2i(x, y))
			for k in L.R.i(0, L.cols - 1 - x):
				x += 1
				cells.append(Vector2i(x, y))
			drift = _walk(L, cells, 0, "", "junction")
			_flanks(L, drift, n, 2, 2)
		"twin":
			rows = L.cap(5 if n >= length * 3 else 3)
			L.grid(length, rows)
			var y0 := (rows - 3) / 2
			var cells: Array = []
			for x in length:
				cells.append(Vector2i(x, y0 + 2))
			drift = _walk(L, cells, 0, "", "junction")
			# the return drift, joined to the main one by the first cross-cut and by later ones as loops
			var ret: Array = []
			var cuts: Array = []
			for x in range(0, length):
				cuts.append(x)
			cuts = L.R.shuffled(cuts)
			var first_cut: int = cuts[0]
			var prev := ""
			for x in length:
				var id := L.add1(Vector2i(x, y0), "junction", _fl(L, 0))
				if prev != "":
					L.link(prev, id)
				prev = id
				ret.append(id)
			var c0 := L.add1(Vector2i(first_cut, y0 + 1), "room", _fl(L, 0))
			L.link(drift[first_cut], c0)
			L.link(c0, ret[first_cut])
			for i in range(1, cuts.size()):
				if L.rooms.size() >= n:
					break
				var x: int = cuts[i]
				if L.R.chance(0.6):
					var c := L.add1(Vector2i(x, y0 + 1), "room", _fl(L, 0))
					L.link(drift[x], c)
					if L.R.chance(float(L.ctx.loop_ratio) + 0.2):
						L.link(c, ret[x], true)
			if rows >= 5:
				_flanks(L, drift, n, 1, 1)
				_flanks(L, ret, n, -1, 1)
		"incline":
			rows = L.cap(L.R.i(3, 5))
			L.grid(length, rows)
			var cells: Array = []
			for x in length:
				cells.append(Vector2i(x, rows - 1))
			drift = _walk(L, cells, 0, "", "junction")
			_flanks(L, drift, n, -1, rows - 1)
		_:
			rows = L.cap(5 if n > length * 2 + 2 else 3)
			L.grid(length, rows)
			mid = rows / 2 + (L.R.i(-1, 1) if rows >= 5 else 0)
			var cells: Array = []
			for x in length:
				cells.append(Vector2i(x, mid))
			drift = _walk(L, cells, 0, "", "junction")
			_flanks(L, drift, n, 2, maxi(mid, rows - 1 - mid))
	L.jitter_along = 0.05
	if L.rooms.size() < n:
		L.fill(n, "room", drift)
	# stopes: the ends of the cross-cuts, many on the raised tier
	var hi := _fl(L, 1)
	var ids: Array = L.by_id.keys()
	ids.sort()
	for id: String in ids:
		if drift.has(id) or String(L.room(id).role) != "room":
			continue
		if L.degree(id) == 1 and L.floors.size() > 1 and L.R.chance(0.55 if v != "incline" else 0.8):
			L.room(id).floor_y = hi
		elif L.degree(id) > 1:
			L.room(id).role = "junction"
	# return airway: neighbouring workings joined (loops)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.8), drift)
	for e: Dictionary in L.edges:
		if not bool(e.loop) or String(e.kind) != "open":
			continue
		if L.R.chance(0.3):
			e.kind = "crawl"
			e.w = DungeonSpace.CRAWL_W
			e.h = DungeonSpace.CRAWL_H
	for id: String in drift:
		(L.room(id).features as Array).append({id = "rails"})
	L.reorient(L.R.i(0, 3))
	if not bool(L.ctx.last):
		L.exit_down = drift[drift.size() - 1]
		L.room(L.exit_down).role = "stair_down"
		L.boss = ""
	else:
		var d := L.dist_from(L.entry)
		var best := ""
		for id: String in ids:
			if drift.has(id) or L.degree(id) != 1:
				continue
			if best == "" or int(d.get(id, 0)) > int(d.get(best, 0)):
				best = id
		L.boss = best if best != "" else drift[drift.size() - 1]
		L.room(L.boss).role = "boss"


## Temple: a sanctum (sunk below the cloister) reached last, after walking the cloister round it. Variants:
## cloister (a ring of rooms round a centred sanctum), off_centre (the sanctum against one side, the cloister an
## L or U round it, chapels beyond), double_ring (an outer and an inner cloister), cruciform (a nave, a crossing,
## transepts of uneven length, the sanctum as the apse), court (an avenue up to a small cloister court).
static func _concentric(L: Lay) -> void:
	var n := L.n()
	L.jitter_along = 0.0
	var v := L.variant
	if v == "double_ring" and (L.max_cells < 5 or n < 8):
		v = "cloister"
	if v == "cruciform" and L.max_cells < 5:
		v = "cloister"
	var sanctum := ""
	match v:
		"off_centre": sanctum = _temple_off_centre(L, n)
		"double_ring": sanctum = _temple_double(L, n)
		"cruciform": sanctum = _temple_cross(L, n)
		"court": sanctum = _temple_court(L, n)
		_: sanctum = _temple_cloister(L, n)
	if L.rooms.size() < n:
		L.fill(n, "room", [L.entry, sanctum])
	(L.room(sanctum).features as Array).append({id = "sunken_pool"})
	if not bool(L.ctx.last):
		L.exit_down = sanctum
		L.room(sanctum).role = "stair_down"
	else:
		L.boss = sanctum
		L.room(sanctum).role = "boss"
	if v in ["cruciform", "off_centre"]:
		L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)) * 0.6, 0.0, 0.6), [L.entry, sanctum])


static func _temple_cloister(L: Lay, n: int) -> String:
	var opts: Array = [3]
	if L.max_cells >= 4 and n > 6:
		opts.append(4)
	if L.max_cells >= 5 and n > 9:
		opts.append(5)
	var side: int = L.R.pick(opts)
	L.grid(side, side)
	var cb := Rect2i(1, 1, side - 2, side - 2)
	var sanctum := L.add(cb, "hall", _fl(L, 0))
	var hi := _fl(L, 1)
	var ring := _ring_cells(Rect2i(0, 0, side, side))
	var gate := Vector2i(L.R.i(1, side - 2), side - 1)
	L.entry = L.add1(gate, "entrance", hi)
	var k := clampi(L.R.i(maxi(2, (n - 1) * 2 / 3), n - 1), 2, ring.size())
	var arc := _arc(L, ring, ring.find(gate), k, "room", hi, L.entry)
	var door := _far_door(L, arc, sanctum)
	L.link(door if door != "" else L.entry, sanctum)
	return sanctum


static func _temple_off_centre(L: Lay, n: int) -> String:
	L.grid(L.cap(L.R.i(4, 5)), L.cap(L.R.i(4, 5)))
	var sz: Vector2i = L.R.pick([Vector2i(1, 1), Vector2i(2, 2), Vector2i(2, 1), Vector2i(1, 2)])
	var x: int = L.R.pick([0, L.cols - sz.x]) if L.R.chance(0.7) else L.R.i(0, L.cols - sz.x)
	var y := L.R.i(0, maxi(0, L.rows - sz.y - 2))
	var cb := Rect2i(Vector2i(x, y), sz)
	var sanctum := L.add(cb, "hall", _fl(L, 0))
	var hi := _fl(L, 1)
	var ring := _ring_cells(cb.grow(1))
	# the gate: the lowest in-grid ring cell; an avenue runs down from it to the outer wall
	var low: Array = []
	var ly := -1
	for i in ring.size():
		var c: Vector2i = ring[i]
		if not L.in_grid(c):
			continue
		if c.y > ly:
			ly = c.y
			low = [i]
		elif c.y == ly:
			low.append(i)
	var g: int = L.R.pick(low)
	var gc: Vector2i = ring[g]
	var av: Array = []
	for yy in range(L.rows - 1, gc.y, -1):
		av.append(Vector2i(gc.x, yy))
	var walk := _walk(L, av, av.size()) if not av.is_empty() else []
	var k := clampi(L.R.i(3, ring.size()), 2, maxi(2, n - 1 - walk.size()))
	var arc := {}
	if walk.is_empty():
		L.entry = L.add1(gc, "entrance", hi)
		arc = _arc(L, ring, g, k, "room", hi, L.entry)
	else:
		arc = _arc(L, ring, g, k, "room", hi)
		L.link(walk[walk.size() - 1], arc.ids[g])
	var door := _far_door(L, arc, sanctum)
	L.link(door if door != "" else String(arc.ids[g]), sanctum)
	return sanctum


static func _temple_double(L: Lay, n: int) -> String:
	L.grid(5, 5)
	var hi := _fl(L, 1)
	var sanctum := L.add1(Vector2i(2, 2), "hall", _fl(L, 0))
	(L.room(sanctum).tags as Array).append("great")
	var outer := _ring_cells(Rect2i(0, 0, 5, 5))
	var inner := _ring_cells(Rect2i(1, 1, 3, 3))
	var gate := Vector2i(L.R.i(1, 3), 4)
	L.entry = L.add1(gate, "entrance", hi)
	var ko := clampi(L.R.i(3, 10), 2, maxi(2, n - 4))
	var arc_o := _arc(L, outer, outer.find(gate), ko, "room", hi, L.entry)
	# the inner cloister is entered from the far end of the outer one
	var best: Array = []
	var bd := -1
	var ids: Array = (arc_o.dist as Dictionary).keys()
	ids.sort()
	for id: String in ids:
		var c := _pos(L, id)
		for d: Vector2i in [UP, DOWN, EAST, WEST]:
			var ic: Vector2i = c + d
			if inner.has(ic) and L.is_free(ic):
				var dd := int(arc_o.dist[id])
				if dd > bd:
					bd = dd
					best = [[id, ic]]
				elif dd == bd:
					best.append([id, ic])
	if best.is_empty():
		var door0 := _far_door(L, arc_o, sanctum)
		L.link(door0 if door0 != "" else L.entry, sanctum)
		return sanctum
	var br: Array = L.R.pick(best)
	var gi := inner.find(br[1])
	var ki := clampi(L.R.i(2, 8), 2, maxi(2, n - L.rooms.size()))
	var arc_i := _arc(L, inner, gi, ki, "room", hi)
	L.link(String(br[0]), arc_i.ids[gi])
	var door := _far_door(L, arc_i, sanctum)
	L.link(door if door != "" else String(arc_i.ids[gi]), sanctum)
	return sanctum


static func _temple_cross(L: Lay, n: int) -> String:
	var ln := L.R.i(1, 2)
	var lc := L.R.i(0, 2 - ln)
	var rows := lc + ln + 3
	L.grid(5, rows)
	var hi := _fl(L, 1)
	var cx := 2
	var cells: Array = []
	for i in ln + 1:
		cells.append(Vector2i(cx, rows - 1 - i))
	var nave := _walk(L, cells, cells.size())
	var crow := rows - 2 - ln
	var crossing := L.add1(Vector2i(cx, crow), "hall", hi)
	L.room(crossing).shape = "round"
	L.link(nave[nave.size() - 1], crossing)
	var tw := L.R.i(0, 2)
	var te := L.R.i(0 if tw > 0 else 1, 2)
	var arms: Array = nave.duplicate()
	arms.append(crossing)
	arms.append_array(L.chain(crossing, Vector2i(cx - 1, crow), WEST, tw, "room"))
	arms.append_array(L.chain(crossing, Vector2i(cx + 1, crow), EAST, te, "room"))
	var choir := L.chain(crossing, Vector2i(cx, crow - 1), UP, lc, "room")
	arms.append_array(choir)
	var apse := L.add1(Vector2i(cx, 0), "hall", _fl(L, 0))
	(L.room(apse).tags as Array).append("great")
	L.link(choir[choir.size() - 1] if not choir.is_empty() else crossing, apse)
	# chapels in the angles of the cross, off the arms
	if L.rooms.size() < n:
		L.fill(n, "room", [L.entry, apse, crossing], arms)
	return apse


static func _temple_court(L: Lay, n: int) -> String:
	var wide := L.max_cells >= 5 and n >= 9 and L.R.chance(0.6)
	var a := clampi(L.R.i(1, 2), 1, L.max_cells - 3)
	L.grid(5 if wide else 3, 3 + a)
	var x0 := 1 if wide else 0
	var hi := _fl(L, 1)
	var sanctum := L.add1(Vector2i(x0 + 1, 1), "hall", _fl(L, 0))
	var cells: Array = []
	for i in a:
		cells.append(Vector2i(x0 + 1, 2 + a - i))
	var avenue := _walk(L, cells, cells.size())
	var ring := _ring_cells(Rect2i(x0, 0, 3, 3))
	var g := ring.find(Vector2i(x0 + 1, 2))
	var k := clampi(L.R.i(3, 8), 2, maxi(2, n - 1 - a))
	var arc := _arc(L, ring, g, k, "room", hi)
	L.link(avenue[avenue.size() - 1], arc.ids[g])
	var door := _far_door(L, arc, sanctum)
	L.link(door if door != "" else String(arc.ids[g]), sanctum)
	if wide:
		_flanks(L, avenue, n, 0, 1, "side")
	return sanctum


## Hold: a gatehouse (sometimes a killing corridor, sometimes bent) before the great hall, halls opening off the hall
## on raised galleries, the throne or the deep stair at the far end. Variants: long_hall (the hall on the axis, a
## chasm with a winch bridge somewhere along it on bigger holds), cross_hall (the hall across the axis),
## stepped (halls in series, each a tier lower), quarter (a gallery off the hall to a market or forge quarter).
static func _great_halls(L: Lay) -> void:
	var n := L.n()
	var core := L.variant
	var cols := L.cap(5 if (n >= 7 or L.R.chance(0.5)) else 3)
	var rows := L.cap(L.R.i(4, 5) if n < 9 else 5)
	L.grid(cols, rows)
	L.jitter_along = 0.0
	var mid := cols / 2
	var gx := mid if (cols < 5 or L.R.chance(0.6)) else mid + int(L.R.pick([-1, 1]))
	var top_f := _fl(L, L.floors.size() - 1) if core == "stepped" else _fl(L, 0)
	L.entry = L.add1(Vector2i(gx, rows - 1), "entrance", top_f)
	# the gatehouse: a killing corridor before the hall, sometimes with a turn in it
	var head := L.entry
	var hc := Vector2i(gx, rows - 1)
	var kill := L.R.i(0, 2) if n >= 8 else L.R.i(0, 1)
	for k in kill:
		var d := UP
		if k > 0 and L.R.chance(0.45):
			d = Vector2i(int(L.R.pick([-1, 1])), 0)
		var nc: Vector2i = hc + d
		if not L.is_free(nc) or nc.y < 2 or (d == UP and nc.y < 3 and core != "cross_hall"):
			continue
		var id := L.add1(nc, "junction", top_f)
		(L.room(id).tags as Array).append("gatehouse")
		L.link(head, id)
		head = id
		hc = nc
	if hc.y < 2:
		core = "cross_hall"
	var core_ids: Array = []
	var avoid: Array = [L.entry]
	var last := head
	var end_c := Vector2i(-1, -1)
	var end_f := _fl(L, 0)
	match core:
		"cross_hall":
			var hr := hc.y - 1
			var w := L.R.i(2, cols)
			var x0 := clampi(hc.x - L.R.i(0, w - 1), 0, cols - w)
			var hall := L.add(Rect2i(Vector2i(x0, hr), Vector2i(w, 1)), "hall", _fl(L, 0))
			L.link(head, hall)
			core_ids = [hall]
			last = hall
			end_c = Vector2i(x0 + L.R.i(0, w - 1), hr - 1)
		"stepped":
			var nf := L.floors.size()
			var steps := clampi(L.R.i(2, 3), 1, hc.y - 1)
			var x := hc.x
			for k in steps:
				var c := Vector2i(x, hc.y - 1 - k)
				var id := L.add1(c, "hall", _fl(L, maxi(0, nf - 2 - k)))
				(L.room(id).tags as Array).append("great")
				L.link(last, id)
				core_ids.append(id)
				last = id
			end_f = int(L.room(last).floor_y)
			end_c = _pos(L, last) + UP
		_:
			var bottom := hc.y - 1
			var top := 1
			var hw := 1
			if cols >= 5 and L.R.chance(0.25):
				hw = 2
			var hx := hc.x if (hw == 1 or hc.x + 1 < cols) else hc.x - 1
			var chasm := core != "quarter" and bottom - top >= 1 and n >= 9 and L.R.chance(0.65)
			if core == "quarter":
				top = maxi(1, bottom - L.R.i(0, 1))
			if chasm:
				var cr := L.R.i(top + 1, bottom)
				if cr < bottom:
					var s1 := L.add(Rect2i(Vector2i(hx, cr + 1), Vector2i(hw, bottom - cr)), "hall", _fl(L, 0))
					L.link(last, s1)
					core_ids.append(s1)
					last = s1
				var ch := L.add(Rect2i(Vector2i(hx, cr), Vector2i(hw, 1)), "room", _fl(L, 0))
				L.room(ch).shape = "chasm"
				(L.room(ch).features as Array).append({id = "chasm_bridge"})
				var e := L.link(last, ch)
				if last != head:
					e.kind = "bridge"
				avoid.append(ch)
				var s2 := L.add(Rect2i(Vector2i(hx, top), Vector2i(hw, cr - top)), "hall", _fl(L, 0))
				var e2 := L.link(ch, s2)
				e2.kind = "bridge"
				core_ids.append(s2)
				last = s2
			else:
				var s := L.add(Rect2i(Vector2i(hx, top), Vector2i(hw, bottom - top + 1)), "hall", _fl(L, 0))
				L.link(last, s)
				core_ids.append(s)
				last = s
			end_c = Vector2i(hx + (L.R.i(0, hw - 1)), top - 1)
	for sid: String in core_ids:
		if core != "stepped":
			L.room(sid).shape = "hall"
		(L.room(sid).features as Array).append({id = "pillar_rows"})
	var end_id := ""
	if L.is_free(end_c):
		end_id = L.add1(end_c, "hall", end_f)
		L.link(last, end_id)
	else:
		end_id = last
	if bool(L.ctx.last):
		L.boss = end_id
		L.room(end_id).role = "boss"
	else:
		L.exit_down = end_id
		L.room(end_id).role = "stair_down"
	avoid.append(end_id)
	# the quarter: a gallery off the hall to a close of workshops behind doors
	if core == "quarter":
		var hall: String = core_ids[core_ids.size() - 1]
		var hb: Rect2i = L.room(hall).block
		var opts: Array = []
		for yy in range(hb.position.y, hb.end.y):
			for s: int in [-1, 1]:
				var c := Vector2i(hb.position.x - 1 if s < 0 else hb.end.x, yy)
				if L.is_free(c):
					opts.append([c, s])
		if not opts.is_empty():
			var o: Array = L.R.pick(opts)
			var gal := L.chain(hall, o[0], Vector2i(int(o[1]), 0), L.R.i(1, 2), "junction")
			if not gal.is_empty():
				(L.room(gal[0]).tags as Array).append("gallery")
				var e0 := L.edges.size()
				L.fill(mini(n, L.rooms.size() + L.R.i(2, 4)), "room", [], [gal[gal.size() - 1]])
				for i in range(e0, L.edges.size()):
					(L.edges[i] as Dictionary).kind = "door"
	# flanks: halls off the great hall (raised galleries half the time), then rooms behind them
	var hi := _fl(L, 1)
	var made := L.fill(n, "room", avoid)
	for id: String in made:
		var nb := L.neighbours(id)
		for c: String in core_ids:
			if nb.has(c) and L.degree(id) == 1 and core != "stepped" and L.R.chance(0.5):
				L.room(id).floor_y = hi
	var lavoid: Array = core_ids.duplicate()
	lavoid.append_array(avoid)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.8), lavoid)


## Tower storey: a round stair well with the storey's rooms round it; the ground storey's door beside the well, the
## top storey's sanctum along one side. Each storey picks its own plan: radial (rooms off the well, corner rooms off
## them, some rooms two cells long), turrets (a ring of rooms round the well, small round turrets at the corners),
## split_level (one half of the storey a half-flight up), gallery (the well at one end of a long gallery with rooms
## off it), offset_well (the well against the wall, a hall across the storey).
static func _stack(L: Lay) -> void:
	var n := clampi(L.n(), 2, 10)
	var first := bool(L.ctx.first)
	var last := bool(L.ctx.last)
	var v := L.variant
	L.jitter_along = 0.0
	var wc := Vector2i(1, 1)
	match v:
		"gallery":
			if L.R.chance(0.5):
				L.grid(3, 2)
			else:
				L.grid(2, 3)
			wc = L.R.pick([Vector2i(0, 0), Vector2i(L.cols - 1, 0), Vector2i(0, L.rows - 1), Vector2i(L.cols - 1, L.rows - 1)])
		"offset_well":
			L.grid(3, 3)
			wc = L.R.pick([Vector2i(0, 1), Vector2i(2, 1), Vector2i(1, 0), Vector2i(1, 2)])
		_:
			L.grid(3, 3)
	var well := L.add1(wc, "hall")
	L.room(well).shape = "round"
	(L.room(well).features as Array).append({id = "spiral_stair"})
	var hub := well
	if v in ["gallery", "offset_well"]:
		var opts: Array = []
		for d: Vector2i in [UP, DOWN, EAST, WEST]:
			if L.is_free(wc + d) and L.is_free(wc + d * 2):
				opts.append(d)
		if not opts.is_empty():
			var d: Vector2i = L.R.pick(opts)
			var a: Vector2i = wc + d
			var b: Vector2i = wc + d * 2
			hub = L.add(Rect2i(Vector2i(mini(a.x, b.x), mini(a.y, b.y)), Vector2i(absi(d.x) + 1, absi(d.y) + 1)), "room")
			L.room(hub).shape = "rect"
			(L.room(hub).tags as Array).append("great")
			L.link(well, hub)
	if first:
		var fr := L.free_around(well)
		var par := well
		if fr.is_empty():
			fr = L.free_around(hub)
			par = hub
		var low: Array = []
		var ly := -1
		for c: Vector2i in fr:
			if c.y > ly:
				ly = c.y
				low = [c]
			elif c.y == ly:
				low.append(c)
		var ec: Vector2i = L.R.pick(low) if L.R.chance(0.6) else L.R.pick(fr)
		L.entry = L.add1(ec, "entrance")
		L.link(par, L.entry)
	else:
		L.entry = well
	if last:
		var cands: Array = []
		var sides: Array = [Rect2i(0, 0, L.cols, 1), Rect2i(0, L.rows - 1, L.cols, 1), Rect2i(0, 0, 1, L.rows), Rect2i(L.cols - 1, 0, 1, L.rows)]
		for full: Rect2i in sides:
			var horiz := full.size.y == 1
			var ln := full.size.x if horiz else full.size.y
			for l in range(1, ln + 1):
				for o in range(0, ln - l + 1):
					var r := Rect2i(full.position + (Vector2i(o, 0) if horiz else Vector2i(0, o)), Vector2i(l, 1) if horiz else Vector2i(1, l))
					if L.block_free(r) and (L._touches_block(r, hub) or L._touches_block(r, well)):
						cands.append(r)
		if not cands.is_empty():
			var r: Rect2i = L.R.pick(cands)
			L.boss = L.add(r, "boss")
			L.room(L.boss).shape = "rect" if r.size.x * r.size.y > 1 else ""
			L.link(hub if L._touches_block(r, hub) else well, L.boss)
		else:
			L.boss = well
			L.room(well).role = "boss"
	if v == "turrets" and wc == Vector2i(1, 1):
		var ring := _ring_cells(Rect2i(0, 0, 3, 3))
		var arc := {}
		var k := maxi(1, n - L.rooms.size() + (1 if first else 0))
		if first:
			arc = _arc(L, ring, ring.find(_pos(L, L.entry)), k, "room", _fl(L, 0), L.entry)
		else:
			var gates: Array = []
			for c: Vector2i in [Vector2i(1, 0), Vector2i(2, 1), Vector2i(1, 2), Vector2i(0, 1)]:
				if L.is_free(c):
					gates.append(c)
			if not gates.is_empty():
				var gc: Vector2i = L.R.pick(gates)
				arc = _arc(L, ring, ring.find(gc), k, "room", _fl(L, 0))
				L.link(well, arc.ids[ring.find(gc)])
		for id: String in (arc.get("ids", {}) as Dictionary).values():
			var c := _pos(L, id)
			if c.x != 1 and c.y != 1:
				L.room(id).shape = "round"
				L.room(id).role = "side"
				L.room(id).half = Vector2i(int(L.half_rng[0]), int(L.half_rng[0]))
			elif id != L.entry and L.neighbours(id).has(well) and not L.has_edge(id, well) and L.R.chance(0.4):
				L.link(well, id, true)
	else:
		var orth: Array = []
		for c: Vector2i in L.free_around(hub):
			orth.append([c, hub])
		if hub != well:
			for c: Vector2i in L.free_around(well):
				orth.append([c, well])
		for it: Array in L.R.shuffled(orth):
			if L.rooms.size() >= n:
				break
			var c: Vector2i = it[0]
			if not L.is_free(c):
				continue
			var blk := Rect2i(c, Vector2i.ONE)
			if L.R.chance(0.3):
				var d: Vector2i = L.R.pick([UP, DOWN, EAST, WEST])
				var b2 := Rect2i(Vector2i(mini(c.x, c.x + d.x), mini(c.y, c.y + d.y)), Vector2i(1 + absi(d.x), 1 + absi(d.y)))
				if L.block_free(b2):
					blk = b2
			var id := L.add(blk, "room")
			L.link(String(it[1]), id)
		var made := L.fill(n, "side", [well, L.boss, L.entry])
		for id: String in made:
			if L.R.chance(0.4):
				L.room(id).half = Vector2i(int(L.half_rng[0]), int(L.half_rng[0]))
		L.loops(float(L.ctx.loop_ratio), [well, L.boss, L.entry])
		if v == "split_level" and L.floors.size() > 1:
			var along_x := L.R.chance(0.5)
			var s: int = L.R.pick([1, -1])
			for r: Dictionary in L.rooms:
				var c: Vector2i = (r.block as Rect2i).position
				var off := (c.x - wc.x) if along_x else (c.y - wc.y)
				if off * s > 0 and String(r.role) in ["room", "side"]:
					r.floor_y = _fl(L, 1)
	if not last:
		L.exit_down = well
	L.reorient(L.R.i(0, 7))


## Sewer: channels between junction chambers, cisterns at the corners, the grate where you come in and the deep
## drain (or the great cistern) far from it. Variants: grid (a street grid, nearly every neighbour linked), trunk
## (one trunk sewer with branch channels off it ending in cisterns), ring_main (a ring main round the district with
## cross channels inside it), outfall (a fan of channels spreading from the outfall in one wall).
static func _channel_grid(L: Lay) -> void:
	var n := L.n()
	L.jitter_along = 0.0
	match L.variant:
		"trunk": _sewer_trunk(L, n)
		"ring_main": _sewer_ring(L, n)
		"outfall": _sewer_grid(L, n, true)
		_: _sewer_grid(L, n, false)
	for e: Dictionary in L.edges:
		e["channel"] = true
		if bool(e.loop) and L.R.chance(0.3):
			e.kind = "flooded"
	_end_rooms(L, true)


static func _sewer_grid(L: Lay, n: int, fan: bool) -> void:
	var c_cols := L.cap(maxi(2, int(ceil(sqrt(float(n) * 1.3))) + L.R.i(-1, 1)))
	var c_rows := L.cap(maxi(2, int(ceil(float(n) / c_cols)) + L.R.i(0, 1)))
	L.grid(c_cols, c_rows)
	var ec := Vector2i(L.R.i(0, c_cols - 1), c_rows - 1)
	if not fan:
		ec = L.R.pick([Vector2i(0, 0), Vector2i(c_cols - 1, 0), Vector2i(0, c_rows - 1), Vector2i(c_cols - 1, c_rows - 1)])
	L.entry = L.add1(ec, "entrance")
	var cells: Array = []
	for y in c_rows:
		for x in c_cols:
			var c := Vector2i(x, y)
			if L.is_free(c):
				cells.append([float(absi(c.x - ec.x) + absi(c.y - ec.y)) + L.R.f() * 2.0, c])
	cells.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for pass_i in 2:
		for it: Array in cells:
			if L.rooms.size() >= n:
				break
			var c: Vector2i = it[1]
			if not L.is_free(c):
				continue
			var touching := false
			for d: Vector2i in [EAST, WEST, DOWN, UP]:
				if L.cell.has(c + d):
					touching = true
			if touching:
				var corner := (c.x == 0 or c.x == c_cols - 1) and (c.y == 0 or c.y == c_rows - 1)
				var id := L.add1(c, "room" if corner else "junction")
				if corner:
					L.room(id).shape = "cistern"
	# the great cistern: a 2x2 basin at the far side, when the rock allows
	if bool(L.ctx.last):
		var best := Rect2i()
		var bd := -1.0
		for y in range(0, c_rows - 1):
			for x in range(0, c_cols - 1):
				var b := Rect2i(x, y, 2, 2)
				if not L.block_free(b):
					continue
				var touch := false
				for id: String in L.by_id.keys():
					if L._touches_block(b, id):
						touch = true
						break
				var dd := float(absi(x - ec.x) + absi(y - ec.y)) + L.R.f()
				if touch and dd > bd:
					bd = dd
					best = b
		if bd >= 0.0:
			var bid := L.add(best, "room")
			L.room(bid).shape = "cistern"
	if fan:
		L.tree(L.entry, false)
	elif L.R.chance(0.5):
		L.tree(L.entry, false)
	else:
		L.tree_prim(L.entry)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)) * (0.5 if fan else 1.0), 0.0, 0.95), [])


static func _sewer_trunk(L: Lay, n: int) -> void:
	var length := L.cap(clampi(int(ceil(n * (0.35 + L.R.f() * 0.2))), 3, 7))
	var rows := L.cap(5 if n > length + 4 else 3)
	L.grid(length, rows)
	var mid := rows / 2 + (L.R.i(-1, 1) if rows >= 5 else 0)
	var cells: Array = []
	var from_east := L.R.chance(0.5)
	for i in length:
		cells.append(Vector2i(length - 1 - i if from_east else i, mid))
	var trunk := _walk(L, cells, 0, "", "junction")
	_flanks(L, trunk, n, 2, maxi(mid, rows - 1 - mid), "junction")
	if L.rooms.size() < n:
		L.fill(n, "junction", [L.entry])
	var ids: Array = L.by_id.keys()
	ids.sort()
	for id: String in ids:
		if not trunk.has(id) and L.degree(id) == 1:
			L.room(id).shape = "cistern"
			L.room(id).role = "room"
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)) * 0.6, 0.0, 0.9), [])


static func _sewer_ring(L: Lay, n: int) -> void:
	var cols := L.cap(L.R.i(3, 5))
	var rows := L.cap(clampi(int(ceil(float(n) / cols)) + L.R.i(0, 1), 3, 5))
	L.grid(cols, rows)
	var ring := _ring_cells(Rect2i(0, 0, cols, rows))
	var gate := Vector2i(L.R.i(0, cols - 1), rows - 1)
	L.entry = L.add1(gate, "entrance")
	var k := clampi(n - L.R.i(0, n / 4), 2, ring.size())
	var arc := _arc(L, ring, ring.find(gate), k, "junction", _fl(L, 0), L.entry)
	var ring_ids: Array = (arc.ids as Dictionary).values()
	ring_ids.sort()
	if L.rooms.size() < n:
		L.fill(n, "junction", [L.entry], ring_ids)
	for id: String in ring_ids:
		var c := _pos(L, id)
		if (c.x == 0 or c.x == cols - 1) and (c.y == 0 or c.y == rows - 1) and id != L.entry:
			L.room(id).shape = "cistern"
			L.room(id).role = "room"
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)) * 0.8, 0.0, 0.9), [])


## Warren: small burrows packed tight in an irregular footprint, twisting tunnels, many loops, low crawls, dead ends.
static func _burrow(L: Lay) -> void:
	var n := L.n()
	var side := L.cap(maxi(3, int(ceil(sqrt(float(n) / float(L.K.get("occupancy", 0.75)))))))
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
			e.w = DungeonSpace.CRAWL_W
			e.h = DungeonSpace.CRAWL_H
	_tiers_by_region(L, 0.35)
	L.reorient(L.R.i(0, 7))
	for id: String in L.by_id.keys():
		if L.degree(id) == 1 and id != L.entry and L.R.chance(0.5):
			L.room(id).role = "side"
	_end_rooms(L, true)


## Depth: a great lake (or magma hall) at the heart, ledges round it on falling tiers, causeways out across it.
static func _terraced(L: Lay) -> void:
	var n := L.n()
	var side := L.cap(5 if n > 9 else 4)
	var cols := side
	var rows := side
	var hub_b := Rect2i(Vector2i(1, 1), Vector2i(side - 2, side - 2))
	match L.variant:
		"offset":
			var hs := 2 if side == 4 or L.R.chance(0.5) else 3
			hub_b = Rect2i(Vector2i(L.R.i(0, side - hs), L.R.i(0, maxi(0, side - hs - 1))), Vector2i(hs, hs))
		"long":
			if side == 4:
				cols = L.cap(5)
			if L.R.chance(0.5) or side == 4:
				hub_b = Rect2i(Vector2i(1, 1), Vector2i(cols - 2, 2))
			else:
				hub_b = Rect2i(Vector2i(1, 1), Vector2i(2, rows - 2))
	L.grid(cols, rows)
	L.jitter_along = 0.0
	var hub := L.add(hub_b, "boss" if bool(L.ctx.last) else "hall", _fl(L, 0))
	L.room(hub).shape = "chasm"
	(L.room(hub).features as Array).append({id = "lake"})
	(L.room(hub).features as Array).append({id = "causeways"})
	var ring: Array = []
	for y in rows:
		for x in cols:
			var c := Vector2i(x, y)
			if L.is_free(c):
				ring.append(c)
	var gates: Array = []
	for x in cols:
		var c := Vector2i(x, rows - 1)
		if L.is_free(c):
			gates.append(c)
	var gate: Vector2i = L.R.pick(gates) if L.R.chance(0.7) else Vector2i(cols / 2, rows - 1)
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
		if String(r.id) != hub:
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
		# the lake lies away from the ledges reached so far: a line of ledges cut through to it
		var reached: Array = seen.keys()
		reached.sort()
		var cut := L.join(hub, reached, "room", _fl(L, 1))
		for id: String in cut:
			seen[id] = true
			ring_ids.append(id)
		if cut.is_empty() and L.neighbours(L.entry).has(hub):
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


## Lair: a few huge chambers joined by wide trampled tunnels, whelp dens off the side, the great den at the end.
## Variants: chain (one long winding trail of chambers), branching (the trail forks again and again), hub (a great
## central cavern reached by one tunnel, dens all round it), fork (the trail splits in two arms near the mouth).
static func _den(L: Lay) -> void:
	var n := L.n()
	var side := L.cap(maxi(3, int(ceil(sqrt(float(n) * 1.6)))))
	L.grid(side, side)
	L.jitter_along = 0.6
	var v := L.variant
	if v == "hub" and side >= 3:
		var hr := Rect2i(L.R.i(0, side - 2), L.R.i(0, maxi(0, side - 3)), 2, 2)
		var hub := L.add(hr, "room")
		(L.room(hub).tags as Array).append("great")
		var x := L.R.i(hr.position.x, hr.end.x - 1)
		L.entry = L.add1(Vector2i(x, side - 1), "entrance")
		var tunnel := L.chain(L.entry, Vector2i(x, side - 2), UP, side - 1 - hr.end.y, "room")
		L.link(tunnel[tunnel.size() - 1] if not tunnel.is_empty() else L.entry, hub)
		L.grow(hub, n, "room", 0.3)
		var pre: Array = [L.entry]
		pre.append_array(tunnel)
		L.tree(hub, false, pre)
	else:
		var start := Vector2i(L.R.i(0, side - 1), side - 1)
		L.entry = L.add1(start, "entrance")
		L.grow(L.entry, n, "room", 0.45)
		match v:
			"branching":
				L.tree_prim(L.entry)
			"fork":
				var nb := L.neighbours(L.entry)
				if nb.is_empty():
					L.tree(L.entry, true)
				else:
					var t: String = L.R.pick(nb)
					L.link(L.entry, t)
					L.tree_arms(t, 2, [L.entry])
			_:
				L.tree(L.entry, true)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.6), [L.entry])
	_tiers_by_region(L, 0.3)
	var ids: Array = L.by_id.keys()
	ids.sort()
	for id: String in ids:
		if L.degree(id) == 1 and id != L.entry:
			L.room(id).role = "side"
	_end_rooms(L, true)


## A great geode: dull rock outside, light within. Variants: shell (the hollow in the middle, the way going round it in the
## thickness of the stone and in at the far side), split (the stone has cracked in two: a rift across it, a cluster of
## pockets on the near side and one on the far, the hollow at the back), druse (hollow within hollow: great chambers
## joined by narrow necks, pockets of crystal off each).
static func _hollow_stone(L: Lay) -> void:
	var n := L.n()
	L.jitter_along = 0.5
	var last := bool(L.ctx.last)
	var heart := ""
	match L.variant:
		"split":
			var w := L.cap(3 if n < 9 else 4)
			var h := L.cap(5 if n >= 7 else 4)
			L.grid(w, h)
			var ry := h - 3 if h > 4 else 1                      # the row of the rift
			var rift := L.add(Rect2i(0, ry, w, 1), "hall", _fl(L, 0))
			L.room(rift).shape = "chasm"
			(L.room(rift).features as Array).append({id = "chasm_edge"})
			var gate := Vector2i(L.R.i(0, w - 1), h - 1)
			L.entry = L.add1(gate, "entrance", _fl(L, 1))
			var near := [L.entry]
			for c: Vector2i in L.R.shuffled(L.free_around(L.entry)):
				if near.size() <= maxi(1, (n - 2) / 3) and c.y > ry:
					var id := L.add1(c, "room", _fl(L, 1))
					L.link(L.entry, id)
					near.append(id)
			var over: Array = near.filter(func(id: String) -> bool: return L.neighbours(id).has(rift))
			if over.is_empty():
				over = L.join(rift, near, "room", _fl(L, 1))
			else:
				L.link(L.R.pick(over), rift)
			var tops: Array = []
			for x in w:
				if L.is_free(Vector2i(x, ry - 1)):
					tops.append(Vector2i(x, ry - 1))
			var first: Vector2i = L.R.pick(tops)
			var far := L.add1(first, "room", _fl(L, 1))
			var e := L.link(rift, far)
			if not e.is_empty() and L.R.chance(0.5):
				e.kind = "bridge"
			L.fill(n, "room", [rift], [far])
		"druse":
			var side := L.cap(maxi(4, int(ceil(sqrt(float(n) * 2.2)))))
			L.grid(side, side)
			L.entry = L.add1(Vector2i(L.R.i(0, side - 1), side - 1), "entrance", _fl(L, 0))
			var at := L.entry
			var hollows: Array = []
			while L.rooms.size() < n:
				var spots: Array = []
				for c: Vector2i in L.free_around(at):
					for o: Vector2i in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
						var b := Rect2i(c + o, Vector2i(2, 2))
						if L.block_free(b):
							spots.append(b)
				if spots.is_empty():
					break
				var tier := _fl(L, hollows.size() % maxi(1, L.floors.size()))
				var hol := L.add(L.R.pick(spots), "room", tier)
				(L.room(hol).tags as Array).append("great")
				L.link(at, hol)
				hollows.append(hol)
				for k in L.R.i(1, 2):                            # its pockets, and one of them the neck to the next hollow
					var fr := L.free_around(hol)
					if fr.is_empty() or L.rooms.size() >= n:
						break
					at = L.add1(L.R.pick(fr), "room", tier)
					L.link(hol, at)
			L.fill(n, "room", [L.entry])
			if last and not hollows.is_empty():
				heart = hollows[hollows.size() - 1]
		_:
			var side := L.cap(3 if n <= 8 else L.R.i(4, 5 if n > 12 else 4))
			L.grid(side, side)
			heart = L.add(Rect2i(1, 1, side - 2, side - 2), "hall", _fl(L, 0))
			var ring := _ring_cells(Rect2i(0, 0, side, side))
			var gate := Vector2i(L.R.i(0, side - 1), side - 1)
			L.entry = L.add1(gate, "entrance", _fl(L, 1))
			var arc := _arc(L, ring, ring.find(gate), clampi(n - 1, 3, ring.size() - 1), "room", _fl(L, 1), L.entry)
			var door := _far_door(L, arc, heart)
			L.link(door if door != "" else L.entry, heart)
			L.reorient(L.R.i(0, 7))
	if heart != "" and last:
		L.boss = heart
		L.room(heart).role = "boss"
	elif heart != "" and heart != L.entry:
		L.exit_down = heart
		L.room(heart).role = "stair_down"
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.5), [L.entry, heart])
	for id: String in L.by_id.keys():
		if L.degree(id) == 1 and id != L.entry and id != heart and L.R.chance(0.6):
			L.room(id).role = "side"
	_end_rooms(L, true)


## Where a blight sits: the heart, and what grows from it. Variants: heart (its chamber in the middle, a sick ring about it
## and roots running out from the ring to dead ends; the way in lies along one root and round the ring), taproot (one great
## root winding down through chambers it has burst, lesser ones off it), rot (the ground gone soft: small holes run
## together, more crawls than ways).
static func _rootwork(L: Lay) -> void:
	var n := L.n()
	L.jitter_along = 0.7
	var heart := ""
	match L.variant:
		"taproot":
			var side := L.cap(maxi(4, int(ceil(sqrt(float(n) * 1.8)))))
			L.grid(side, side)
			var x := L.R.i(0, side - 1)
			L.entry = L.add1(Vector2i(x, side - 1), "entrance", _fl(L, 1))
			var at := L.entry
			var root: Array = []
			var dx := 1 if x < side / 2 else -1
			var y := side - 1
			while L.rooms.size() < maxi(4, n * 2 / 3):         # it runs along a row, sinks, and runs back
				var nx := x + dx
				if nx < 0 or nx >= side or (root.size() % 4 == 3 and L.R.chance(0.7)):
					y -= 1
					dx = -dx
					nx = x
				if y < 0 or not L.is_free(Vector2i(nx, y)):
					break
				x = nx
				var id := L.add1(Vector2i(x, y), "room", _fl(L, 1 if root.size() < n / 3 else 0))
				L.link(at, id)
				root.append(id)
				at = id
			L.fill(n, "side", [L.entry, at], root)
		"rot":
			var side := L.cap(maxi(3, int(ceil(sqrt(float(n) / 0.85)))))
			L.grid(side, side)
			L.entry = L.add1(Vector2i(L.R.i(0, side - 1), side - 1), "entrance")
			L.grow(L.entry, n, "room", 0.3)
			L.tree_prim(L.entry)
			L.loops(0.45, [L.entry])
			for e: Dictionary in L.edges:
				if bool(e.loop) and L.R.chance(0.7):
					e.kind = "crawl"
					e.w = DungeonSpace.CRAWL_W
					e.h = DungeonSpace.CRAWL_H
			_tiers_by_region(L, 0.4)
		_:
			var side := L.cap(5)
			L.grid(side, side)
			var hs := 1 if side == 5 else maxi(1, side - 3)
			var at := Vector2i((side - hs) / 2, (side - hs) / 2)
			heart = L.add(Rect2i(at, Vector2i(hs, hs)), "hall", _fl(L, 0))
			(L.room(heart).tags as Array).append("great")
			var ring := _ring_cells(Rect2i(at - Vector2i.ONE, Vector2i(hs + 2, hs + 2)))
			var gates: Array = []
			for i in ring.size():
				var c: Vector2i = ring[i]
				if c.y == at.y + hs and L.in_grid(c + DOWN):
					gates.append(i)
			var g: int = L.R.pick(gates)
			var mouth: Vector2i = (ring[g] as Vector2i) + DOWN
			L.entry = L.add1(mouth, "entrance", _fl(L, 1))
			var arc := _arc(L, ring, g, clampi(n * 2 / 3, 3, ring.size() - 1), "room", _fl(L, 0))
			L.link(L.entry, String(arc.ids[g]))
			var door := _far_door(L, arc, heart)
			L.link(door if door != "" else String(arc.ids[g]), heart)
			var outer: Array = []                              # the roots: out from the ring, never back toward the heart
			for id: String in (arc.dist as Dictionary).keys():
				if id != String(arc.ids[g]):
					outer.append(id)
			L.fill(n, "side", [L.entry, heart], outer)
			L.reorient(L.R.i(0, 7))
	if heart != "":
		if bool(L.ctx.last):
			L.boss = heart
			L.room(heart).role = "boss"
		else:
			L.exit_down = heart
			L.room(heart).role = "stair_down"
	_end_rooms(L, true)


## A stepped mount from within: terraces, each a small step up or down (the kind's `floors`, lowest first) from the next,
## and flights between them. Variants: processional (one great stair straight up the middle, a terrace opening off it to either side at
## every landing, the shrine at its head), switchback (a terrace is walked to its end before the flight to the next one, the
## flights at alternate ends), well (a terrace round a terrace, stepping down to the floor in the middle: the first flight by
## the gate, the last on the far side).
static func _stepped_mount(L: Lay) -> void:
	var n := L.n()
	L.jitter_along = 0.0                                     # the flights stand in line
	var head := ""
	match L.variant:
		"switchback": head = _mount_switchback(L, n)
		"well": head = _mount_well(L, n)
		_: head = _mount_processional(L, n)
	L.loops(clampf(float(L.ctx.loop_ratio) * float(L.K.get("loop_bias", 1.0)), 0.0, 0.5), [L.entry, head])
	if bool(L.ctx.last):
		L.boss = head
		L.room(head).role = "boss"
	else:
		L.exit_down = head
		L.room(head).role = "stair_down"
	for id: String in L.by_id.keys():
		if L.degree(id) == 1 and id != L.entry and id != head and L.R.chance(0.5):
			L.room(id).role = "side"
	L.reorient(L.R.i(0, 7))
	L.blocked = {}                                           # what was kept clear beside the head is free rock again


## The cells beside the head of the stair stay rock while the terraces are laid out: the shrine grows into them.
static func _mount_clear(L: Lay, c: Vector2i) -> void:
	for d: Vector2i in [EAST, WEST]:
		if L.is_free(c + d):
			L.blocked[c + d] = true


static func _mount_processional(L: Lay, n: int) -> String:
	var w := L.cap(3 if n < 10 else 5)
	var h := clampi(int(ceil(float(n) / float(w))) + 1 + (1 if L.R.chance(0.4) else 0), 3, L.max_cells)
	L.grid(w, h)
	var cx := w / 2
	if w > 3 and L.R.chance(0.4):                          # the stair is not always in the middle of it
		cx += 1 if L.R.chance(0.5) else -1
	var rising := L.R.chance(0.5)                            # up to the head, or down to it
	var stair: Array[String] = []
	for r in h:
		var id := L.add1(Vector2i(cx, h - 1 - r), "entrance" if r == 0 else "hall", _fl(L, r if rising else h - 1 - r))
		if r > 0:
			L.link(stair[r - 1], id)
		stair.append(id)
	L.entry = stair[0]
	var head: String = stair[h - 1]
	(L.room(head).tags as Array).append("great")
	_mount_clear(L, Vector2i(cx, 0))
	# the terraces: rows of rooms on the landing's own floor, out from the stair, longer or shorter as it falls
	var ends := {}                                           # [landing, side] -> the last room of that row so far
	var guard := 0
	while L.rooms.size() < n and guard < 200:
		guard += 1
		var r := L.R.i(1, h - 2)
		if L.R.chance(0.15):
			r = 0
		var side := 1 if L.R.chance(0.5) else -1
		var key := Vector2i(r, side)
		var from: String = ends.get(key, stair[r])
		var c := _pos(L, from) + Vector2i(side, 0)
		if not L.is_free(c):
			continue
		var id := L.add1(c, "room", int(L.room(stair[r]).floor_y))
		L.link(from, id)
		ends[key] = id
	return head


static func _mount_switchback(L: Lay, n: int) -> String:
	var w := L.cap(3 if n <= 8 else (4 if n <= 14 else 5))
	var h := clampi(int(ceil(float(n - 1) / float(w))) + 1, 3 if n > 5 else 2, L.max_cells)
	L.grid(w, h)
	var left := L.R.chance(0.5)
	var inset := 1 if w > 3 else 0
	var x := L.R.i(0, inset) if left else w - 1 - L.R.i(0, inset)
	var rising := L.R.chance(0.5)
	var at := L.add1(Vector2i(x, h - 1), "entrance", _fl(L, 0 if rising else h - 1))
	L.entry = at
	for r in h - 1:                                          # along the terrace to its far end, then up
		left = not left
		var to := L.R.i(0, inset) if left else w - 1 - L.R.i(0, inset)
		var d := signi(to - x)
		while x != to:
			x += d
			var id := L.add1(Vector2i(x, h - 1 - r), "room", int(L.room(at).floor_y))
			L.link(at, id)
			at = id
		var up := L.add1(Vector2i(x, h - 2 - r), "hall", _fl(L, r + 1 if rising else h - 2 - r))
		L.link(at, up)
		at = up
	(L.room(at).tags as Array).append("great")
	_mount_clear(L, Vector2i(x, 0))
	L.fill(n, "room", [L.entry, at])
	return at


static func _mount_well(L: Lay, n: int) -> String:
	var wide := L.max_cells >= 5 and n >= 11
	var o := 1 if wide else 0
	L.grid(5 if wide else 3, 5 if wide else 4)
	var top := L.floors.size() - 1
	var mid := _fl(L, top / 2)
	var head := L.add1(Vector2i(o + 1, o + 1), "hall", _fl(L, 0))
	(L.room(head).tags as Array).append("great")
	var ring := _ring_cells(Rect2i(o, o, 3, 3))
	var g := ring.find(Vector2i(o + L.R.i(0, 2), o + 2))
	var foot: Vector2i = ring[g]
	L.entry = L.add1(foot + DOWN, "entrance", _fl(L, top))
	var arc := _arc(L, ring, g, clampi(n - 2 if not wide else n / 2, 3, 7), "room", mid)
	L.link(L.entry, String(arc.ids[g]))
	var door := _far_door(L, arc, head)
	L.link(door if door != "" else String(arc.ids[g]), head)
	if wide:                                                 # the uppermost terrace, to both sides of the gate
		var rim := _ring_cells(Rect2i(0, 0, 5, 5))
		_arc(L, rim, rim.find(foot + DOWN), n - L.rooms.size() + 1, "room", _fl(L, top), L.entry)
	L.fill(n, "room", [head])
	return head


## The last level of a dragon's lair, laid by hand, not on a grid: a way in from above, a gallery that opens on one side of
## the roost, a side den, and the roost itself (DungeonSpace.ROOST_*), with room behind it for the sleeping ledge. Nobody is
## posted where the way in comes down ("quiet"): its two doors look straight into both dens, and whoever fought on the
## landing had all three packs on him at once, with the stair behind him.
const ROOST_HALF := 294
const ROOST_LEDGE := 100         # the rock behind the roost its ledge is cut from

static func _roost(L: Lay) -> Dictionary:
	var cx := ROOST_HALF + 18
	var fy := int(L.floors[0])
	var east := L.R.chance(0.5)
	var row_z := ROOST_LEDGE + 2 * ROOST_HALF + 58 + 74
	var xs: Array = [cx, cx + 216, cx - 216] if east else [cx, cx - 216, cx + 216]
	var rooms := {}
	var add := func(id: String, role: String, c: Vector2i, h: Vector2i, ch: int, tags: Array, cell_at: Vector2i) -> void:
		rooms[id] = {id = id, level = int(L.ctx.level), lo = Vector3i(c.x - h.x, fy, c.y - h.y), hi = Vector3i(c.x + h.x, fy + ch, c.y + h.y), floor_y = fy,
			shape = "blob", role = role, purpose = "", zone = 0, depth = 0, tags = tags, features = [], cell = Rect2i(cell_at, Vector2i.ONE)}
	var ids: Array = []
	for k in 4:
		ids.append("%sR%02d" % [L.prefix, k])
	add.call(ids[0], "entrance", Vector2i(xs[0], row_z), Vector2i(76, 74), 62, ["quiet"], Vector2i(1, 1))
	add.call(ids[1], "room", Vector2i(xs[1], row_z), Vector2i(76, 74), 70, [], Vector2i(2 if east else 0, 1))
	add.call(ids[2], "side", Vector2i(xs[2], row_z), Vector2i(74, 72), 56, [], Vector2i(0 if east else 2, 1))
	var air: int = DungeonSpace.ROOST_HIGH if L.K.has("lord_h") else DungeonSpace.ROOST_H      # (a new journey: LordHalls)
	add.call(ids[3], "boss", Vector2i(cx, ROOST_LEDGE + ROOST_HALF), Vector2i(ROOST_HALF, ROOST_HALF), air + 10, ["great", "roost"], Vector2i(1, 0))
	if L.K.has("lord_h"):
		rooms[ids[3]]["lord_h"] = air
	var edges_out: Array = []
	var tie := func(a: int, b: int, pts: Array, w: int, main: bool) -> void:
		edges_out.append({id = "%sE%02d" % [L.prefix, edges_out.size()], a = ids[a], b = ids[b], kind = "open", w = w, h = L.corridor_h, path = pts,
			lock = "", loop = false, main = main})
	var d1 := signi(int(xs[1]) - cx)
	var w := L.R.ir(L.w_rng)
	tie.call(0, 1, [Vector3i(cx + d1 * 76, fy, row_z), Vector3i(int(xs[1]) - d1 * 76, fy, row_z)], w, true)
	tie.call(0, 2, [Vector3i(cx - d1 * 76, fy, row_z), Vector3i(int(xs[2]) + d1 * 74, fy, row_z)], w, false)
	tie.call(1, 3, [Vector3i(int(xs[1]), fy, row_z - 74), Vector3i(int(xs[1]), fy, ROOST_LEDGE + 2 * ROOST_HALF)], w, true)
	return {size = Vector3i(2 * cx, fy + air + 26, row_z + 74 + 14), rooms = rooms, edges = edges_out, entry = ids[0], exit_down = "", boss = ids[3],
		cols = 3, rows = 2, pitch = 216, floors = [fy], variant = "roost"}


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
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and String(a[1]) < String(b[1])))
	var k := int(round(scored.size() * share))
	for i in k:
		L.room(scored[i][1]).floor_y = int(L.floors[1])
