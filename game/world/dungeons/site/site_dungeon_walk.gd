class_name SiteDungeonWalk
extends RefCounted
## Capsule walkability lint of one built site dungeon level (SiteDungeonBuilder.build_level), the gates of
## docs/SCALE.md and DungeonWalkability: capsule 26 high, radius 4.5 (the same 69-column disc), step up 4, step
## down 6; a stand is a solid voxel (not lava) under 26 clear in its own column and clear from step height to 26 over
## the whole disc. Flood from the level's entry standing point; every room reached, every link point (stairwells,
## shafts, ladders, drops, lifts) and every mission point (keys, levers, locks, secret walls, traps, rewards, the
## boss) reached; headroom >= 32 over every reached floor; doors >= 12 x 32 clear across their depth; stairs >= 16
## wide, rise <= 4, going >= 5, headroom >= 32, both ends reached. Locked doors, gates, seals and secret walls
## (built.blockers) count as open: this checks geometry, the plan lint already checks keys and order.
## `opts.from` ([stand points]): other places a body has come in by (a stair it took), flooded as well.
## `opts.closed` ({blocker id: true}) keeps those blockers shut (SiteDungeonPlay's voxel playthrough); the result then
## also lists `reached_points` and `reached_links` (ids), and a point or link behind a shut blocker is no violation.
##
## Speed (the gate runs thousands of levels): DungeonWalkability's _WalkGrid prefix-sums every column of the whole
## volume; here only the columns under the plan's rooms and corridors (+6, wider than the disc) are read, each over
## the y band its floors can use (the level's floor tiers, stairwells 14 below and landings 26 above a room floor),
## as air runs per column. A stand needs every disc column known and clear, so a column outside that region counts
## as blocked: the lint can only be stricter than a whole-volume flood, never looser. `opts.keep_reach` returns the
## flood as {volume-local Vector3i: true} like DungeonWalkability (for DungeonOccupants).

const CAP_H := 26
const STEP := 4
const DROP := 6
const MIN_HEAD := 32
const MIN_STAIR_W := 16
const MIN_DOOR_W := 12
const MIN_DOOR_H := 32
const K := 4                         # air runs kept per column


