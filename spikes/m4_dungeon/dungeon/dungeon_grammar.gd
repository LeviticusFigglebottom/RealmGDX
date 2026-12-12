class_name DungeonGrammar
extends RefCounted
## Deterministic M4 procedural small dungeon generator + operations-only realizer.
## Produces an operations-only dungeon graph on a 3x3 Barony-scaled grid:
##   - 1 Entry Vestibule + 4..6 connected rooms/corridors/alcoves with tactical loops,
##     framed doorways (20x40), and compliant vertical stairs (>= 20 vox wide, rise=4, going=6, headroom >= 40)
##   - 1 oversized Hero Room (2x1 merged chamber):
##       * &"reliquary"  - Flooded Reliquary (sunken VoxelLiquid pool, dry perimeter walkways + bridge dais, daylight crack)
##       * &"crypt"      - Collapsed Vaulted Crypt (ashlar vault ribs, ossuary skull wall, sarcophagi, warm squatter camp)
##       * &"strongroom" - Bandit Strongroom (half-timbered vault, iron portcullis arch, gold chests, war table, sleeping cat)
##   - Strict `content.gore` (off / low / full) isolation: only voxels strictly inside `dark_anchors` bounds change.
##
## Determinism contract: zero randf()/randi(); every choice uses a deterministic integer counter hash.
## Multiplayer contract: zero player singletons.

const SIZE := Vector3i(320, 128, 320)
const PITCH := 92                  # 3x3 room cell pitch (voxels)
const ORIGIN_XZ := 68              # cell (0, 0) centre at (68, 68); cell (2, 2) at (252, 252)
const Y_LOWER := 24                # lower tier floor (leaves 24 vox beneath for sunken pools/drains)
const Y_UPPER := 40                # upper tier floor (delta = 16 vox = 4 risers x 4 rise exact)
const ROOM_HALF := 28              # normal room 56x56 interior -> 36-vox gap between rooms
const HERO_HALF_W := 30            # hero room 60 wide x 152 long
const CORR_W := 26                 # corridor width (voxels)
const STAIR_W := 22                # stair width (>= 16 vox per SCALE.md S3)
const STAIR_GOING := 6             # tread depth (>= 5 vox per SCALE.md S2)
const STAIR_RISE := 4              # step rise (<= 4 vox per SCALE.md S1)
const DOOR_W := 20                 # dungeon door opening width (>= 12 vox per SCALE.md D1)
const DOOR_H := 40                 # dungeon door opening height (>= 32 vox per SCALE.md D1)

const THEMES: Array[StringName] = [&"reliquary", &"crypt", &"strongroom"]
const ROOM_ROLES: Array[StringName] = [&"guardroom", &"larder", &"barracks", &"study", &"cistern"]

const BIOME_PROFILE := {
	&"mixed_forest": {moss = 0.25, wall = &"cobble", root_chance = 0.018, hmoss_chance = 0.015, puddle = true},
	&"lakeland":     {moss = 0.65, wall = &"cobble", root_chance = 0.015, hmoss_chance = 0.035, puddle = true},
	&"pine_upland":  {moss = 0.10, wall = &"cobble", root_chance = 0.025, hmoss_chance = 0.008, puddle = false},
	&"deepwood":     {moss = 0.55, wall = &"cobble", root_chance = 0.035, hmoss_chance = 0.030, puddle = true},
	&"meadow":       {moss = 0.20, wall = &"ashlar", root_chance = 0.014, hmoss_chance = 0.012, puddle = false},
	&"cave":         {moss = 0.40, wall = &"cobble", root_chance = 0.010, hmoss_chance = 0.028, puddle = true},
}


# ---------- deterministic counter RNG (no randf/randi) ----------

static func _mix(a: int, b: int, c: int) -> int:
	var h: int = ((a * 0x9E3779B1) ^ (b * 0x85EBCA77) ^ (c * 0xC2B2AE3D) ^ 0x27D4EB2F) & 0xFFFFFFFF
	h = ((h ^ (h >> 15)) * 0x85EBCA6B) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 0xC2B2AE35) & 0xFFFFFFFF
	h = (h ^ (h >> 16)) & 0x7FFFFFFF
	return h


static func _rng_i(seed_val: int, stream: int, idx: int, lo: int, hi_inclusive: int) -> int:
	if hi_inclusive <= lo:
		return lo
	return lo + (_mix(seed_val, stream, idx) % (hi_inclusive - lo + 1))


static func _rng_f(seed_val: int, stream: int, idx: int) -> float:
	return float(_mix(seed_val, stream, idx) % 100000) / 100000.0


static func _cell_center(g: Vector2i) -> Vector2i:
	return Vector2i(ORIGIN_XZ + g.x * PITCH, ORIGIN_XZ + g.y * PITCH)


# ---------- planner: graph -> DungeonPlan ----------

