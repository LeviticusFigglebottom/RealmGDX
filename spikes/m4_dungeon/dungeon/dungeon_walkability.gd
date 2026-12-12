class_name DungeonWalkability
extends RefCounted
## Human-scale 3D capsule reachability & scale lint for procedural M4 dungeons
## (docs/SCALE.md, docs/WALKABILITY.md).
## Mirrors game/tools/walkability.gd's `_Walk` capsule flood-fill:
##   - Capsule height = 26 voxels, radius = 4.5 voxels, step-up = 4 voxels.
##   - Headroom >= 32 voxels (2.0 m) over floors and stair treads (>= 26 strictly clear).
##   - Stairs >= 16 voxels wide, rise <= 4, going >= 5.
##   - Doors >= 12 x 32 clear opening, unblocked.
##   - Also computes a shortest walkable capsule path (entrance -> rooms -> hero_room) for CharacterBody3D verification.

const CAP_H := 26
const CAP_R := 4.5
const STEP := 4
const MIN_HEAD := 32
const MIN_STAIR_W := 16
const MIN_DOOR_W := 12
const MIN_DOOR_H := 32


static func lint(built: Dictionary) -> Dictionary:
	var vol: VoxelVolume = built.volume
	var pal: VoxelPalette = built.pal
	var solid := _solid_table(pal)
	var offs := _disc_offsets()
	var sz := vol.get_size()

	# Restrict Y scan to dungeon floor range [12 .. 60] for blazing fast flood-fill.
	var y_lo := 12
	var y_hi := mini(sz.y - CAP_H - 1, 56)
	var grid := _WalkGrid.new(vol, solid, Vector3i(0, y_lo, 0), Vector3i(sz.x, y_hi, sz.z), offs)

	var ent: Vector3i = built.entrance_pos
	var reach := grid.flood(ent)
	var violations: Array[String] = []

	# 1. Check entrance & every room + hero_room reachability.
	var reached_rooms := {}
	var rooms: Dictionary = built.rooms
	var rkeys := rooms.keys()
	rkeys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for rid: StringName in rkeys:
		var r: Dictionary = rooms[rid]
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		var fy: int = r.floor_y
		var rect := Rect2i(lo.x, lo.z, hi.x - lo.x, hi.z - lo.z)
		var area := grid.reach_area(reach, rect, fy)
		reached_rooms[rid] = area
		if area == 0:
			violations.append("UNREACHABLE_ROOM:%s" % rid)

	var hero_pos: Vector3i = built.hero_room_pos
	var hero_ok := grid.near(reach, Vector2i(hero_pos.x, hero_pos.z), hero_pos.y, 12)
	if not hero_ok:
		violations.append("UNREACHABLE_HERO_ROOM:%s" % hero_pos)

	# 2. Check headroom over reached floors & stair treads.
	var min_head_seen := 999
	for p: Vector3i in reach:
		var h := grid.headroom(p.x, p.y, p.z)
		if h < min_head_seen:
			min_head_seen = h
	if reach.is_empty():
		violations.append("EMPTY_FLOOD")
	elif min_head_seen < CAP_H:
		violations.append("HEADROOM_CAP:%d<%d" % [min_head_seen, CAP_H])

	# 3. Check all stair links (width >= 16, rise <= 4, going >= 5, headroom >= 32, both ends reached).
	for st: Dictionary in built.stair_links:
		if int(st.width) < MIN_STAIR_W:
			violations.append("STAIR_WIDTH:%s:%d<%d" % [st.id, int(st.width), MIN_STAIR_W])
		if float(st.rise) > float(STEP) + 0.01:
			violations.append("STAIR_RISE:%s:%.2f>%d" % [st.id, float(st.rise), STEP])
		if int(st.going) < 5:
			violations.append("STAIR_GOING:%s:%d<5" % [st.id, int(st.going)])
		if int(st.min_headroom) < MIN_HEAD:
			violations.append("STAIR_HEADROOM:%s:%d<%d" % [st.id, int(st.min_headroom), MIN_HEAD])
		var foot: Vector3i = st.foot
		var top: Vector3i = st.top
		if not grid.near(reach, Vector2i(foot.x, foot.z), foot.y, 10):
			violations.append("STAIR_FOOT_UNREACHABLE:%s" % st.id)
		if not grid.near(reach, Vector2i(top.x, top.z), top.y, 10):
			violations.append("STAIR_TOP_UNREACHABLE:%s" % st.id)

	# 4. Check all doorways (clear opening >= 12 x 32, no blocking voxels inside opening).
	for d: Dictionary in built.doors:
		var base: Vector3i = d.base
		var n: Vector3i = d.n
		var w: int = d.w
		var h: int = d.h
		var depth: int = d.depth
		var side := Vector3i(absi(n.z), 0, absi(n.x))
		if n.x > 0 or n.z < 0:
			side = -side
		var clear_w := 0
		for s in range(-w / 2, w - w / 2):
			var col_ok := true
			for k in depth:
				var p := base + side * s - n * k + Vector3i(0, 12, 0)
				if grid.is_solid(p.x, p.y, p.z):
					col_ok = false
					break
			if col_ok:
				clear_w += 1
		var clear_h := 0
		while clear_h < h + 8:
			var row_ok := true
			for k in depth:
				var p := base - n * k + Vector3i(0, clear_h, 0)
				if grid.is_solid(p.x, p.y, p.z):
					row_ok = false
					break
			if not row_ok:
				break
			clear_h += 1
		if clear_w < MIN_DOOR_W:
			violations.append("DOOR_BLOCKED_W:%s:%d<%d" % [d.id, clear_w, MIN_DOOR_W])
		if clear_h < MIN_DOOR_H:
			violations.append("DOOR_BLOCKED_H:%s:%d<%d" % [d.id, clear_h, MIN_DOOR_H])

	# 5. Compute shortest walkable capsule path from entrance -> hero_room_pos for physics walker verification.
	var path := grid.find_path(ent, hero_pos)
	if path.is_empty():
		violations.append("NO_WALK_PATH_TO_HERO")

	return {
		ok = violations.is_empty(),
		violations = violations,
		reached_cells = reach.size(),
		reached_rooms = reached_rooms,
		min_headroom = min_head_seen,
		path_to_hero = path,
	}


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
	var lo: Vector3i
	var hi: Vector3i
	var ny := 0
	var pre := PackedInt32Array()
	var stands := {}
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
		pre.resize(sx * sz * (ny + 1))
		for z in sz:
			for x in sx:
				var base := (z * sx + x) * (ny + 1)
				var acc := 0
				pre[base] = 0
				for k in ny:
					var y := lo.y + k
					acc += solid[data[x + sx * (z + sz * y)]]
					pre[base + k + 1] = acc
		var tops := {}
		for z in sz:
			for x in sx:
				var base := (z * sx + x) * (ny + 1)
				var ys := PackedInt32Array()
				for k in range(1, hi.y - lo.y):
					if pre[base + k] - pre[base + k - 1] == 1 and pre[base + k + 1] - pre[base + k] == 0:
						ys.append(k)
				if not ys.is_empty():
					tops[Vector2i(x, z)] = ys
		var sup: Array[Vector2i] = []
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if dx * dx + dz * dz <= 6:
					sup.append(Vector2i(dx, dz))
		for z in range(5, sz - 5):
			for x in range(5, sx - 5):
				var cand := {}
				for so: Vector2i in sup:
					var t: Variant = tops.get(Vector2i(x + so.x, z + so.y))
					if t != null:
						for k: int in t:
							cand[k] = true
				if cand.is_empty():
					continue
				var base := (z * sx + x) * (ny + 1)
				var ys := PackedInt32Array()
				for k: int in cand:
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
					ys.sort()
					stands[Vector2i(x, z)] = ys

	func is_solid(x: int, y: int, z: int) -> bool:
		if x < 0 or z < 0 or x >= sx or z >= sz or y < 0 or y >= vol.get_size().y:
			return false
		return solid[vol.get_voxel(x, y, z)] == 1

	func headroom(x: int, y: int, z: int) -> int:
		var k := 0
		while k < 80 and not is_solid(x, y + k, z):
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

	## BFS shortest walkable capsule path from a to b (subsampled every 6 voxels for crisp physics steering).
	func find_path(a: Vector3i, b: Vector3i) -> Array[Vector3i]:
		var start := nearest_stand(a)
		var goal := nearest_stand(b)
		var out: Array[Vector3i] = []
		if start.x < 0 or goal.x < 0:
			return out
		var par := {start: start}
		var q: Array[Vector3i] = [start]
		var h := 0
		var found := Vector3i(-1, -1, -1)
		while h < q.size():
			var p := q[h]
			h += 1
			if Vector2i(p.x - goal.x, p.z - goal.z).length_squared() <= 16 and absi(p.y - goal.y) <= 4:
				found = p
				break
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var col := Vector2i(p.x + d.x, p.z + d.y)
				if not stands.has(col):
					continue
				for y: int in stands[col]:
					if y - p.y > STEP or p.y - y > STEP + 2:
						continue
					var n := Vector3i(col.x, y, col.y)
					if not par.has(n):
						par[n] = p
						q.append(n)
		if found.x < 0:
			return out
		var raw: Array[Vector3i] = []
		var cur := found
		while cur != start:
			raw.append(cur)
			cur = par[cur]
		raw.append(start)
		raw.reverse()
		# Thin waypoints cleanly every 8 voxels while preserving all elevation transitions & corners.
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