static func lint(built: Dictionary, plan: Dictionary = {}, level := -1, opts: Dictionary = {}) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var closed: Dictionary = opts.get("closed", {})
	var G := Grid.new(built, plan, level, closed)
	var t1 := Time.get_ticks_usec()
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var violations: Array[String] = []
	var ent: Vector3i = (built.entrance_pos as Vector3i) - origin
	var start := G.nearest(ent, 12)
	if start < 0:
		violations.append("NO_STAND_AT_ENTRANCE:%s" % ent)
	else:
		G.flood(start)
	# a level come back to by a link (a preset's way round): with every blocker open, also from where the links set down
	if closed.is_empty() and level >= 0:
		for rid: Variant in ((plan.levels[level] as Dictionary).get("entries", []) as Array):
			var er: Dictionary = built.rooms.get(rid, {})
			var es := G.nearest((er.centre as Vector3i) - origin, 12) if not er.is_empty() else -1
			if es >= 0 and G.st_r[es] == 0:
				G.flood(es)
	for at: Vector3i in opts.get("from", []):             # and from where else the caller says a body has come in
		var fs := G.nearest(at - origin, 12)
		if fs >= 0 and G.st_r[fs] == 0:
			G.flood(fs)
	var t2 := Time.get_ticks_usec()
	# rooms
	var reached_rooms := {}
	var rids: Array = (built.rooms as Dictionary).keys()
	rids.sort()
	for rid: Variant in rids:
		var r: Dictionary = built.rooms[rid]
		var n := G.reach_in(Rect2i((r.lo as Vector3i).x - origin.x, (r.lo as Vector3i).z - origin.z,
			(r.hi as Vector3i).x - (r.lo as Vector3i).x, (r.hi as Vector3i).z - (r.lo as Vector3i).z), int(r.floor_y) - origin.y - 2, int(r.floor_y) - origin.y + 4)
		reached_rooms[String(rid)] = n
		if n == 0:
			violations.append("UNREACHABLE_ROOM:%s" % String(rid))
	var hero: Vector3i = (built.hero_room_pos as Vector3i) - origin
	if not G.near(hero, 12, 4):
		violations.append("UNREACHABLE_HERO_ROOM:%s" % hero)
	# link and mission points
	var lps: Dictionary = built.get("link_points", {})
	var lkeys: Array = lps.keys()
	lkeys.sort()
	var reached_links: Array[String] = []
	var reached_points: Array[String] = []
	for k: Variant in lkeys:
		if G.near((lps[k] as Vector3i) - origin, 10, 4):
			reached_links.append(String(k))
		elif closed.is_empty():
			violations.append("UNREACHABLE_LINK:%s@%s" % [String(k), (lps[k] as Vector3i) - origin])
	var mps: Dictionary = built.get("mission_points", {})
	var mkeys: Array = mps.keys()
	mkeys.sort()
	for k: Variant in mkeys:
		var m: Dictionary = mps[k]
		if G.near((m.pos as Vector3i) - origin, 10, 4):
			reached_points.append(String(k))
		elif closed.is_empty():
			violations.append("UNREACHABLE_POINT:%s@%s" % [String(k), (m.pos as Vector3i) - origin])
	# headroom over every reached floor
	var min_head := G.min_headroom()
	if G.reached == 0:
		violations.append("EMPTY_FLOOD")
	elif min_head < MIN_HEAD:
		violations.append("HEADROOM_LOW:%d<%d@%s" % [min_head, MIN_HEAD, G.min_head_at])
	# stairs
	for st: Dictionary in built.get("stair_links", []):
		if int(st.width) < MIN_STAIR_W:
			violations.append("STAIR_WIDTH:%s:%d" % [st.id, int(st.width)])
		if float(st.rise) > float(STEP) + 0.01:
			violations.append("STAIR_RISE:%s:%.1f" % [st.id, float(st.rise)])
		if int(st.going) < 5:
			violations.append("STAIR_GOING:%s:%d" % [st.id, int(st.going)])
		if int(st.min_headroom) < MIN_HEAD:
			violations.append("STAIR_HEADROOM:%s:%d" % [st.id, int(st.min_headroom)])
		if not bool(st.get("spiral", false)):
			var mw := G.stair_width(st, origin)
			if mw < MIN_STAIR_W:
				violations.append("STAIR_VOXEL_WIDTH:%s:%d" % [st.id, mw])
		if not G.near((st.foot as Vector3i) - origin, 10, 4):
			violations.append("STAIR_FOOT_UNREACHABLE:%s" % str(st.id))
		if not G.near((st.top as Vector3i) - origin, 10, 4):
			violations.append("STAIR_TOP_UNREACHABLE:%s" % str(st.id))
	# doors: the full clear rectangle across the depth (blockers open)
	for d: Dictionary in built.get("doors", []):
		var res := G.door_clear(d, origin)
		if int(res.x) < MIN_DOOR_W:
			violations.append("DOOR_BLOCKED_W:%s:%d" % [d.id, int(res.x)])
		if int(res.y) < MIN_DOOR_H:
			violations.append("DOOR_BLOCKED_H:%s:%d" % [d.id, int(res.y)])
	var t3 := Time.get_ticks_usec()
	var out := {
		ok = violations.is_empty(), violations = violations, reached_cells = G.reached, reached_rooms = reached_rooms,
		min_headroom = min_head, stands = G.stand_count, roi_columns = G.roi_cols,
		ms = {grid = (t1 - t0) / 1000.0, grid_phases = G.phase_ms, flood = (t2 - t1) / 1000.0, checks = (t3 - t2) / 1000.0, total = (t3 - t0) / 1000.0},
	}
	if not closed.is_empty():
		out["reached_points"] = reached_points
		out["reached_links"] = reached_links
	if bool(opts.get("keep_reach", false)):
		out["reach"] = G.reach_dict()
	return out


