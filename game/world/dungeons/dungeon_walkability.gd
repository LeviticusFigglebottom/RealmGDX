class_name DungeonWalkability
extends RefCounted
## Human-scale 3D capsule reachability & scale lint for procedural M4 dungeons
## (docs/SCALE.md, docs/WALKABILITY.md).
## Mirrors game/tools/walkability.gd's `_Walk` capsule flood-fill, with full voxel-level enforcement:
##   - Capsule height = 26 voxels, radius = 4.5 voxels, step-up = 4 voxels.
##   - H1 Headroom >= 32 voxels (2.0 m) measured directly over every reached floor & stair tread.
##   - S3 Stairs >= 16 voxels wide, rise <= 4, going >= 5, headroom >= 32 measured directly in voxels.
##   - D1 Doors >= 12 x 32 full 2D clear opening rectangle across depth, unblocked at every height.
##   - Supports arbitrary non-zero `built.origin` cleanly.
##   - Clearance-aware Dijkstra pathfinding keeps CharacterBody3D centered in corridors, doors, and stairs.

const CAP_H := 26
const CAP_R := 4.5
const STEP := 4
const MIN_HEAD := 32
const MIN_STAIR_W := 16
const MIN_DOOR_W := 12
const MIN_DOOR_H := 32


## `opts.keep_reach = true` adds `reach` (the flood: Dictionary of volume-local Vector3i stand cells -> true) to
## the result, so occupant placement (DungeonOccupants) can stand monsters only where the player can walk.
static func lint(built: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var vol: VoxelVolume = built.volume
	var pal: VoxelPalette = built.pal
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var solid := _solid_table(pal)
	var offs := _disc_offsets()
	var sz := vol.get_size()

	var y_lo := 12
	var y_hi := mini(sz.y - CAP_H - 1, 56)
	var grid := _WalkGrid.new(vol, solid, Vector3i(0, y_lo, 0), Vector3i(sz.x, y_hi, sz.z), offs)

	var ent_local: Vector3i = (built.entrance_pos as Vector3i) - origin
	var hero_local: Vector3i = (built.hero_room_pos as Vector3i) - origin
	var reach := grid.flood(ent_local)
	var violations: Array[String] = []

	# 1. Check entrance & every room + hero_room reachability.
	var reached_rooms := {}
	var rooms: Dictionary = built.rooms
	var rkeys := rooms.keys()
	rkeys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for rid: StringName in rkeys:
		var r: Dictionary = rooms[rid]
		var lo: Vector3i = (r.lo as Vector3i) - origin
		var hi: Vector3i = (r.hi as Vector3i) - origin
		var fy: int = int(r.floor_y) - origin.y
		var rect := Rect2i(lo.x, lo.z, hi.x - lo.x, hi.z - lo.z)
		var area := grid.reach_area(reach, rect, fy)
		reached_rooms[rid] = area
		if area == 0:
			violations.append("UNREACHABLE_ROOM:%s" % rid)

	var hero_ok := grid.near(reach, Vector2i(hero_local.x, hero_local.z), hero_local.y, 12)
	if not hero_ok:
		violations.append("UNREACHABLE_HERO_ROOM:%s" % str(built.hero_room_pos))

	# 2. Enforce SCALE.md H1 headroom >= 32 over every reached floor & stair tread.
	var min_head_seen := 999
	for p: Vector3i in reach:
		var h := grid.headroom(p.x, p.y, p.z, min_head_seen)   # a column taller than the lowest so far cannot lower it
		if h < min_head_seen:
			min_head_seen = h
	if reach.is_empty():
		violations.append("EMPTY_FLOOD")
	elif min_head_seen < MIN_HEAD:
		violations.append("HEADROOM_LOW:%d<%d" % [min_head_seen, MIN_HEAD])

	# 3. Check all stair links directly in voxels (width >= 16, headroom >= 32, rise <= 4, going >= 5, both ends reached).
	for st: Dictionary in built.stair_links:
		if int(st.width) < MIN_STAIR_W:
			violations.append("STAIR_WIDTH:%s:%d<%d" % [st.id, int(st.width), MIN_STAIR_W])
		if float(st.rise) > float(STEP) + 0.01:
			violations.append("STAIR_RISE:%s:%.2f>%d" % [st.id, float(st.rise), STEP])
		if int(st.going) < 5:
			violations.append("STAIR_GOING:%s:%d<5" % [st.id, int(st.going)])
		if int(st.min_headroom) < MIN_HEAD:
			violations.append("STAIR_HEADROOM:%s:%d<%d" % [st.id, int(st.min_headroom), MIN_HEAD])
		var st_meas := _measure_stair_voxels(grid, st, origin)
		if int(st_meas.min_width) < MIN_STAIR_W:
			violations.append("STAIR_VOXEL_WIDTH:%s:%d<%d" % [st.id, int(st_meas.min_width), MIN_STAIR_W])
		if int(st_meas.min_head) < MIN_HEAD:
			violations.append("STAIR_VOXEL_HEADROOM:%s:%d<%d" % [st.id, int(st_meas.min_head), MIN_HEAD])
		var foot: Vector3i = (st.foot as Vector3i) - origin
		var top: Vector3i = (st.top as Vector3i) - origin
		if not grid.near(reach, Vector2i(foot.x, foot.z), foot.y, 10):
			violations.append("STAIR_FOOT_UNREACHABLE:%s" % str(st.id))
		if not grid.near(reach, Vector2i(top.x, top.z), top.y, 10):
			violations.append("STAIR_TOP_UNREACHABLE:%s" % str(st.id))

	# 4. Check all doorways across the FULL 2D rectangle (w x MIN_DOOR_H x depth, SCALE.md D1).
	for d: Dictionary in built.doors:
		var base: Vector3i = (d.base as Vector3i) - origin
		var n: Vector3i = d.n
		var w: int = d.w
		var h: int = d.h
		var depth: int = d.depth
		var side := Vector3i(absi(n.z), 0, absi(n.x))
		if n.x > 0 or n.z < 0:
			side = -side
		var best_clear_w := 0
		var cur_run := 0
		for s in range(-w / 2, w - w / 2):
			var col_clear := true
			for y in range(0, MIN_DOOR_H):
				for k in depth:
					var p := base + side * s - n * k + Vector3i(0, y, 0)
					if grid.is_solid(p.x, p.y, p.z):
						col_clear = false
						break
				if not col_clear:
					break
			if col_clear:
				cur_run += 1
				if cur_run > best_clear_w:
					best_clear_w = cur_run
			else:
				cur_run = 0
		var clear_h := 0
		var h_span_lo := -MIN_DOOR_W / 2
		var h_span_hi := MIN_DOOR_W - MIN_DOOR_W / 2
		while clear_h < h + 8:
			var row_ok := true
			for s in range(h_span_lo, h_span_hi):
				for k in depth:
					var p := base + side * s - n * k + Vector3i(0, clear_h, 0)
					if grid.is_solid(p.x, p.y, p.z):
						row_ok = false
						break
				if not row_ok:
					break
			if not row_ok:
				break
			clear_h += 1
		if best_clear_w < MIN_DOOR_W:
			violations.append("DOOR_BLOCKED_W:%s:%d<%d" % [d.id, best_clear_w, MIN_DOOR_W])
		if clear_h < MIN_DOOR_H:
			violations.append("DOOR_BLOCKED_H:%s:%d<%d" % [d.id, clear_h, MIN_DOOR_H])

	# 5. Compute clearance-aware walkable capsule paths (forward & reverse) in world coordinates.
	var path_fwd_local := grid.find_path(ent_local, hero_local)
	var path_rev_local := grid.find_path(hero_local, ent_local)
	if path_fwd_local.is_empty():
		violations.append("NO_WALK_PATH_TO_HERO")
	var path_fwd: Array[Vector3i] = []
	for p: Vector3i in path_fwd_local:
		path_fwd.append(p + origin)
	var path_rev: Array[Vector3i] = []
	for p: Vector3i in path_rev_local:
		path_rev.append(p + origin)

	var out := {
		ok = violations.is_empty(),
		violations = violations,
		reached_cells = reach.size(),
		reached_rooms = reached_rooms,
		min_headroom = min_head_seen,
		path_to_hero = path_fwd,
		path_from_hero = path_rev,
	}
	if bool(opts.get("keep_reach", false)):
		out["reach"] = reach
	return out


## Directly measures stair clear width & headroom in the actual voxel volume along the full flight.
static func _measure_stair_voxels(grid: _WalkGrid, st: Dictionary, origin: Vector3i) -> Dictionary:
	var lo: Vector3i = (st.lo as Vector3i) - origin
	var hi: Vector3i = (st.hi as Vector3i) - origin
	var axis: int = int(st.axis)
	var y_lo: int = lo.y
	var y_hi: int = maxi(int((st.top as Vector3i).y - origin.y), lo.y)
	var s_lo := lo.x if axis == 0 else lo.z
	var s_hi := hi.x if axis == 0 else hi.z
	var c_lo := lo.z if axis == 0 else lo.x
	var c_hi := hi.z if axis == 0 else hi.x
	var min_w := 999
	var min_h := 999

	for s in range(s_lo, s_hi):
		var best_run := 0
		var cur_run := 0
		for c in range(c_lo, c_hi):
			var vx := s if axis == 0 else c
			var vz := c if axis == 0 else s
			var surf_y := -1
			for y in range(y_hi + 2, y_lo - 1, -1):
				if not grid.is_solid(vx, y, vz) and grid.is_solid(vx, y - 1, vz):
					surf_y = y
					break
			if surf_y < 0:
				cur_run = 0
				continue
			var h := grid.headroom(vx, surf_y, vz)
			if h < min_h:
				min_h = h
			if h >= CAP_H:
				cur_run += 1
				if cur_run > best_run:
					best_run = cur_run
			else:
				cur_run = 0
		if best_run < min_w:
			min_w = best_run
	if min_w == 999:
		min_w = 0
	if min_h == 999:
		min_h = 0
	return {min_width = min_w, min_head = min_h}


static func _solid_table(pal: VoxelPalette) -> PackedByteArray:
	var solid := PackedByteArray()
	solid.resize(256)
	solid.fill(0)
	var e: Array = pal.get("_entries")
	for i in range(1, mini(256, e.size())):
		solid[i] = 1 if float(e[i][1]) <= 0.0 else 0
	return solid


static func _disc_offsets() -> Array[Vector2i]:
	var offs: Array[Vector2i] = []
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			if dx * dx + dz * dz <= 20:
				offs.append(Vector2i(dx, dz))
	return offs


class _WalkGrid:
	var vol: VoxelVolume
	var data: PackedByteArray
	var solid: PackedByteArray
	var sx := 0
	var sz := 0
	var sy := 0
	var lo: Vector3i
	var hi: Vector3i
	var ny := 0
	var pre := PackedInt32Array()
	var stands := {}
	var clearance := {}
	var offs: Array[Vector2i]

	func _init(v: VoxelVolume, sol: PackedByteArray, a: Vector3i, b: Vector3i, o: Array[Vector2i]) -> void:
		vol = v
		data = v.get_data()
		solid = sol
		var size := v.get_size()
		sx = size.x
		sz = size.z
		lo = a
		hi = Vector3i(b.x, mini(b.y, size.y - CAP_H - 1), b.z)
		offs = o
		ny = (hi.y + CAP_H) - lo.y
		sy = size.y
		# P1 perf (round five): the prefix sums and the stand columns row by row on the WorkerThreadPool (the valley's
		# barrow took 2.2 s here on one thread). Same arrays, same stand order (z, then x) as the serial loops.
		var rows: Array = []
		rows.resize(sz)
		var grp := WorkerThreadPool.add_group_task(_pre_row.bind(rows), sz, -1, false, "walk grid prefix")
		WorkerThreadPool.wait_for_group_task_completion(grp)
		pre = PackedInt32Array()
		for z in sz:
			pre.append_array(rows[z])
		var srows: Array = []
		srows.resize(sz)
		grp = WorkerThreadPool.add_group_task(_stand_row.bind(srows), sz, -1, false, "walk grid stands")
		WorkerThreadPool.wait_for_group_task_completion(grp)
		for z in range(5, sz - 5):
			var row_st: Dictionary = srows[z]
			for col: Vector2i in row_st:
				stands[col] = row_st[col]
		for col: Vector2i in stands:
			var clear := 0
			for r in range(1, 5):
				var ring_ok := true
				for d: Vector2i in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
					if not stands.has(col + d):
						ring_ok = false
						break
				if ring_ok:
					clear = r
				else:
					break
			clearance[col] = clear

	func _pre_row(z: int, rows: Array) -> void:
		var r := PackedInt32Array()
		r.resize(sx * (ny + 1))
		for x in sx:
			var base := x * (ny + 1)
			var acc := 0
			r[base] = 0
			for k in ny:
				var y := lo.y + k
				acc += solid[data[x + sx * (z + sz * y)]]
				r[base + k + 1] = acc
		rows[z] = r

	func _stand_row(z: int, srows: Array) -> void:
		var out := {}
		if z >= 5 and z < sz - 5:
			for x in range(5, sx - 5):
				var base := (z * sx + x) * (ny + 1)
				var ys := PackedInt32Array()
				for k in range(1, hi.y - lo.y):
					if pre[base + k] - pre[base + k - 1] != 1 or pre[base + k + 1] - pre[base + k] != 0:
						continue
					if pre[base + k + CAP_H] - pre[base + k] != 0:
						continue
					var ok := true
					for of: Vector2i in offs:
						var b2 := ((z + of.y) * sx + x + of.x) * (ny + 1)
						if pre[b2 + k + CAP_H] - pre[b2 + k + STEP] != 0:
							ok = false
							break
					if ok:
						ys.append(lo.y + k)
				if not ys.is_empty():
					out[Vector2i(x, z)] = ys
		srows[z] = out

	func is_solid(x: int, y: int, z: int) -> bool:
		if x < 0 or z < 0 or x >= sx or z >= sz or y < 0 or y >= vol.get_size().y:
			return false
		return solid[vol.get_voxel(x, y, z)] == 1

	## Open voxels above (x, y, z), at most `cap` (80). P1 perf: reads the volume's bytes, not get_voxel per voxel.
	func headroom(x: int, y: int, z: int, cap := 80) -> int:
		var lim := mini(cap, 80)
		if x < 0 or z < 0 or x >= sx or z >= sz:
			return lim
		var col := x + sx * z
		var layer := sx * sz
		var k := 0
		while k < lim:
			var yy := y + k
			if yy >= 0 and yy < sy and solid[data[col + layer * yy]] == 1:
				break
			k += 1
		return k

	func nearest_stand(seed_p: Vector3i, max_r := 12) -> Vector3i:
		var best := Vector3i(-1, -1, -1)
		var bd := 1 << 30
		for dz in range(-max_r, max_r + 1):
			for dx in range(-max_r, max_r + 1):
				var col := Vector2i(seed_p.x + dx, seed_p.z + dz)
				if stands.has(col):
					for y: int in stands[col]:
						var d := dx * dx + dz * dz + (y - seed_p.y) * (y - seed_p.y) * 4
						if d < bd:
							bd = d
							best = Vector3i(col.x, y, col.y)
		return best

	func flood(seed_p: Vector3i) -> Dictionary:
		var start := nearest_stand(seed_p)
		var seen := {}
		if start.x < 0:
			return seen
		seen[start] = true
		var q: Array[Vector3i] = [start]
		var h := 0
		while h < q.size():
			var p := q[h]
			h += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var col := Vector2i(p.x + d.x, p.z + d.y)
				if not stands.has(col):
					continue
				for y: int in stands[col]:
					if y - p.y > STEP or p.y - y > STEP + 2:
						continue
					var n := Vector3i(col.x, y, col.y)
					if not seen.has(n):
						seen[n] = true
						q.append(n)
		return seen

	func find_path(a: Vector3i, b: Vector3i) -> Array[Vector3i]:
		var start := nearest_stand(a)
		var goal := nearest_stand(b)
		var out: Array[Vector3i] = []
		if start.x < 0 or goal.x < 0:
			return out
		var dist := {start: 0}
		var par := {start: start}
		const MAX_W := 16
		var buckets: Array = []
		for _bi in MAX_W:
			buckets.append([])
		(buckets[0] as Array).append(start)
		var cur_d := 0
		var in_q := 1
		var found := Vector3i(-1, -1, -1)
		while in_q > 0:
			while (buckets[cur_d % MAX_W] as Array).is_empty():
				cur_d += 1
			var bkt: Array = buckets[cur_d % MAX_W]
			var p: Vector3i = bkt.pop_back()
			in_q -= 1
			if int(dist[p]) < cur_d:
				continue
			if Vector2i(p.x - goal.x, p.z - goal.z).length_squared() <= 16 and absi(p.y - goal.y) <= 4:
				found = p
				break
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var col := Vector2i(p.x + d.x, p.z + d.y)
				if not stands.has(col):
					continue
				var cl: int = int(clearance.get(col, 0))
				var step_cost := 1 + (4 - cl) * 3
				for y: int in stands[col]:
					if y - p.y > STEP or p.y - y > STEP + 2:
						continue
					var n := Vector3i(col.x, y, col.y)
					var nd := cur_d + step_cost
					if not dist.has(n) or nd < int(dist[n]):
						dist[n] = nd
						par[n] = p
						(buckets[nd % MAX_W] as Array).append(n)
						in_q += 1
		if found.x < 0:
			return out
		var raw: Array[Vector3i] = []
		var cur := found
		while cur != start:
			raw.append(cur)
			cur = par[cur]
		raw.append(start)
		raw.reverse()
		out.append(raw[0])
		for i in range(1, raw.size() - 1):
			var prev := out[-1]
			var p := raw[i]
			var nxt := raw[i + 1]
			var turn := (p.x - prev.x != nxt.x - p.x) or (p.z - prev.z != nxt.z - p.z)
			var elev := p.y != prev.y
			if elev or (turn and Vector2i(p.x - prev.x, p.z - prev.z).length() >= 4.0) or Vector2i(p.x - prev.x, p.z - prev.z).length() >= 10.0:
				out.append(p)
		if out[-1] != raw[-1]:
			out.append(raw[-1])
		return out

	func reach_area(seen: Dictionary, r: Rect2i, y: int) -> int:
		var n := 0
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if seen.has(Vector3i(x, y, z)) or seen.has(Vector3i(x, y + 1, z)):
					n += 1
		return n

	func near(seen: Dictionary, p: Vector2i, y: int, rad: int) -> bool:
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad:
					for dy in range(-2, 3):
						if seen.has(Vector3i(p.x + dx, y + dy, p.y + dz)):
							return true
		return false