static func generate(seed_val: int, biome: StringName = &"mixed_forest", theme_kind: StringName = &"auto", gore_level: StringName = &"low") -> DungeonPlan:
	var plan := DungeonPlan.new()
	plan.seed = seed_val
	plan.biome = biome if BIOME_PROFILE.has(biome) else &"mixed_forest"
	plan.theme_kind = theme_kind if theme_kind in THEMES else THEMES[_rng_i(seed_val, 10, 0, 0, THEMES.size() - 1)]
	plan.origin_story = plan.theme_kind
	plan.gore_level = gore_level if gore_level in [&"off", &"low", &"full"] else &"low"
	plan.size = SIZE
	plan.floor_y = Y_LOWER
	plan.upper_floor_y = Y_UPPER
	plan.bay = DungeonBuilder.BAY

	# 1. Pick Hero Room 2x1 pair on the 3x3 grid (12 possible adjacent pairs, varied by seed).
	var pairs: Array = []
	for gz in 3:
		for gx in 2:
			pairs.append([Vector2i(gx, gz), Vector2i(gx + 1, gz), 0])
	for gx in 3:
		for gz in 2:
			pairs.append([Vector2i(gx, gz), Vector2i(gx, gz + 1), 2])
	var hp: Array = pairs[_rng_i(seed_val, 11, 0, 0, pairs.size() - 1)]
	var h0: Vector2i = hp[0]
	var h1: Vector2i = hp[1]
	var hero_axis: int = hp[2]
	var hero_cells: Array[Vector2i] = [h0, h1]

	# 2. Pick Entry Vestibule cell farthest (Manhattan >= 2) from the Hero Room cells.
	var vest_cands: Array[Vector2i] = []
	var max_dist := -1
	for gz in 3:
		for gx in 3:
			var g := Vector2i(gx, gz)
			if g in hero_cells:
				continue
			var d := mini(absi(g.x - h0.x) + absi(g.y - h0.y), absi(g.x - h1.x) + absi(g.y - h1.y))
			if d > max_dist:
				max_dist = d
				vest_cands = [g]
			elif d == max_dist:
				vest_cands.append(g)
	var vest_cell: Vector2i = vest_cands[_rng_i(seed_val, 12, 0, 0, vest_cands.size() - 1)]

	# 3. Grow a connected room graph of 4..5 mid rooms (so 6..7 rooms + alcove) with guaranteed loop potential.
	var target_mid_cells := _rng_i(seed_val, 13, 0, 4, 5)  # + vestibule + hero = 6..7 rooms (+ alcove)
	var active: Dictionary = {}  # Vector2i -> room_id
	active[vest_cell] = &"vestibule"
	active[h0] = &"hero_room"
	active[h1] = &"hero_room"

	# Connect vestibule to hero room via a deterministic Manhattan L-path first (guarantees connectivity).
	var cur := vest_cell
	var target_h := h0 if (absi(vest_cell.x - h0.x) + absi(vest_cell.y - h0.y) <= absi(vest_cell.x - h1.x) + absi(vest_cell.y - h1.y)) else h1
	var mid_idx := 0
	var x_first := _rng_i(seed_val, 14, 0, 0, 1) == 0
	var guard_iter := 0
	while cur != target_h and guard_iter < 12:
		guard_iter += 1
		var step := Vector2i.ZERO
		if x_first:
			if cur.x != target_h.x:
				step.x = signi(target_h.x - cur.x)
			elif cur.y != target_h.y:
				step.y = signi(target_h.y - cur.y)
		else:
			if cur.y != target_h.y:
				step.y = signi(target_h.y - cur.y)
			elif cur.x != target_h.x:
				step.x = signi(target_h.x - cur.x)
		cur += step
		if not active.has(cur):
			mid_idx += 1
			active[cur] = StringName("room_%d" % mid_idx)

	# Expand active cells until we reach target_mid_cells + 1 (vestibule) + 2 (hero) cells.
	# Prioritize frontier cells adjacent to >= 2 distinct rooms so every dungeon has >= 1 real loop.
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var expand_try := 0
	while mid_idx < target_mid_cells and expand_try < 48:
		expand_try += 1
		var loop_frontier: Array[Vector2i] = []
		var any_frontier: Array[Vector2i] = []
		for gz in 3:
			for gx in 3:
				var g := Vector2i(gx, gz)
				if active.has(g):
					continue
				var adj_rooms := {}
				for d: Vector2i in dirs:
					if active.has(g + d):
						adj_rooms[active[g + d]] = true
				if adj_rooms.size() >= 2:
					loop_frontier.append(g)
				if adj_rooms.size() >= 1:
					any_frontier.append(g)
		var pool := loop_frontier if not loop_frontier.is_empty() else any_frontier
		if pool.is_empty():
			break
		var pick: Vector2i = pool[_rng_i(seed_val, 15, expand_try, 0, pool.size() - 1)]
		mid_idx += 1
		active[pick] = StringName("room_%d" % mid_idx)

	# 4. Collect unique room ids and compute BFS distance from vestibule for elevation tiering.
	var room_cells: Dictionary = {}  # room_id -> Array[Vector2i]
	for g: Vector2i in active:
		var rid: StringName = active[g]
		if not room_cells.has(rid):
			room_cells[rid] = []
		(room_cells[rid] as Array).append(g)
	var room_ids: Array = room_cells.keys()
	room_ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))

	# Build cell-level adjacency between distinct rooms.
	var cell_edges: Array = []  # [{a_room, b_room, a_cell, b_cell, axis}]
	var seen_cell_pair := {}
	for gz in 3:
		for gx in 3:
			var a := Vector2i(gx, gz)
			if not active.has(a):
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b := a + d
				if not active.has(b):
					continue
				var ra: StringName = active[a]
				var rb: StringName = active[b]
				if ra == rb:
					continue
				var k := "%s|%s|%d,%d|%d,%d" % [ra, rb, a.x, a.y, b.x, b.y]
				if not seen_cell_pair.has(k):
					seen_cell_pair[k] = true
					cell_edges.append({a_room = ra, b_room = rb, a_cell = a, b_cell = b, axis = 0 if d.x != 0 else 2})

	# Spanning tree from vestibule + 1..2 loop edges between distinct rooms.
	var visited := {&"vestibule": true}
	var tree_edges: Array = []
	var extra_edges: Array = []
	var connected_pairs := {}
	var st_iter := 0
	while visited.size() < room_ids.size() and st_iter < 64:
		st_iter += 1
		var cands: Array = []
		for e: Dictionary in cell_edges:
			var va := visited.has(e.a_room)
			var vb := visited.has(e.b_room)
			if va != vb:
				cands.append(e)
		if cands.is_empty():
			break
		var chosen: Dictionary = cands[_rng_i(seed_val, 20, st_iter, 0, cands.size() - 1)]
		tree_edges.append(chosen)
		var pk := _pair_key(chosen.a_room, chosen.b_room)
		connected_pairs[pk] = true
		visited[chosen.a_room] = true
		visited[chosen.b_room] = true

	# Add up to 2 loop corridors connecting adjacent rooms not yet linked.
	var loop_cands: Array = []
	for e: Dictionary in cell_edges:
		var pk := _pair_key(e.a_room, e.b_room)
		if not connected_pairs.has(pk):
			loop_cands.append(e)
	var max_loops := mini(2, loop_cands.size())
	for li in max_loops:
		var idx := _rng_i(seed_val, 21, li, 0, loop_cands.size() - 1)
		var chosen: Dictionary = loop_cands[idx]
		loop_cands.remove_at(idx)
		var pk := _pair_key(chosen.a_room, chosen.b_room)
		if not connected_pairs.has(pk):
			connected_pairs[pk] = true
			var lc := chosen.duplicate()
			lc.is_loop = true
			extra_edges.append(lc)

	var all_edges: Array = []
	for e: Dictionary in tree_edges:
		var ec := e.duplicate()
		ec.is_loop = false
		all_edges.append(ec)
	all_edges.append_array(extra_edges)

	# 5. Compute graph depth from vestibule & assign elevation tiers (Upper=40, Lower=24).
	# Reliquary & Crypt always place Hero Room on Y_LOWER (24) descending from Y_UPPER (40);
	# Strongroom can ascend from Y_LOWER (24) to Y_UPPER (40) on odd seeds for variety!
	var depth := {&"vestibule": 0}
	var bfs_q: Array[StringName] = [&"vestibule"]
	var bfs_h := 0
	while bfs_h < bfs_q.size():
		var u := bfs_q[bfs_h]
		bfs_h += 1
		for e: Dictionary in all_edges:
			var nxt := &""
			if e.a_room == u:
				nxt = e.b_room
			elif e.b_room == u:
				nxt = e.a_room
			if nxt != &"" and not depth.has(nxt):
				depth[nxt] = int(depth[u]) + 1
				bfs_q.append(nxt)

	var ascend_to_hero := (plan.theme_kind == &"strongroom" and (seed_val % 2 == 1))
	var vest_y := Y_LOWER if ascend_to_hero else Y_UPPER
	var hero_y := Y_UPPER if ascend_to_hero else Y_LOWER
	var hero_depth := int(depth.get(&"hero_room", 2))
	var split_depth := maxi(1, hero_depth)  # rooms at depth < split_depth get vest_y; >= split_depth get hero_y

	var room_y := {}
	for rid: StringName in room_ids:
		if rid == &"hero_room":
			room_y[rid] = hero_y
		elif rid == &"vestibule":
			room_y[rid] = vest_y
		else:
			room_y[rid] = vest_y if int(depth.get(rid, 1)) < split_depth else hero_y

	# 6. Materialise room boxes in plan.rooms.
	var profile: Dictionary = BIOME_PROFILE[plan.biome]
	var role_offset := _rng_i(seed_val, 30, 0, 0, ROOM_ROLES.size() - 1)
	var mid_counter := 0
	for rid: StringName in room_ids:
		var fy: int = room_y[rid]
		if rid == &"hero_room":
			var c0 := _cell_center(h0)
			var c1 := _cell_center(h1)
			var lo_x := mini(c0.x, c1.x) - (ROOM_HALF if hero_axis == 0 else HERO_HALF_W)
			var hi_x := maxi(c0.x, c1.x) + (ROOM_HALF if hero_axis == 0 else HERO_HALF_W)
			var lo_z := mini(c0.y, c1.y) - (HERO_HALF_W if hero_axis == 0 else ROOM_HALF)
			var hi_z := maxi(c0.y, c1.y) + (HERO_HALF_W if hero_axis == 0 else ROOM_HALF)
			var hh := 68 if fy == Y_LOWER else 62
			plan.rooms[rid] = {
				id = rid,
				kind = &"hero_room",
				theme_kind = plan.theme_kind,
				grid = [h0, h1],
				hero_axis = hero_axis,
				lo = Vector3i(lo_x, fy, lo_z),
				hi = Vector3i(hi_x, fy + hh, hi_z),
				floor_y = fy,
				ceiling_h = hh,
				floor_style = &"cflag" if plan.theme_kind != &"strongroom" else &"flag",
				ceiling_style = &"vault" if plan.theme_kind != &"strongroom" else &"plank",
				wall_style = &"ashlar" if plan.theme_kind != &"strongroom" else &"cobble",
				exits = [],
			}
			plan.hero_room_id = rid
			plan.hero_room_pos = Vector3i((lo_x + hi_x) / 2, fy, (lo_z + hi_z) / 2)
			# For reliquary, keep hero_room_pos on the central dry dais/walkway (centre is dry dais at fy).
		else:
			var g: Vector2i = (room_cells[rid] as Array)[0]
			var cc := _cell_center(g)
			var hw := ROOM_HALF - _rng_i(seed_val, 31, mid_counter, 0, 2)
			var hd := ROOM_HALF - _rng_i(seed_val, 32, mid_counter, 0, 2)
			var ch := 48 + _rng_i(seed_val, 33, mid_counter, 0, 6)
			var role: StringName = &"vestibule" if rid == &"vestibule" else ROOM_ROLES[(role_offset + mid_counter) % ROOM_ROLES.size()]
			if rid != &"vestibule":
				mid_counter += 1
			var fl_style: StringName = &"flag" if role in [&"vestibule", &"guardroom", &"study"] else (&"plank" if role == &"barracks" else &"dirt")
			var ce_style: StringName = &"plank" if role in [&"vestibule", &"barracks", &"study"] else &"rock"
			var wa_style: StringName = profile.wall if role != &"study" else &"ashlar"
			plan.rooms[rid] = {
				id = rid,
				kind = role,
				grid = [g],
				lo = Vector3i(cc.x - hw, fy, cc.y - hd),
				hi = Vector3i(cc.x + hw, fy + ch, cc.y + hd),
				floor_y = fy,
				ceiling_h = ch,
				floor_style = fl_style,
				ceiling_style = ce_style,
				wall_style = wa_style,
				exits = [],
			}
			if rid == &"vestibule":
				plan.entrance_room_id = rid
				plan.entrance_pos = Vector3i(cc.x, fy, cc.y)

	# 7. Add 1 recessed alcove room off a mid-room on a free perimeter wall so every seed has an alcove!
	_attach_alcove(plan, active, seed_val)

	# 8. Build corridor, door, and stair_link records for every edge.
	var corr_idx := 0
	for e: Dictionary in all_edges:
		corr_idx += 1
		var ra: Dictionary = plan.rooms[e.a_room]
		var rb: Dictionary = plan.rooms[e.b_room]
		var ca := _cell_center(e.a_cell)
		var cb := _cell_center(e.b_cell)
		var axis: int = e.axis
		var ya: int = ra.floor_y
		var yb: int = rb.floor_y
		var is_stair := (ya != yb)

		var c_lo: Vector3i
		var c_hi: Vector3i
		if axis == 0:
			var x_start := mini(ra.hi.x, rb.hi.x)
			var x_end := maxi(ra.lo.x, rb.lo.x)
			var zc := ca.y
			var w := STAIR_W if is_stair else CORR_W
			var y_min := mini(ya, yb)
			var y_top := maxi(y_min + 44, maxi(ya, yb) + 44)
			c_lo = Vector3i(x_start, y_min, zc - w / 2)
			c_hi = Vector3i(x_end, y_top, zc + w - w / 2)
			(ra.exits as Array).append(Vector3i(x_start if ra.hi.x == x_start else x_end, ya, zc))
			(rb.exits as Array).append(Vector3i(x_end if rb.lo.x == x_end else x_start, yb, zc))
		else:
			var z_start := mini(ra.hi.z, rb.hi.z)
			var z_end := maxi(ra.lo.z, rb.lo.z)
			var xc := ca.x
			var w := STAIR_W if is_stair else CORR_W
			var y_min := mini(ya, yb)
			var y_top := maxi(y_min + 44, maxi(ya, yb) + 44)
			c_lo = Vector3i(xc - w / 2, y_min, z_start)
			c_hi = Vector3i(xc + w - w / 2, y_top, z_end)
			(ra.exits as Array).append(Vector3i(xc, ya, z_start if ra.hi.z == z_start else z_end))
			(rb.exits as Array).append(Vector3i(xc, yb, z_end if rb.lo.z == z_end else z_start))

		var cid := StringName("corr_%d" % corr_idx)
		var crecord := {
			id = cid,
			from = e.a_room,
			to = e.b_room,
			lo = c_lo,
			hi = c_hi,
			axis = axis,
			is_loop = bool(e.get("is_loop", false)),
			is_stair = is_stair,
			floor_y = mini(ya, yb),
			from_y = ya,
			to_y = yb,
		}
		plan.corridors.append(crecord)

		if is_stair:
			var y_lo := mini(ya, yb)
			var y_hi := maxi(ya, yb)
			# Determine direction toward y_hi along axis (+1 or -1).
			var dir_to_hi := 1
			if axis == 0:
				var x_a_mid: int = (int(ra.lo.x) + int(ra.hi.x)) / 2
				var x_b_mid: int = (int(rb.lo.x) + int(rb.hi.x)) / 2
				dir_to_hi = 1 if ((yb > ya and x_b_mid > x_a_mid) or (ya > yb and x_a_mid > x_b_mid)) else -1
			else:
				var z_a_mid: int = (int(ra.lo.z) + int(ra.hi.z)) / 2
				var z_b_mid: int = (int(rb.lo.z) + int(rb.hi.z)) / 2
				dir_to_hi = 1 if ((yb > ya and z_b_mid > z_a_mid) or (ya > yb and z_a_mid > z_b_mid)) else -1
			var risers := ceili(float(y_hi - y_lo) / float(STAIR_RISE))
			plan.stair_links.append({
				id = StringName("stair_%d" % (plan.stair_links.size() + 1)),
				corridor_id = cid,
				from_room = e.a_room if ya == y_lo else e.b_room,
				to_room = e.b_room if ya == y_lo else e.a_room,
				corr_lo = c_lo,
				corr_hi = c_hi,
				y_lo = y_lo,
				y_hi = y_hi,
				axis = axis,
				dir = dir_to_hi,
				width = STAIR_W,
				risers = risers,
				rise = float(y_hi - y_lo) / float(risers),
				going = STAIR_GOING,
				ceiling_y = c_hi.y,
				min_headroom = c_hi.y - y_hi,
			})
		else:
			# Framed dungeon doorway at the corridor midpoint (20x40 open leaf, never blocking).
			var mid_x := (c_lo.x + c_hi.x) / 2
			var mid_z := (c_lo.z + c_hi.z) / 2
			var nrm := Vector3i(1, 0, 0) if axis == 0 else Vector3i(0, 0, 1)
			var style := &"bars" if (e.a_room == &"hero_room" or e.b_room == &"hero_room") and plan.theme_kind == &"strongroom" else &"guest"
			plan.doors.append({
				id = StringName("door_%d" % (plan.doors.size() + 1)),
				corridor_id = cid,
				room_a = e.a_room,
				room_b = e.b_room,
				base = Vector3i(mid_x + (3 if axis == 0 else 0), ya, mid_z + (3 if axis == 2 else 0)),
				n = nrm,
				w = DOOR_W,
				h = DOOR_H,
				depth = 6,
				style = style,
				open = true,
				locked = false,
			})

	# 9. Declare loot anchors & explicit dark/gore anchors (strictly isolated bounding boxes).
	_plan_anchors(plan, seed_val)
	return plan