class Grid extends RefCounted:
	var data: PackedByteArray
	var solid := PackedByteArray()
	var hazard := PackedByteArray()
	var sx := 0
	var sy := 0
	var sz := 0
	var layer := 0
	var ylo := PackedInt32Array()      # per column scan band (-1: not in the region)
	var yhi := PackedInt32Array()
	var ra := PackedInt32Array()       # K air runs per column: [ra, rb) clear, rs = 1 when the run stands on solid
	var rb := PackedInt32Array()
	var rs := PackedByteArray()
	var rn := PackedByteArray()
	var st_y := PackedInt32Array()     # K stands per column
	var st_n := PackedByteArray()
	var st_r := PackedByteArray()      # reached flags
	var cols := PackedInt32Array()     # region columns
	var offs: Array[Vector2i] = []
	var edge: Array[Vector2i] = []      # the disc's right edge (one column per row)
	var reached := 0
	var stand_count := 0
	var roi_cols := 0
	var min_head_at := Vector3i.ZERO
	var phase_ms: Array = []

	func _init(built: Dictionary, plan: Dictionary, level: int, closed: Dictionary = {}) -> void:
		var vol: VoxelVolume = built.volume
		var pal: VoxelPalette = built.pal
		var origin: Vector3i = built.get("origin", Vector3i.ZERO)
		var size := vol.get_size()
		sx = size.x
		sy = size.y
		sz = size.z
		layer = sx * sz
		data = vol.get_data()
		# blockers (closed doors, gates, seals, secret walls) are open for the geometry check
		for b: Dictionary in built.get("blockers", []):
			if closed.has(String(b.id)):
				continue
			for bx: Array in b.get("boxes", [[b.lo, b.hi]]):       # lane DG: a hole that goes round a corner is more than one box
				var lo: Vector3i = (bx[0] as Vector3i) - origin
				var hi: Vector3i = (bx[1] as Vector3i) - origin
				for y in range(maxi(lo.y, 0), mini(hi.y, sy)):
					for z in range(maxi(lo.z, 0), mini(hi.z, sz)):
						for x in range(maxi(lo.x, 0), mini(hi.x, sx)):
							data[x + sx * (z + sz * y)] = 0
		solid.resize(256)
		solid.fill(0)
		hazard.resize(256)
		hazard.fill(0)
		var e: Array = pal.get("_entries")
		for i in range(1, mini(256, e.size())):
			solid[i] = 1 if float(e[i][1]) <= 0.0 else 0
		for h: Variant in SiteDungeonBuilder.hazard_ids(pal):
			hazard[int(h)] = 1
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				if dx * dx + dz * dz <= 20:
					offs.append(Vector2i(dx, dz))
		for o: Vector2i in offs:
			if o.x >= 0 and not offs.has(o + Vector2i(1, 0)):
				edge.append(o)
		# far columns first: a wall or a prop is met sooner, the disc test fails early
		offs.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da := a.x * a.x + a.y * a.y
			var db := b.x * b.x + b.y * b.y
			return da > db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
		ylo.resize(layer)
		ylo.fill(-1)
		yhi.resize(layer)
		yhi.fill(-1)
		var t0 := Time.get_ticks_usec()
		_region(built, plan, level, origin)
		var t1 := Time.get_ticks_usec()
		_runs()
		var t2 := Time.get_ticks_usec()
		_stands()
		var t3 := Time.get_ticks_usec()
		phase_ms = [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0]

	func _mark(r: Rect2i, y0: int, y1: int) -> void:
		for z in range(maxi(r.position.y, 1), mini(r.end.y, sz - 1)):
			for x in range(maxi(r.position.x, 1), mini(r.end.x, sx - 1)):
				var ci := x + sx * z
				if ylo[ci] < 0:
					ylo[ci] = maxi(1, y0)
					yhi[ci] = mini(sy - 2, y1)
				else:
					ylo[ci] = mini(ylo[ci], maxi(1, y0))
					yhi[ci] = maxi(yhi[ci], mini(sy - 2, y1))

	## The columns to read: the plan's room boxes and corridor runs (+6), each over its floors' y band.
	func _region(built: Dictionary, plan: Dictionary, level: int, origin: Vector3i) -> void:
		for r: Dictionary in (built.rooms as Dictionary).values():
			var lo: Vector3i = (r.lo as Vector3i) - origin
			var hi: Vector3i = (r.hi as Vector3i) - origin
			var fy := int(r.floor_y) - origin.y
			_mark(Rect2i(lo.x - 8, lo.z - 8, hi.x - lo.x + 16, hi.z - lo.z + 16), fy - 6, fy + 16)
		# stairs (corridor flights, stairwells, landings, spirals) and every link and mission point with its annex
		for st: Dictionary in built.get("stair_links", []):
			var slo: Vector3i = (st.lo as Vector3i) - origin
			var shi: Vector3i = (st.hi as Vector3i) - origin
			var top: Vector3i = (st.top as Vector3i) - origin
			var foot: Vector3i = (st.foot as Vector3i) - origin
			_mark(Rect2i(slo.x - 8, slo.z - 8, shi.x - slo.x + 16, shi.z - slo.z + 16), mini(slo.y, foot.y) - 4, maxi(top.y, foot.y) + 4)
		var pts: Array = (built.get("link_points", {}) as Dictionary).values()
		for m: Dictionary in (built.get("mission_points", {}) as Dictionary).values():
			pts.append(m.pos)
		for q: Vector3i in pts:
			var lq := q - origin
			_mark(Rect2i(lq.x - 24, lq.z - 24, 49, 49), lq.y - 6, lq.y + 6)
		for b: Dictionary in built.get("holes", []):               # lane DG: a hole leads through stone the plan has nothing near
			for bx: Array in b.get("boxes", []):
				var dl := (bx[0] as Vector3i) - origin
				var dh := (bx[1] as Vector3i) - origin
				_mark(Rect2i(dl.x - 8, dl.z - 8, dh.x - dl.x + 16, dh.z - dl.z + 16), dl.y - 6, dl.y + 8)
		var edges: Array = []
		if level >= 0 and plan.has("levels"):
			edges = (plan.levels[level] as Dictionary).get("edges", [])
		for e: Dictionary in edges:
			var path: Array = e.path
			var w := int(e.w)
			for i in range(path.size() - 1):
				var p0: Vector3i = path[i]
				var p1: Vector3i = path[i + 1]
				var a := Vector2i(mini(p0.x, p1.x), mini(p0.z, p1.z))
				var b := Vector2i(maxi(p0.x, p1.x), maxi(p0.z, p1.z))
				var m := w / 2 + 12
				_mark(Rect2i(a.x - m, a.y - m, b.x - a.x + 2 * m, b.y - a.y + 2 * m), mini(p0.y, p1.y) - 8, maxi(p0.y, p1.y) + 2)
		for z in sz:
			for x in sx:
				if ylo[x + sx * z] >= 0:
					cols.append(x + sx * z)
		roi_cols = cols.size()
		ra.resize(layer * K)
		rb.resize(layer * K)
		rs.resize(layer * K)
		rn.resize(layer)
		rn.fill(0)
		st_y.resize(layer * K)
		st_n.resize(layer)
		st_n.fill(0)
		st_r.resize(layer * K)
		st_r.fill(0)

	## Air runs of every region column over [ylo - 1, yhi + CAP_H + 2].
	func _runs() -> void:
		# kind per palette id: 0 air, 1 solid, 2 solid that no one stands on (lava)
		var kind := PackedByteArray()
		kind.resize(256)
		for i in 256:
			kind[i] = 0 if solid[i] == 0 else (2 if hazard[i] == 1 else 1)
		var dat := data
		var lay := layer
		var need := CAP_H - STEP           # the shortest air run that can matter (a disc's clear band)
		for ci: int in cols:
			var y0 := ylo[ci] - 1
			var y1 := mini(sy - 1, yhi[ci] + CAP_H + 2)
			# all rock at a stride shorter than any run that matters: no run here can matter (exact, not a guess)
			var any_air := false
			var yy := y0
			while yy <= y1:
				if kind[dat[ci + lay * yy]] == 0:
					any_air = true
					break
				yy += need - 1
			if not any_air and kind[dat[ci + lay * y1]] != 0:
				rn[ci] = 0
				continue
			var n := 0
			var in_air := false
			var start := 0
			var on_solid := false
			var below := 0
			var idx := ci + lay * y0
			for y in range(y0, y1 + 1):
				var kv := kind[dat[idx]]
				idx += lay
				if kv == 0:
					if not in_air:
						in_air = true
						start = y
						on_solid = below == 1 and y > y0
				elif in_air:
					in_air = false
					if n < K:
						var o := ci * K + n
						ra[o] = start
						rb[o] = y
						rs[o] = 1 if on_solid else 0
						n += 1
				below = kv
			if in_air and n < K:
				var o2 := ci * K + n
				ra[o2] = start
				rb[o2] = y1 + 1 + 80     # open above the band: treat as tall
				rs[o2] = 1 if on_solid else 0
				n += 1
			rn[ci] = n

	## True when column ci is clear over [a, b).
	func clear(ci: int, a: int, b: int) -> bool:
		var n := rn[ci]
		for k in n:
			if ra[ci * K + k] <= a and rb[ci * K + k] >= b:
				return true
		return false

	func _stands() -> void:
		for ci: int in cols:
			var n := rn[ci]
			var x := ci % sx
			var z := ci / sx
			if x < 6 or z < 6 or x >= sx - 6 or z >= sz - 6:
				continue
			var m := 0
			for k in n:
				if rs[ci * K + k] == 0:
					continue
				var y := ra[ci * K + k]
				if y > yhi[ci] or y < ylo[ci]:
					continue
				if rb[ci * K + k] - y < CAP_H:
					continue
				# the column to the left stands at the same y: its disc was clear at this y, so only the disc's new
				# right edge needs testing (the same test, done incrementally along the row)
				var test: Array[Vector2i] = offs
				for k2 in st_n[ci - 1]:
					if st_y[(ci - 1) * K + k2] == y:
						test = edge
						break
				var ok := true
				for o: Vector2i in test:
					var cj := ci + o.x + sx * o.y
					if ylo[cj] < 0 or not clear(cj, y + STEP, y + CAP_H):
						ok = false
						break
				if ok and m < K:
					st_y[ci * K + m] = y
					m += 1
			st_n[ci] = m
			stand_count += m

	func nearest(p: Vector3i, rad: int) -> int:
		var best := -1
		var bd := 1 << 30
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var x := p.x + dx
				var z := p.z + dz
				if x < 0 or z < 0 or x >= sx or z >= sz:
					continue
				var ci := x + sx * z
				for k in st_n[ci]:
					var y := st_y[ci * K + k]
					var d := dx * dx + dz * dz + (y - p.y) * (y - p.y) * 4
					if d < bd:
						bd = d
						best = ci * K + k
		return best

	func flood(start: int) -> void:
		var q := PackedInt32Array([start])
		st_r[start] = 1
		reached += 1
		var h := 0
		var dirs := [1, -1, sx, -sx]
		while h < q.size():
			var s := q[h]
			h += 1
			var ci := s / K
			var y := st_y[s]
			for d: int in dirs:
				var cj := ci + d
				if cj < 0 or cj >= layer:
					continue
				for k in st_n[cj]:
					var t := cj * K + k
					if st_r[t] == 1:
						continue
					var y2 := st_y[t]
					if y2 - y > STEP or y - y2 > DROP:
						continue
					st_r[t] = 1
					reached += 1
					q.append(t)

	func reach_in(r: Rect2i, y0: int, y1: int) -> int:
		var n := 0
		for z in range(maxi(r.position.y, 0), mini(r.end.y, sz)):
			for x in range(maxi(r.position.x, 0), mini(r.end.x, sx)):
				var ci := x + sx * z
				for k in st_n[ci]:
					if st_r[ci * K + k] == 1:
						var y := st_y[ci * K + k]
						if y >= y0 and y <= y1:
							n += 1
		return n

	func near(p: Vector3i, rad: int, dy: int) -> bool:
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz > rad * rad:
					continue
				var x := p.x + dx
				var z := p.z + dz
				if x < 0 or z < 0 or x >= sx or z >= sz:
					continue
				var ci := x + sx * z
				for k in st_n[ci]:
					if st_r[ci * K + k] == 1 and absi(st_y[ci * K + k] - p.y) <= dy:
						return true
		return false

	func min_headroom() -> int:
		var best := 999
		for ci: int in cols:
			for k in st_n[ci]:
				if st_r[ci * K + k] == 0:
					continue
				var y := st_y[ci * K + k]
				for j in rn[ci]:
					if ra[ci * K + j] == y:
						var hd := rb[ci * K + j] - y
						if hd < best:
							best = hd
							min_head_at = Vector3i(ci % sx, y, ci / sx)
		return best

	func is_solid(x: int, y: int, z: int) -> bool:
		if x < 0 or z < 0 or y < 0 or x >= sx or z >= sz or y >= sy:
			return false
		return solid[data[x + sx * (z + sz * y)]] == 1

	## Stair clear width: at every step along the flight, the longest run of across-columns whose tread is a stand.
	func stair_width(st: Dictionary, origin: Vector3i) -> int:
		var lo: Vector3i = (st.lo as Vector3i) - origin
		var hi: Vector3i = (st.hi as Vector3i) - origin
		var ax := int(st.axis)
		var s0 := lo.x if ax == 0 else lo.z
		var s1 := hi.x if ax == 0 else hi.z
		var c0 := lo.z if ax == 0 else lo.x
		var c1 := hi.z if ax == 0 else hi.x
		var y0 := lo.y - 2
		var y1 := maxi((st.top as Vector3i).y, (st.foot as Vector3i).y) - origin.y + 2
		var min_w := 999
		for s in range(s0 + 1, s1 - 1):
			var best := 0
			var cur := 0
			for c in range(c0, c1):
				var x := s if ax == 0 else c
				var z := c if ax == 0 else s
				var ci := x + sx * z
				var ok := false
				for j in rn[ci]:
					var y := ra[ci * K + j]
					if rs[ci * K + j] == 1 and y >= y0 and y <= y1 and rb[ci * K + j] - y >= MIN_HEAD:
						ok = true
				if ok:
					cur += 1
					best = maxi(best, cur)
				else:
					cur = 0
			min_w = mini(min_w, best)
		return 0 if min_w == 999 else min_w

	## (clear width, clear height) of a door's opening across its depth, as DungeonWalkability measures it.
	func door_clear(d: Dictionary, origin: Vector3i) -> Vector2i:
		var base: Vector3i = (d.base as Vector3i) - origin
		var n: Vector3i = d.n
		var w := int(d.w)
		var h := int(d.h)
		var depth := int(d.depth)
		var side := Vector3i(absi(n.z), 0, absi(n.x))
		var best := 0
		var run := 0
		for s in range(-w / 2, w - w / 2):
			var ok := true
			for y in MIN_DOOR_H:
				for k in depth:
					var p := base + side * s - n * k + Vector3i(0, y, 0)
					if is_solid(p.x, p.y, p.z):
						ok = false
						break
				if not ok:
					break
			if ok:
				run += 1
				best = maxi(best, run)
			else:
				run = 0
		var ch := 0
		while ch < h + 8:
			var row := true
			for s in range(-MIN_DOOR_W / 2, MIN_DOOR_W - MIN_DOOR_W / 2):
				for k in depth:
					var p := base + side * s - n * k + Vector3i(0, ch, 0)
					if is_solid(p.x, p.y, p.z):
						row = false
						break
				if not row:
					break
			if not row:
				break
			ch += 1
		return Vector2i(best, ch)

	## The flood as {volume-local Vector3i: true}.
	func reach_dict() -> Dictionary:
		var out := {}
		for ci: int in cols:
			for k in st_n[ci]:
				if st_r[ci * K + k] == 1:
					out[Vector3i(ci % sx, st_y[ci * K + k], ci / sx)] = true
		return out