static func _pair_key(a: StringName, b: StringName) -> String:
	var sa := String(a)
	var sb := String(b)
	return "%s|%s" % [sa, sb] if sa < sb else "%s|%s" % [sb, sa]


static func _attach_alcove(plan: DungeonPlan, active: Dictionary, seed_val: int) -> void:
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var host_cands: Array = []
	for rid: StringName in plan.rooms:
		if rid == &"hero_room" or rid == &"vestibule":
			continue
		var r: Dictionary = plan.rooms[rid]
		var g: Vector2i = r.grid[0]
		for d: Vector2i in dirs:
			var ng := g + d
			var in_bounds := ng.x >= 0 and ng.x < 3 and ng.y >= 0 and ng.y < 3
			if in_bounds and active.has(ng):
				continue
			# Check voxel margin inside volume (alcove sticks out 22 voxels from room wall).
			var lo: Vector3i = r.lo
			var hi: Vector3i = r.hi
			var ok := true
			if d.x > 0 and hi.x + 26 >= plan.size.x - 6:
				ok = false
			if d.x < 0 and lo.x - 26 < 6:
				ok = false
			if d.y > 0 and hi.z + 26 >= plan.size.z - 6:
				ok = false
			if d.y < 0 and lo.z - 26 < 6:
				ok = false
			if ok:
				host_cands.append([rid, d])
	if host_cands.is_empty():
		return
	var pick: Array = host_cands[_rng_i(seed_val, 35, 0, 0, host_cands.size() - 1)]
	var hrid: StringName = pick[0]
	var d: Vector2i = pick[1]
	var hr: Dictionary = plan.rooms[hrid]
	var fy: int = hr.floor_y
	var cx: int = (hr.lo.x + hr.hi.x) / 2
	var cz: int = (hr.lo.z + hr.hi.z) / 2
	var alo: Vector3i
	var ahi: Vector3i
	if d.x > 0:
		alo = Vector3i(hr.hi.x, fy, cz - 14)
		ahi = Vector3i(hr.hi.x + 22, fy + 44, cz + 14)
		(hr.exits as Array).append(Vector3i(hr.hi.x, fy, cz))
	elif d.x < 0:
		alo = Vector3i(hr.lo.x - 22, fy, cz - 14)
		ahi = Vector3i(hr.lo.x, fy + 44, cz + 14)
		(hr.exits as Array).append(Vector3i(hr.lo.x, fy, cz))
	elif d.y > 0:
		alo = Vector3i(cx - 14, fy, hr.hi.z)
		ahi = Vector3i(cx + 14, fy + 44, hr.hi.z + 22)
		(hr.exits as Array).append(Vector3i(cx, fy, hr.hi.z))
	else:
		alo = Vector3i(cx - 14, fy, hr.lo.z - 22)
		ahi = Vector3i(cx + 14, fy + 44, hr.lo.z)
		(hr.exits as Array).append(Vector3i(cx, fy, hr.lo.z))
	plan.rooms[&"alcove_1"] = {
		id = &"alcove_1",
		kind = &"alcove",
		host = hrid,
		dir = d,
		grid = [],
		lo = alo,
		hi = ahi,
		floor_y = fy,
		ceiling_h = 44,
		floor_style = &"flag",
		ceiling_style = &"rock",
		wall_style = &"ashlar",
		exits = [Vector3i((alo.x + ahi.x) / 2, fy, (alo.z + ahi.z) / 2)],
	}


static func _plan_anchors(plan: DungeonPlan, seed_val: int) -> void:
	# Hero Room main loot anchor + dark anchor.
	var hr: Dictionary = plan.rooms[&"hero_room"]
	var hlo: Vector3i = hr.lo
	var hhi: Vector3i = hr.hi
	var hfy: int = hr.floor_y
	var hcx: int = (hlo.x + hhi.x) / 2
	var hcz: int = (hlo.z + hhi.z) / 2
	plan.loot_anchors.append({
		id = &"hero_hoard",
		room = &"hero_room",
		kind = &"reliquary_chest" if plan.theme_kind == &"reliquary" else (&"sarcophagus_hoard" if plan.theme_kind == &"crypt" else &"strongbox_hoard"),
		pos = Vector3i(hcx, hfy, hcz),
		tier = 3,
	})
	# Hero dark anchor: placed along a non-blocking floor/wall corner pad inside the Hero Room.
	var d_lo := Vector3i(hlo.x + 6, hfy - 1, hlo.z + 6)
	var d_hi := Vector3i(hlo.x + 20, hfy + 22, hlo.z + 18)
	plan.dark_anchors.append({
		id = &"hero_dark_1",
		room = &"hero_room",
		kind = &"shackle_stain",
		pos = Vector3i(hlo.x + 12, hfy, hlo.z + 10),
		bounds_lo = d_lo,
		bounds_hi = d_hi,
		facing = Vector3i(0, 0, 1),
	})
	# Side room loot + dark anchor.
	var side_idx := 0
	var rkeys := plan.rooms.keys()
	rkeys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for rid: StringName in rkeys:
		if rid == &"hero_room" or rid == &"vestibule":
			continue
		var r: Dictionary = plan.rooms[rid]
		var rlo: Vector3i = r.lo
		var rhi: Vector3i = r.hi
		var rfy: int = r.floor_y
		if rid == &"alcove_1":
			plan.loot_anchors.append({
				id = &"alcove_cache",
				room = rid,
				kind = &"alcove_chest",
				pos = Vector3i((rlo.x + rhi.x) / 2, rfy, (rlo.z + rhi.z) / 2),
				tier = 2,
			})
		elif side_idx == 0:
			plan.loot_anchors.append({
				id = StringName("cache_%s" % rid),
				room = rid,
				kind = &"supply_crate",
				pos = Vector3i(rhi.x - 10, rfy, rhi.z - 10),
				tier = 1,
			})
			# Second dark anchor: floor stain + wall corner in first mid room (guaranteed clear of center cross).
			plan.dark_anchors.append({
				id = &"side_dark_1",
				room = rid,
				kind = &"stain_patch",
				pos = Vector3i(rlo.x + 9, rfy, rhi.z - 9),
				bounds_lo = Vector3i(rlo.x + 3, rfy - 1, rhi.z - 15),
				bounds_hi = Vector3i(rlo.x + 16, rfy + 16, rhi.z - 2),
				facing = Vector3i(1, 0, 0),
			})
		side_idx += 1
	# Also compute daylight shaft target inside Hero Room.
	plan.shaft = Vector2i(hcx + _rng_i(seed_val, 40, 0, -6, 6), hcz + _rng_i(seed_val, 41, 0, -4, 4))


# ---------- realizer: DungeonPlan -> voxels (+ optional VoxelWorld stamp) ----------

static func build(plan: DungeonPlan, world: Object = null, origin := Vector3i.ZERO) -> Dictionary:
	var b := DungeonBuilder.new(plan)
	b.create_volume()
	var k := BedroomKit.new(b)
	var profile: Dictionary = BIOME_PROFILE.get(plan.biome, BIOME_PROFILE[&"mixed_forest"])

	# Pass 1: Fill solid bedrock.
	b.volume.fill_box(Vector3i.ZERO, plan.size - Vector3i.ONE, b.pal.groups[&"drock"][1])

	# Pass 2: Carve all rooms and corridors (operations-only).
	var rkeys := plan.rooms.keys()
	rkeys.sort_custom(func(a: StringName, b_k: StringName) -> bool: return String(a) < String(b_k))
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		b.carve(r.lo, r.hi)
	for c: Dictionary in plan.corridors:
		b.carve(c.lo, c.hi)

	# Pass 3: Dress walls, floors, and ceilings (order deterministic by sorted room id).
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		b.dress(r, r.floor_style, r.ceiling_style, r.wall_style, float(profile.moss))
	for c: Dictionary in plan.corridors:
		if not c.is_stair:
			b.dress(c, &"flag" if not c.is_loop else &"dirt", &"plank", profile.wall, float(profile.moss))

	# Pass 4: Build compliant vertical stairs & framed flat-corridor doorways.
	var built_stairs: Array = []
	for st: Dictionary in plan.stair_links:
		var res := b.build_stair_flight(
			st.corr_lo, st.corr_hi,
			int(st.y_lo), int(st.y_hi), int(st.axis), int(st.dir),
			int(st.going), STAIR_RISE,
			&"cstone" if plan.theme_kind == &"crypt" else &"dcobble"
		)
		res.id = st.id
		res.from_room = st.from_room
		res.to_room = st.to_room
		built_stairs.append(res)

	for c: Dictionary in plan.corridors:
		if not c.is_stair:
			b.tunnel_frames(c, int(c.axis), 28)

	var built_doors: Array = []
	for d: Dictionary in plan.doors:
		_build_doorway(b, k, d)
		built_doors.append(d.duplicate(true))

	# Pass 5: Furnish every room (with soul, lighting, and strict keep-clear circulation!).
	var water_pools: Array = []
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		if rid == &"hero_room":
			_furnish_hero_room(b, k, plan, r, water_pools)
		else:
			_furnish_standard_room(b, k, plan, r)

	# Pass 6: Life pass (hanging moss & roots, strictly above HEADROOM >= 34, never touching dark anchors).
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		b.drape_life(r.lo, r.hi, float(profile.hmoss_chance), &"hmoss", 8, plan.seed + String(rid).hash())
		b.drape_life(r.lo, r.hi, float(profile.root_chance), &"root", 6, plan.seed + 97 + String(rid).hash())

	# Pass 7: Dark / Gore pass (strictly confined to dark_anchors bounding boxes!).
	_apply_dark_anchors(b, k, plan)

	# Compute deterministic voxel hash (FNV-1a 64-bit over raw voxel bytes).
	var vhash := _voxel_hash(b.volume.get_data())

	# Optionally stamp into a VoxelWorld or destination VoxelVolume at `origin`.
	if world != null:
		if world is VoxelWorld:
			var vw := world as VoxelWorld
			var id_map := vw.register_volume_palette(b.volume, true)
			if (origin.x % 64 == 0) and (origin.y % 64 == 0) and (origin.z % 64 == 0):
				vw.import_volume(b.volume, origin, id_map)
			else:
				vw.write_back_volume(b.volume, origin, id_map)
		elif world is VoxelVolume:
			var dst := world as VoxelVolume
			var sz := b.volume.get_size()
			var dsz := dst.get_size()
			for y in mini(sz.y, dsz.y - origin.y):
				for z in mini(sz.z, dsz.z - origin.z):
					for x in mini(sz.x, dsz.x - origin.x):
						dst.set_voxel(origin.x + x, origin.y + y, origin.z + z, b.volume.get_voxel(x, y, z))

	return {
		entrance_pos = plan.entrance_pos + origin,
		hero_room_pos = plan.hero_room_pos + origin,
		rooms = plan.rooms.duplicate(true),
		corridors = plan.corridors.duplicate(true),
		doors = built_doors,
		stair_links = built_stairs,
		loot_anchors = plan.loot_anchors.duplicate(true),
		dark_anchors = plan.dark_anchors.duplicate(true),
		water_pools = water_pools,
		anchors = b.anchors.duplicate(true),
		hash = vhash,
		volume = b.volume,
		pal = b.pal,
		plan = plan,
	}


# ---------- doorway bulkhead + DungeonKit.door ----------

static func _build_doorway(b: DungeonBuilder, k: DungeonKit, d: Dictionary) -> void:
	var base: Vector3i = d.base
	var n: Vector3i = d.n
	var w: int = d.w
	var h: int = d.h
	var depth: int = d.depth
	var side := Vector3i(absi(n.z), 0, absi(n.x))
	# Build masonry bulkhead collar on sides & lintel above doorway (leaving full w x h clear!).
	for s in range(-w / 2 - 4, w - w / 2 + 4):
		for y in range(0, h + 6):
			var inside_open := s >= -w / 2 and s < w - w / 2 and y < h
			if inside_open:
				continue
			for dep in depth:
				var p := base + side * s - n * dep + Vector3i(0, y, 0)
				if b.inside(p.x, p.y, p.z):
					b.put(p.x, p.y, p.z, &"dcobble", 1 + (posmod(s + y, 3)))
	# Carve clean doorway & timber frame via reference DungeonKit.door.
	k.door(base, n, w, h, depth, 0, d.style, bool(d.locked), bool(d.open))
	# Flanking warm torch on the entry side of the doorway.
	var torch_pos := base + n + side * (w / 2 + 2) + Vector3i(0, 30, 0)
	if not b.solid(torch_pos.x, torch_pos.y, torch_pos.z):
		b.torch(torch_pos, n)


# ---------- standard room furnishing (keep-clear circulation cross guaranteed) ----------

static func _furnish_standard_room(b: DungeonBuilder, k: BedroomKit, plan: DungeonPlan, r: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2
	var role: StringName = r.kind

	# Ceiling beams + hung lantern well above headroom (bottom >= fy + 35).
	if hi.y - fy >= 46 and role != &"alcove":
		k.beams(lo, hi, 22, 12)
		k.lantern(Vector3i(cx, hi.y - 1, cz), 3)

	# Wall torches in the 4 corners, high enough (fy + 30) to stay above the capsule.
	if role != &"alcove":
		b.torch(Vector3i(lo.x, fy + 30, lo.z + 8), Vector3i(1, 0, 0))
		b.torch(Vector3i(hi.x - 1, fy + 30, hi.z - 9), Vector3i(-1, 0, 0))

	# Furniture strictly inside the 4 corner quadrants (15x15 corners, leaving 24+ wide center cross clear!).
	match role:
		&"vestibule":
			# Entrance door emblem / heavy crates, barrels, fallen boots ("someone just came through"), warm brazier.
			k.crate(Vector3i(lo.x + 2, fy, lo.z + 2), Vector3i(10, 10, 10))
			k.barrel(Vector3i(lo.x + 7, fy, hi.z - 7), 4, 11)
			k.sack(Vector3i(lo.x + 14, fy, hi.z - 6), 3)
			k.armour(Vector3i(hi.x - 8, fy, lo.z + 8))
			k.boots(Vector3i(hi.x - 14, fy, hi.z - 12), Vector3i(1, 0, 0), Vector3i(0, 0, 1), true)
			k.candle(Vector3i(lo.x + 6, fy + 10, lo.z + 6), 3)
			k.rat(Vector3i(hi.x - 6, fy, hi.z - 6), Vector3i(-1, 0, 0))
		&"guardroom":
			# Warm guardroom with corner trestle table, food, mugs, shields, cat curled up!
			k.wainscot(lo, hi, fy + 18)
			k.table(Vector3i(hi.x - 17, fy, lo.z + 3), 15, 10, 12)
			k.plate(Vector3i(hi.x - 12, fy + 12, lo.z + 7), &"cheese", plan.seed)
			k.mug(Vector3i(hi.x - 6, fy + 12, lo.z + 8), true)
			k.candle(Vector3i(hi.x - 14, fy + 12, lo.z + 5), 3)
			k.stool(Vector3i(hi.x - 10, fy, lo.z + 15))
			k.armour(Vector3i(lo.x + 8, fy, lo.z + 8))
			k.shield(Vector3i(lo.x + 9, fy + 24, lo.z), plan.seed + 3)
			k.cat(Vector3i(hi.x - 10, fy, hi.z - 8), &"ginger")
		&"larder":
			# Barrels, keg on rack, sacks, hanging garlic & herbs from beams.
			k.keg(Vector3i(hi.x - 12, fy + 8, lo.z + 10))
			k.barrel(Vector3i(lo.x + 7, fy, lo.z + 7), 4, 12)
			k.barrel(Vector3i(hi.x - 7, fy, hi.z - 7), 4, 10)
			k.sack(Vector3i(hi.x - 15, fy, hi.z - 6), 3)
			k.crate(Vector3i(lo.x + 2, fy, lo.z + 13), Vector3i(8, 8, 8))
			if hi.y - fy >= 48:
				k.garlic(Vector3i(lo.x + 12, hi.y - 2, lo.z + 12))
				k.herbs(Vector3i(hi.x - 12, hi.y - 2, hi.z - 12), plan.seed + 5)
		&"barracks":
			# Camp bedrolls, backpacks, corner fire brazier, stools, boots.
			k.bedroll(Vector3i(lo.x + 3, fy, lo.z + 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1), plan.seed + 1)
			k.backpack(Vector3i(lo.x + 4, fy, lo.z + 12), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
			b.brazier(hi.x - 9, lo.z + 9, fy)
			k.crate(Vector3i(hi.x - 12, fy, hi.z - 12), Vector3i(10, 9, 10))
			k.stool(Vector3i(hi.x - 15, fy, lo.z + 9))
			k.boots(Vector3i(lo.x + 3, fy, hi.z - 10), Vector3i(1, 0, 0), Vector3i(0, 0, 1), false)
		&"study":
			# Corner desk with books/quill, open chest, candelabra, skull candle, wall map.
			k.wainscot(lo, hi, fy + 16)
			k.chest(Vector3i(hi.x - 16, fy, lo.z + 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1), true)
			k.candelabra(Vector3i(lo.x + 6, fy, lo.z + 6))
			k.item(&"books", Vector3i(hi.x - 14, fy, hi.z - 8), Vector3i(1, 0, 0), Vector3i(0, 0, 1), plan.seed + 7)
			k.item(&"skull_candle", Vector3i(lo.x + 4, fy, lo.z + 13), Vector3i(1, 0, 0), Vector3i(0, 0, 1), plan.seed + 9)
			k.cobweb(Vector3i(lo.x + 1, hi.y - 2, lo.z + 1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 8)
		&"cistern":
			# Damp cellar room with bioluminescent fungus clusters, barrels, and a small shallow catch-pool in one corner.
			b.fungus(lo.x + 9, lo.z + 9, fy, 5)
			b.fungus(hi.x - 9, hi.z - 9, fy, 4)
			k.barrel(Vector3i(hi.x - 7, fy, lo.z + 7), 4, 11)
			k.sack(Vector3i(hi.x - 14, fy, lo.z + 6), 3)
			# Shallow decorative puddle (1 voxel recessed, walkable across).
			for dz in range(lo.z + 4, lo.z + 13):
				for dx in range(hi.x - 14, hi.x - 5):
					if Vector2(dx - (hi.x - 9.5), dz - (lo.z + 8.5)).length() <= 4.0:
						b.liquid(dx, fy - 1, dz)
		&"alcove":
			# Recessed shrine / loot alcove: stone plinth + chest + candles + cold/warm glow.
			var d: Vector2i = r.get("dir", Vector2i(1, 0))
			var back_x := hi.x - 7 if d.x > 0 else (lo.x + 7 if d.x < 0 else cx)
			var back_z := hi.z - 7 if d.y > 0 else (lo.z + 7 if d.y < 0 else cz)
			k.candelabra(Vector3i(back_x, fy, back_z))
			k.crate(Vector3i(mini(back_x + 4, hi.x - 7), fy, mini(back_z + 4, hi.z - 7)), Vector3i(6, 6, 6))
			b.fungus(lo.x + 5, lo.z + 5, fy, 3)


# ---------- Hero Room furnishing (3 distinct dark-fantasy showpieces) ----------

static func _furnish_hero_room(b: DungeonBuilder, k: BedroomKit, plan: DungeonPlan, r: Dictionary, water_pools: Array) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2
	var along_x: bool = int(r.hero_axis) == 0

	# Vaulted ashlar ribs or heavy ceiling beams spanning the long axis.
	if plan.theme_kind != &"strongroom":
		if along_x:
			for rx in range(lo.x + 24, hi.x - 16, 28):
				for z in range(lo.z, hi.z):
					var dz := absf(z + 0.5 - cz)
					var half_span := float(hi.z - lo.z) * 0.5
					var rib_y := hi.y - 2 - int((dz / maxf(half_span, 1.0)) * (dz / maxf(half_span, 1.0)) * 12.0)
					for y in range(maxi(rib_y, fy + 44), hi.y):
						b.put(rx, y, z, &"cstone", 3)
						b.put(rx + 1, y, z, &"cstone", 2)
		else:
			for rz in range(lo.z + 24, hi.z - 16, 28):
				for x in range(lo.x, hi.x):
					var dx := absf(x + 0.5 - cx)
					var half_span := float(hi.x - lo.x) * 0.5
					var rib_y := hi.y - 2 - int((dx / maxf(half_span, 1.0)) * (dx / maxf(half_span, 1.0)) * 12.0)
					for y in range(maxi(rib_y, fy + 44), hi.y):
						b.put(x, y, rz, &"cstone", 3)
						b.put(x, y, rz + 1, &"cstone", 2)

	match plan.theme_kind:
		&"reliquary":
			_furnish_flooded_reliquary(b, k, plan, r, water_pools, along_x)
		&"crypt":
			_furnish_vaulted_crypt(b, k, plan, r, along_x)
		&"strongroom":
			_furnish_bandit_strongroom(b, k, plan, r, along_x)


static func _furnish_flooded_reliquary(b: DungeonBuilder, k: BedroomKit, plan: DungeonPlan, r: Dictionary, water_pools: Array, along_x: bool) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2

	# Sunken flooded basin flanking a wide central dry stone dais + cross-causeways (16+ vox wide walkways everywhere!).
	var pool_lo := Vector3i(lo.x + 22, fy - 12, lo.z + 18) if along_x else Vector3i(lo.x + 18, fy - 12, lo.z + 22)
	var pool_hi := Vector3i(hi.x - 22, fy, hi.z - 18) if along_x else Vector3i(hi.x - 18, fy, hi.z - 22)
	var water_surface_y := fy - 2
	for z in range(pool_lo.z, pool_hi.z):
		for x in range(pool_lo.x, pool_hi.x):
			# Keep central dry dais (28x28) AND 16-vox wide cross causeways dry & flush at fy!
			var on_dais := absi(x - cx) <= 14 and absi(z - cz) <= 14
			var on_bridge_x := absi(z - cz) <= 9
			var on_bridge_z := absi(x - cx) <= 9
			if on_dais or on_bridge_x or on_bridge_z:
				continue
			for y in range(pool_lo.y, fy):
				b.volume.set_voxel(x, y, z, 0)
			b.put(x, pool_lo.y - 1, z, &"silt")
			b.liquid(x, water_surface_y, z)
	water_pools.append({room = &"hero_room", lo = pool_lo, hi = pool_hi, surface_y = water_surface_y})

	# Four chamfered corner pillars framing the reliquary dais.
	var px_off := 28 if along_x else 18
	var pz_off := 18 if along_x else 28
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var pc := Vector2i(cx + sx * px_off, cz + sz * pz_off)
			if pc.x > lo.x + 8 and pc.x < hi.x - 8 and pc.y > lo.z + 8 and pc.y < hi.z - 8:
				b.pillar(pc, fy, hi.y, 4, &"cstone", true)

	# Central reliquary dais: gold-trimmed stone altar plinth + open loot chest + flanking candelabras.
	b.box(Vector3i(cx - 8, fy, cz - 6), Vector3i(cx + 8, fy + 4, cz + 6), &"cstone")
	k.chest(Vector3i(cx - 7, fy + 4, cz - 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1), true)
	k.candelabra(Vector3i(cx - 11, fy, cz - 10))
	k.candelabra(Vector3i(cx + 11, fy, cz + 10))
	k.cold_lantern(Vector3i(cx - (36 if along_x else 0), hi.y - 1, cz - (0 if along_x else 36)), 10)
	k.lantern(Vector3i(cx + (36 if along_x else 0), hi.y - 1, cz + (0 if along_x else 36)), 8)

	# Leaning daylight shaft straight onto the central reliquary + glowing cave fungus on damp banks!
	b.daylight_shaft(Vector2i(cx, cz), fy, hi.y, Vector3(11.0, 5.0, 11.0))
	b.fungus(lo.x + 12, hi.z - 12, fy, 7)
	b.fungus(hi.x - 12, lo.z + 12, fy, 6)
	# Keep hero_room_pos strictly on clear floor beside the dais so a capsule stands cleanly there.
	plan.hero_room_pos = Vector3i(cx - 14, fy, cz)


static func _clear_of_exits(r: Dictionary, box_lo: Vector3i, box_hi: Vector3i, margin := 16) -> bool:
	for ex: Vector3i in r.get("exits", []):
		if ex.x >= box_lo.x - margin and ex.x <= box_hi.x + margin and ex.z >= box_lo.z - margin and ex.z <= box_hi.z + margin:
			return false
	return true


static func _furnish_vaulted_crypt(b: DungeonBuilder, k: BedroomKit, plan: DungeonPlan, r: Dictionary, along_x: bool) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2

	# Iconic 6x6 ossuary skull-and-bone wall on the far end away from exits (STYLE_RULES C6).
	if along_x:
		var ox := hi.x - 1
		for z in range(lo.z + 8, hi.z - 8):
			for y in range(fy + 4, hi.y - 8):
				if not b.solid(ox + 1, y, z):
					continue  # never cover a corridor/exit opening!
				_ossuary_voxel(b, ox, y, z, z, y - fy)
	else:
		var oz := hi.z - 1
		for x in range(lo.x + 8, hi.x - 8):
			for y in range(fy + 4, hi.y - 8):
				if not b.solid(x, y, oz + 1):
					continue
				_ossuary_voxel(b, x, y, oz, x, y - fy)

	# Stone sarcophagi along side bays (exit-aware, leaving wide walkable nave & exit clearances).
	var sarcs: Array = []
	if along_x:
		sarcs = [[Vector3i(cx - 34, fy, lo.z + 4), true], [Vector3i(cx + 14, fy, lo.z + 4), false], [Vector3i(cx + 14, fy, hi.z - 14), true]]
	else:
		sarcs = [[Vector3i(lo.x + 4, fy, cz - 34), true], [Vector3i(lo.x + 4, fy, cz + 14), false], [Vector3i(hi.x - 24, fy, cz + 14), true]]
	for sc: Array in sarcs:
		var so: Vector3i = sc[0]
		if _clear_of_exits(r, so, so + Vector3i(20, 9, 10), 14):
			_sarcophagus(b, so, bool(sc[1]))

	# Warm human contrast in a dark place (STYLE_RULES C2): squatter's campfire, bedroll, sacks, pot!
	var camp_x := hi.x - 24 if along_x else lo.x + 12
	var camp_z := hi.z - 14 if along_x else hi.z - 22
	if _clear_of_exits(r, Vector3i(camp_x - 12, fy, camp_z - 6), Vector3i(camp_x + 12, fy + 16, camp_z + 10), 12):
		b.brazier(camp_x, camp_z, fy)
		k.bedroll(Vector3i(camp_x - 12, fy, camp_z - 5), Vector3i(1, 0, 0), Vector3i(0, 0, 1), plan.seed + 2)
		k.sack(Vector3i(camp_x + 9, fy, camp_z - 4), 3)
		k.backpack(Vector3i(camp_x - 8, fy, camp_z + 5), Vector3i(1, 0, 0), Vector3i(0, 0, 1))

	# Cold alchemical lanterns + collapsed rubble mound under daylight crack.
	k.cold_lantern(Vector3i(cx, hi.y - 1, cz), 12)
	k.cold_lantern(Vector3i(cx - (32 if along_x else 0), hi.y - 1, cz - (0 if along_x else 32)), 10)
	b.daylight_shaft(Vector2i(cx, cz), fy, hi.y, Vector3(10.0, 5.0, 10.0))
	var rub_c := Vector3i(hi.x - 10, fy + 2, lo.z + 10)
	if _clear_of_exits(r, rub_c - Vector3i(8, 2, 8), rub_c + Vector3i(8, 8, 8), 12):
		var ids := PackedInt32Array(b.pal.groups[&"cstone"])
		b.volume.fill_blob(Vector3(rub_c), Vector3(8.0, 6.0, 7.0), ids, 0.55, plan.seed + 71, true)
	b.fungus(lo.x + 14, hi.z - 10, fy, 5)
	k.rat(Vector3i(cx + 8, fy, cz), Vector3i(-1, 0, 0))
	plan.hero_room_pos = Vector3i(cx, fy, cz)


static func _ossuary_voxel(b: DungeonBuilder, x: int, y: int, z: int, u_raw: int, v_raw: int) -> void:
	var u := posmod(u_raw, 6)
	var v := posmod(v_raw, 6)
	var bone_course := posmod(v_raw / 6, 3) == 2
	var g := &"bone"
	var s := 1 + int(VoxelVolume.hash3(u_raw / 6, v_raw / 6, 8) * 1.99)
	if bone_course:
		if v == 0 or v == 5:
			g = &"dark"
		elif u == 0:
			s = 0
	else:
		if (v == 2 or v == 3) and (u == 1 or u == 4):
			g = &"dark"
		elif v == 0 or u == 0 or (v == 5 and u != 2 and u != 3):
			g = &"dark"
	b.put(x, y, z, g, s)


static func _sarcophagus(b: DungeonBuilder, o: Vector3i, lid_off: bool) -> void:
	for x in range(o.x, o.x + 20):
		for z in range(o.z, o.z + 10):
			for y in range(o.y, o.y + 8):
				var shell := x == o.x or x == o.x + 19 or z == o.z or z == o.z + 9 or y == o.y
				var band := y == o.y + 1 or y == o.y + 6
				if shell:
					b.put(x, y, z, &"cstone", 4 if band else 2)
	if lid_off:
		for x in range(o.x + 3, o.x + 16):
			b.put(x, o.y + 1, o.z + 4, &"bone", 1)
		for dx in 3:
			for dz in 3:
				b.put(o.x + 2 + dx, o.y + 1, o.z + 3 + dz, &"bone", 2)
		b.put(o.x + 12, o.y + 1, o.z + 6, &"gold", 3)
	else:
		for x in range(o.x - 1, o.x + 21):
			for z in range(o.z - 1, o.z + 11):
				b.put(x, o.y + 8, z, &"cstone", 3)


static func _furnish_bandit_strongroom(b: DungeonBuilder, k: BedroomKit, plan: DungeonPlan, r: Dictionary, along_x: bool) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2

	# Half-timbered & wainscoted strongroom walls + ceiling beams (warm timber vs iron vault contrast!).
	k.wainscot(lo, hi, fy + 18)
	k.half_timber(lo, hi, fy + 20, hi.y - 4, fy + 40, 32)
	k.beams(lo, hi, 26, 14)

	# Central raised 1-step treasury dais (rise = 4 <= MAX_STEP, wide 20+ vox perimeter walkway around all sides!).
	var dais_lo := Vector3i(cx - 12, fy, cz - 10)
	var dais_hi := Vector3i(cx + 12, fy + 4, cz + 10)
	b.box(dais_lo, dais_hi, &"dflag")
	k.chest(Vector3i(cx - 7, fy + 4, cz - 5), Vector3i(1, 0, 0), Vector3i(0, 0, 1), true)

	# Captain's war table in a clear bay away from every doorway/stair exit.
	var tbl_candidates: Array = [
		Vector3i(lo.x + 10, fy, hi.z - 16),
		Vector3i(hi.x - 32, fy, lo.z + 5),
		Vector3i(lo.x + 10, fy, lo.z + 5),
		Vector3i(hi.x - 32, fy, hi.z - 16),
	]
	for tpos: Vector3i in tbl_candidates:
		if _clear_of_exits(r, tpos - Vector3i(0, 0, 5), tpos + Vector3i(22, 16, 11), 12):
			k.table(tpos, 22, 11, 12)
			k.plate(tpos + Vector3i(5, 12, 5), &"meat", plan.seed)
			k.plate(tpos + Vector3i(14, 12, 5), &"bread", plan.seed + 1)
			k.mug(tpos + Vector3i(18, 12, 7), true)
			k.candle(tpos + Vector3i(10, 12, 3), 3)
			k.bench(tpos + Vector3i(2, 0, -5 if tpos.z > cz else 12), 18)
			break

	# Exit-aware corner props: armour stand, keg, barrels, crates, warm brazier, sleeping ginger cat!
	if _clear_of_exits(r, Vector3i(lo.x + 4, fy, lo.z + 4), Vector3i(lo.x + 16, fy + 34, lo.z + 16), 12):
		k.armour(Vector3i(lo.x + 9, fy, lo.z + 9))
	if _clear_of_exits(r, Vector3i(hi.x - 24, fy, lo.z + 4), Vector3i(hi.x - 4, fy + 16, lo.z + 18), 12):
		k.keg(Vector3i(hi.x - 14, fy + 8, lo.z + 10))
	if _clear_of_exits(r, Vector3i(hi.x - 26, fy, hi.z - 16), Vector3i(hi.x - 4, fy + 14, hi.z - 4), 12):
		k.barrel(Vector3i(hi.x - 9, fy, hi.z - 9), 4, 12)
		k.crate(Vector3i(hi.x - 23, fy, hi.z - 12), Vector3i(10, 10, 10))
	if _clear_of_exits(r, Vector3i(lo.x + 18, fy, lo.z + 4), Vector3i(lo.x + 32, fy + 8, lo.z + 16), 12):
		k.cat(Vector3i(lo.x + 24, fy, lo.z + 10), &"ginger")
	var brz := Vector3i(cx - 24 if along_x else cx, fy, cz if along_x else cz - 24)
	if _clear_of_exits(r, brz - Vector3i(7, 0, 7), brz + Vector3i(7, 16, 7), 12):
		b.brazier(brz.x, brz.z, fy)
	k.lantern(Vector3i(cx, hi.y - 1, cz), 8)
	k.cold_lantern(Vector3i(cx + (28 if along_x else 0), hi.y - 1, cz + (0 if along_x else 28)), 10)
	if along_x:
		k.wall_map(Vector3i(cx - 10, fy + 20, hi.z - 1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 20, 14, plan.seed + 13)
	else:
		k.wall_map(Vector3i(hi.x - 1, fy + 20, cz - 10), Vector3i(0, 0, 1), Vector3i(1, 0, 0), 20, 14, plan.seed + 13)
	# Keep hero_room_pos strictly on flat open floor beside the central dais.
	plan.hero_room_pos = Vector3i(cx - 18 if along_x else cx, fy, cz if along_x else cz - 18)


# ---------- Pass 7: Strict content.gore (off / low / full) dark anchors ----------

static func _apply_dark_anchors(b: DungeonBuilder, k: DungeonKit, plan: DungeonPlan) -> void:
	var gore := plan.gore_level
	for da: Dictionary in plan.dark_anchors:
		var blo: Vector3i = da.bounds_lo
		var bhi: Vector3i = da.bounds_hi
		var fy: int = blo.y + 1  # blo.y is the floor top voxel (fy - 1)
		var cx: int = (blo.x + bhi.x) / 2
		var cz: int = (blo.z + bhi.z) / 2
		var seed_a: int = plan.seed + String(da.id).hash()

		# Floor stain / seep / crimson pool strictly within [blo.x..bhi.x-1, blo.y, blo.z..bhi.z-1].
		for z in range(blo.z + 1, bhi.z - 1):
			for x in range(blo.x + 1, bhi.x - 1):
				if not b.solid(x, blo.y, z) or b.solid(x, fy, z):
					continue
				var n := VoxelVolume.value_noise(x / 2.8, z / 2.8, seed_a & 0xFFFF)
				var rad := Vector2(x - cx, z - cz).length()
				if rad > 5.2:
					continue
				if gore == &"off":
					# Damp seep/dirt darkening only — zero blood/stain voxels (STYLE_RULES §7.2).
					if n > 0.56:
						b.put(x, blo.y, z, &"seep", 0)
				elif gore == &"low":
					# Reference dried floor staining (`stain` group, floors only).
					if n > 0.52:
						b.put(x, blo.y, z, &"stain", 0 if n < 0.72 else 1)
				else:  # &"full"
					# Dried stains + fresh deep desaturated crimson pool (never saturated red).
					if n > 0.42:
						if rad < 2.6 and n > 0.62:
							b.put(x, blo.y, z, &"meat", 0)    # deepest crimson-brown pool
						else:
							b.put(x, blo.y, z, &"stain", 1 if n > 0.58 else 0)

		# Corner prop / remains strictly inside [blo, bhi) (never obstructing walkable floor!).
		var px := blo.x + 2
		var pz := blo.z + 2
		if gore == &"off":
			# Shrouded clean linen/canvas mound (or empty chain on wall), zero gore.
			for dx in 3:
				for dz in 3:
					if b.inside(px + dx, fy, pz + dz) and (px + dx) < bhi.x and (pz + dz) < bhi.z:
						b.put(px + dx, fy, pz + dz, &"canvas", 1 if (dx + dz) % 2 == 0 else 2)
		elif gore == &"low":
			# Dry bones & rag shroud + hanging iron shackle chain + flies anchor.
			for dx in 4:
				for dz in 3:
					if (px + dx) < bhi.x and (pz + dz) < bhi.z:
						b.put(px + dx, fy, pz + dz, &"rag" if dz != 1 else &"bone", 1)
			if px + 1 < bhi.x and fy + 10 < bhi.y and pz + 1 < bhi.z:
				for dy in range(4, 10):
					b.put(px + 1, fy + dy, pz + 1, &"iron", dy % 2)
			b.anchors.flies.append(Vector3(px + 2.0, fy + 6.0, pz + 1.5))
		else:  # &"full"
			# Open remains with tattered clothing, skull, wall stain spatter, and extra flies.
			for dx in 5:
				for dz in 4:
					if (px + dx) < bhi.x and (pz + dz) < bhi.z:
						var g := &"bone" if (dx == 1 and dz == 1) else (&"coat" if dx > 2 else &"rag")
						b.put(px + dx, fy, pz + dz, g, 1)
						if dx == 1 and dz == 1 and fy + 1 < bhi.y:
							b.put(px + dx, fy + 1, pz + dz, &"bone", 2)
			# Wall spatter strictly inside [blo, bhi) on adjacent wall face if solid.
			for dy in range(2, mini(12, bhi.y - fy)):
				for dx in range(1, mini(7, bhi.x - blo.x - 1)):
					if VoxelVolume.hash3(blo.x + dx, fy + dy, blo.z) > 0.62:
						if b.solid(blo.x + dx, fy + dy, blo.z):
							b.put(blo.x + dx, fy + dy, blo.z, &"stain", 1)
			b.anchors.flies.append(Vector3(px + 2.0, fy + 6.0, pz + 1.5))
			b.anchors.flies.append(Vector3(cx + 0.5, fy + 4.0, cz + 0.5))


# ---------- deterministic 64-bit FNV-1a voxel hash ----------

static func _voxel_hash(bytes: PackedByteArray) -> int:
	# Sample-complete fast deterministic hash in GDScript using chunks of 8 bytes via Godot's built-in SHA-256 -> first 8 bytes!
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var digest := ctx.finish()
	var h: int = 0
	for i in 8:
		h = (h << 8) | int(digest[i])
	return h
