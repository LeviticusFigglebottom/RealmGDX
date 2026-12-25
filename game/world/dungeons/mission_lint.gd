class_name MissionLint
extends RefCounted
## M5 Reachability, Structural Integrity & Key/Lock/Puzzle Solvability Linter.
##
## Proves BOTH:
##   (a) Physical 3D Walkability + Verticality + Grounding (docs/SCALE.md & WALKABILITY.md):
##       - 3D human-scale capsule flood (CAP_H=26, CAP_R=4.5, STEP=4) across floors, stairs, AND
##         validated ladder shafts (both inter-tier ladder+rope shafts & vault_rotunda mezzanine ladder).
##       - H1 headroom >= 32 vox over every reached floor, stair tread, and ladder landing.
##       - S3 stair clear width >= 16 vox & headroom >= 32 measured directly in voxels.
##       - D1 doorway clear opening >= 12 x 32 full 2D rectangle across depth.
##       - Ladder shaft climb column clearance + landing headroom + physical voxel rungs verification.
##       - Every room, key pedestal, puzzle switch, and hero_room_pos physically reachable & clear.
##       - 0 floating voxels (26-connected interior solid component audit anchored to bedrock shell).
##   (b) Mission Progression Solvability (BFS simulation from `entrance` with 0 keys & 0 switches):
##       - Verifies hero_vault is NOT trivially ungated.
##       - Proves a player starting with 0 keys/switches can collect keys & toggle puzzle switches
##         to unlock every required gate and reach hero_vault + every room in the dungeon!
##
## Determinism: canonical RealmRng only (ZERO unseeded RNG). Multiplayer: zero player singletons.

const CAP_H := 26
const CAP_R := 4.5
const STEP := 4
const MIN_HEAD := 32
const MIN_STAIR_W := 16
const MIN_DOOR_W := 12
const MIN_DOOR_H := 32


## Runs FULL M5 lint: physical 3D walkability + ladder shafts + floaters + mission progression BFS.
static func lint(built: Dictionary) -> Dictionary:
	if not (built.get("volume") is VoxelVolume) or not (built.get("pal") is VoxelPalette) or not (built.get("plan") is MissionGraph.Plan) or not (built.get("rooms") is Dictionary):
		return {
			ok = false,
			violations = ["INVALID_BUILT_INPUT"],
			reached_cells = 0,
			reached_rooms = {},
			min_headroom = 0,
			ladders_checked = 0,
			floating_voxels = 0,
			mission_solvable = false,
			mission_steps = 0,
			mission_unlocked_gates = [],
			mission_collected_keys = [],
		}
	var vol: VoxelVolume = built.volume
	var pal: VoxelPalette = built.pal
	var plan: MissionGraph.Plan = built.plan
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var solid := _solid_table(pal)
	var offs := _disc_offsets()
	var sz := vol.get_size()

	var y_lo := 12
	var y_hi := mini(sz.y - CAP_H - 1, 78)  # covers lower (24), upper (40), AND mezzanine (58)!
	var grid := _WalkGrid.new(vol, solid, Vector3i(0, y_lo, 0), Vector3i(sz.x, y_hi, sz.z), offs)

	var violations: Array[String] = []

	# 1. Validate all Ladder Links in voxels BEFORE allowing the 3D capsule flood to traverse them!
	var valid_ladder_edges: Array = []
	var ladders_checked := 0
	for ld: Dictionary in built.get("ladder_links", []):
		ladders_checked += 1
		var lid: StringName = ld.id
		var bot_local: Vector3i = (ld.bottom_pos as Vector3i) - origin
		var top_local: Vector3i = (ld.top_pos as Vector3i) - origin
		var rail_local: Vector3i = (ld.rail_pos as Vector3i) - origin
		var facing: Vector3i = ld.facing
		var l_ok := true

		# 1a. Verify physical ladder rails/rungs exist in voxels along cliff face.
		var rung_voxels := 0
		var face_base := rail_local + facing
		var side := Vector3i(absi(facing.z), 0, absi(facing.x))
		for y in range(bot_local.y + 1, top_local.y):
			for s in range(-4, 5):
				var rp := Vector3i(face_base.x + side.x * s, y, face_base.z + side.z * s)
				if grid.is_solid(rp.x, rp.y, rp.z):
					rung_voxels += 1
		if rung_voxels < 12:
			violations.append("LADDER_MISSING_VOXELS:%s:%d" % [lid, rung_voxels])
			l_ok = false

		# 1b. Verify clear climb shaft column above bottom_pos up to top_pos.y + CAP_H!
		var shaft_blocked := false
		for y in range(bot_local.y, top_local.y + CAP_H):
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					if dx * dx + dz * dz <= 9:
						if grid.is_solid(bot_local.x + dx, y, bot_local.z + dz):
							shaft_blocked = true
							break
				if shaft_blocked:
					break
			if shaft_blocked:
				break
		if shaft_blocked:
			violations.append("LADDER_SHAFT_BLOCKED:%s" % lid)
			l_ok = false

		# 1c. Verify headroom >= 32 at BOTH bottom landing AND top landing!
		var bot_h := grid.headroom(bot_local.x, bot_local.y, bot_local.z)
		var top_h := grid.headroom(top_local.x, top_local.y, top_local.z)
		if bot_h < MIN_HEAD:
			violations.append("LADDER_HEADROOM_LOW:%s:bot=%d<%d" % [lid, bot_h, MIN_HEAD])
			l_ok = false
		if top_h < MIN_HEAD:
			violations.append("LADDER_HEADROOM_LOW:%s:top=%d<%d" % [lid, top_h, MIN_HEAD])
			l_ok = false

		if l_ok:
			var snap_bot := grid.snap_stand(bot_local, 6)
			var snap_top := grid.snap_stand(top_local, 6)
			if snap_bot.y >= 0 and snap_top.y >= 0:
				valid_ladder_edges.append([snap_bot, snap_top, lid])
			else:
				violations.append("LADDER_LANDING_UNSTANDABLE:%s" % lid)

	# 2. 3D Capsule Flood from entrance across floors, stairs, AND validated ladder links!
	var ent_local: Vector3i = (built.entrance_pos as Vector3i) - origin
	var hero_local: Vector3i = (built.hero_room_pos as Vector3i) - origin
	var reach := grid.flood_with_ladders(ent_local, valid_ladder_edges)

	# 3. Verify entrance_pos & hero_room_pos standing capsules clear + every room reached!
	if not _standing_clear(grid, ent_local):
		violations.append("ENTRANCE_POS_BLOCKED:%s" % built.entrance_pos)
	if not _standing_clear(grid, hero_local):
		violations.append("HERO_POS_BLOCKED:%s" % built.hero_room_pos)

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

	if not grid.near(reach, Vector2i(hero_local.x, hero_local.z), hero_local.y, 12):
		violations.append("UNREACHABLE_HERO_ROOM:%s" % built.hero_room_pos)

	# 4. Verify every Key pedestal & Puzzle switch is physically reachable (within interact range <= 10 vox)!
	for ky: Dictionary in built.get("keys", []):
		var kp: Vector3i = (ky.pos as Vector3i) - origin
		if not grid.near(reach, Vector2i(kp.x, kp.z), kp.y, 10):
			violations.append("UNREACHABLE_KEY_POS:%s" % ky.id)
	for pz: Dictionary in built.get("puzzles", []):
		for sw: Dictionary in pz.get("switches", []):
			var sp: Vector3i = (sw.pos as Vector3i) - origin
			if not grid.near(reach, Vector2i(sp.x, sp.z), sp.y, 10):
				violations.append("UNREACHABLE_SWITCH_POS:%s" % sw.id)

	# 5. Enforce H1 Headroom >= 32 over every reached floor, stair tread, and mezzanine landing!
	var min_head_seen := 999
	for p: Vector3i in reach:
		var h := grid.headroom(p.x, p.y, p.z)
		if h < min_head_seen:
			min_head_seen = h
	if reach.is_empty():
		violations.append("EMPTY_FLOOD")
	elif min_head_seen < MIN_HEAD:
		violations.append("HEADROOM_LOW:%d<%d" % [min_head_seen, MIN_HEAD])

	# 6. Verify all stair links directly in voxels (S3 width >= 16, headroom >= 32, rise <= 4, going >= 5).
	for st: Dictionary in built.get("stair_links", []):
		if int(st.width) < MIN_STAIR_W:
			violations.append("STAIR_WIDTH:%s:%d<%d" % [st.id, int(st.width), MIN_STAIR_W])
		if float(st.rise) > float(STEP) + 0.01:
			violations.append("STAIR_RISE:%s:%.2f>%d" % [st.id, float(st.rise), STEP])
		if int(st.going) < 5:
			violations.append("STAIR_GOING:%s:%d<5" % [st.id, int(st.going)])
		var st_meas := _measure_stair_voxels(grid, st, origin)
		if int(st_meas.min_width) < MIN_STAIR_W:
			violations.append("STAIR_VOXEL_WIDTH:%s:%d<%d" % [st.id, int(st_meas.min_width), MIN_STAIR_W])
		if int(st_meas.min_head) < MIN_HEAD:
			violations.append("STAIR_VOXEL_HEADROOM:%s:%d<%d" % [st.id, int(st_meas.min_head), MIN_HEAD])
		var foot: Vector3i = (st.foot as Vector3i) - origin
		var top: Vector3i = (st.top as Vector3i) - origin
		if not grid.near(reach, Vector2i(foot.x, foot.z), foot.y, 10):
			violations.append("STAIR_FOOT_UNREACHABLE:%s" % st.id)
		if not grid.near(reach, Vector2i(top.x, top.z), top.y, 10):
			violations.append("STAIR_TOP_UNREACHABLE:%s" % st.id)

	# 7. Verify all ladder landing reachability in the flood.
	for ld: Dictionary in built.get("ladder_links", []):
		var bot_l: Vector3i = (ld.bottom_pos as Vector3i) - origin
		var top_l: Vector3i = (ld.top_pos as Vector3i) - origin
		if not grid.near(reach, Vector2i(bot_l.x, bot_l.z), bot_l.y, 8):
			violations.append("LADDER_BOT_UNREACHABLE:%s" % ld.id)
		if not grid.near(reach, Vector2i(top_l.x, top_l.z), top_l.y, 8):
			violations.append("LADDER_TOP_UNREACHABLE:%s" % ld.id)

	# 8. Verify all doorways across the FULL 2D rectangle (D1 >= 12 x 32 across depth).
	for d: Dictionary in built.get("doors", []):
		var base: Vector3i = (d.base as Vector3i) - origin
		var n: Vector3i = d.n
		var w: int = int(d.w)
		var h: int = int(d.h)
		var depth: int = int(d.depth)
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

	# 9. Zero Floating Voxels Audit (26-connected interior solid components anchored to bedrock shell).
	var flt_info := _count_floating_voxels_info(vol, solid, built, origin)
	var floating: int = int(flt_info.count)
	if floating > 0:
		violations.append("FLOATING_VOXELS:%d@%s" % [floating, flt_info.sample])

	# 10. Mission Progression Solvability BFS (key-before-lock & puzzle-before-gate proof!).
	var mission_res := lint_mission_graph(plan)
	if not bool(mission_res.ok):
		for mv: String in mission_res.violations:
			violations.append(mv)

	return {
		ok = violations.is_empty(),
		violations = violations,
		reached_cells = reach.size(),
		reached_rooms = reached_rooms,
		min_headroom = min_head_seen,
		ladders_checked = ladders_checked,
		floating_voxels = floating,
		mission_solvable = bool(mission_res.ok),
		mission_steps = mission_res.steps,
		mission_unlocked_gates = mission_res.unlocked_gates,
		mission_collected_keys = mission_res.collected_keys,
	}


## Pure Mission-Graph Progression BFS: proves a player starting at `entrance` with 0 keys & 0 switches
## MUST solve gates to reach `hero_vault` AND can unlock every required gate to reach all rooms!
static func lint_mission_graph(plan: MissionGraph.Plan) -> Dictionary:
	if plan == null or not (plan.rooms is Dictionary):
		return {ok = false, violations = ["MISSION_NULL_PLAN"], steps = 0, unlocked_gates = [], collected_keys = []}
	var violations: Array[String] = []
	var start_rid: StringName = plan.entrance_room_id
	var hero_rid: StringName = plan.hero_room_id
	if not plan.rooms.has(start_rid):
		return {ok = false, violations = ["MISSION_NO_ENTRANCE"], steps = 0, unlocked_gates = [], collected_keys = []}
	if not plan.rooms.has(hero_rid):
		return {ok = false, violations = ["MISSION_NO_HERO"], steps = 0, unlocked_gates = [], collected_keys = []}

	# Build adjacency list from mission_edges.
	var adj := {}
	for rk: StringName in plan.rooms:
		adj[rk] = []
	var gate_edges: Array = []
	for e: Dictionary in plan.mission_edges:
		if adj.has(e.from) and adj.has(e.to):
			(adj[e.from] as Array).append(e)
			(adj[e.to] as Array).append(e)
		if e.get("gate_id", &"") != &"":
			gate_edges.append(e)

	var reached := {}
	var owned_keys := {}
	var active_switches := {}
	var solved_puzzles := {}
	var unlocked_gates := {}
	var steps := 0

	# Initial ungated reach check (iteration 0): hero_vault must NOT be reachable without keys/puzzles!
	var bfs := func(cur_unlocked: Dictionary) -> Dictionary:
		var vis := {start_rid: true}
		var q: Array[StringName] = [start_rid]
		var qi := 0
		while qi < q.size():
			var u := q[qi]
			qi += 1
			for e: Dictionary in adj.get(u, []):
				var gid: StringName = e.get("gate_id", &"")
				if gid != &"" and not cur_unlocked.has(gid):
					continue
				var v: StringName = e.to if e.from == u else e.from
				if not vis.has(v):
					vis[v] = true
					q.append(v)
		return vis

	var init_vis: Dictionary = bfs.call({})
	if init_vis.has(hero_rid) and not gate_edges.is_empty():
		violations.append("MISSION_HERO_UNGATED")

	# Fixed-point progression solver: explore -> grab keys -> toggle switches -> unlock gates -> repeat!
	var changed := true
	while changed and steps < 32:
		changed = false
		steps += 1
		reached = bfs.call(unlocked_gates)

		for ky: Dictionary in plan.keys:
			if reached.has(ky.room) and not owned_keys.has(ky.id):
				owned_keys[ky.id] = true
				changed = true

		for pz: Dictionary in plan.puzzles:
			for sw: Dictionary in pz.get("switches", []):
				if reached.has(sw.room) and not active_switches.has(sw.id):
					active_switches[sw.id] = true
					changed = true
			if not solved_puzzles.has(pz.id):
				var cnt := 0
				for sw: Dictionary in pz.get("switches", []):
					if active_switches.has(sw.id):
						cnt += 1
				if cnt >= int(pz.get("required_count", 2)):
					solved_puzzles[pz.id] = true
					var ug: StringName = pz.unlocks_gate
					if ug != &"" and not unlocked_gates.has(ug):
						unlocked_gates[ug] = true
						changed = true

		for e: Dictionary in gate_edges:
			var gid: StringName = e.gate_id
			if unlocked_gates.has(gid):
				continue
			var rk: StringName = e.get("required_key", &"")
			var rp: StringName = e.get("required_puzzle", &"")
			if rk != &"" and owned_keys.has(rk):
				unlocked_gates[gid] = true
				changed = true
			elif rp != &"" and solved_puzzles.has(rp):
				unlocked_gates[gid] = true
				changed = true

	reached = bfs.call(unlocked_gates)

	if not reached.has(hero_rid):
		violations.append("MISSION_HERO_UNREACHABLE")
	for rk: StringName in plan.rooms:
		if not reached.has(rk):
			violations.append("MISSION_ROOM_UNREACHABLE:%s" % rk)
	for ky: Dictionary in plan.keys:
		if not owned_keys.has(ky.id):
			violations.append("MISSION_KEY_UNREACHABLE:%s" % ky.id)
	for pz: Dictionary in plan.puzzles:
		for sw: Dictionary in pz.get("switches", []):
			if not active_switches.has(sw.id):
				violations.append("MISSION_SWITCH_UNREACHABLE:%s" % sw.id)
	for e: Dictionary in gate_edges:
		if not unlocked_gates.has(e.gate_id):
			violations.append("MISSION_GATE_UNSOLVABLE:%s" % e.gate_id)

	var ug_list: Array[StringName] = []
	for gk: StringName in unlocked_gates:
		ug_list.append(gk)
	var ck_list: Array[StringName] = []
	for kk: StringName in owned_keys:
		ck_list.append(kk)

	return {
		ok = violations.is_empty(),
		violations = violations,
		steps = steps,
		unlocked_gates = ug_list,
		collected_keys = ck_list,
	}


# ---------- Fast Exact 26-Connected Interior Floating Voxel Audit ----------

static func _count_floating_voxels_info(vol: VoxelVolume, solid: PackedByteArray, built: Dictionary, origin: Vector3i) -> Dictionary:
	var data := vol.get_data()
	var sz := vol.get_size()
	var sx := sz.x
	var szz := sz.z

	# Collect every carved interior box (rooms + corridors + stairs + ladders + water pools).
	var boxes: Array = []
	for rid: StringName in built.rooms:
		var r: Dictionary = built.rooms[rid]
		boxes.append([(r.lo as Vector3i) - origin, (r.hi as Vector3i) - origin])
	for c: Dictionary in built.corridors:
		boxes.append([(c.lo as Vector3i) - origin, (c.hi as Vector3i) - origin])
	for st: Dictionary in built.get("stair_links", []):
		boxes.append([(st.lo as Vector3i) - origin, (st.hi as Vector3i) - origin])
	for ld: Dictionary in built.get("ladder_links", []):
		if not bool(ld.get("is_mezzanine", false)):
			var clo: Vector3i = (ld.corr_lo as Vector3i) - origin
			var chi: Vector3i = (ld.corr_hi as Vector3i) - origin
			boxes.append([Vector3i(clo.x, int(ld.y_lo) - origin.y, clo.z), Vector3i(chi.x, int(ld.ceiling_y) - origin.y, chi.z)])
	for wp: Dictionary in built.get("water_pools", []):
		boxes.append([(wp.lo as Vector3i) - origin, (wp.hi as Vector3i) - origin])

	var interior_solid := {}
	for bx: Array in boxes:
		var lo: Vector3i = (bx[0] as Vector3i).clamp(Vector3i.ONE, sz - Vector3i(2, 2, 2))
		var hi: Vector3i = (bx[1] as Vector3i).clamp(Vector3i.ONE, sz - Vector3i(1, 1, 1))
		for y in range(lo.y, hi.y):
			var y_off := y * szz
			for z in range(lo.z, hi.z):
				var row_off := (y_off + z) * sx
				for x in range(lo.x, hi.x):
					var vid := data[row_off + x]
					if vid != 0 and solid[vid] == 1:
						interior_solid[row_off + x] = true

	if interior_solid.is_empty():
		return {count = 0, sample = Vector3i.ZERO}

	var grounded := {}
	var queue: Array[int] = []
	var stride_z := sx
	var stride_y := sx * szz
	var nbr_offs: Array[int] = []
	for dy in range(-1, 2):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dy == 0 and dz == 0:
					continue
				nbr_offs.append(dx + dz * stride_z + dy * stride_y)

	for idx: int in interior_solid:
		var touches_bedrock := false
		for d_off: int in nbr_offs:
			var ni := idx + d_off
			if ni >= 0 and ni < data.size():
				var nv := data[ni]
				if nv != 0 and solid[nv] == 1 and not interior_solid.has(ni):
					touches_bedrock = true
					break
		if touches_bedrock:
			grounded[idx] = true
			queue.append(idx)

	var qi := 0
	while qi < queue.size():
		var cur := queue[qi]
		qi += 1
		for d_off: int in nbr_offs:
			var ni := cur + d_off
			if interior_solid.has(ni) and not grounded.has(ni):
				grounded[ni] = true
				queue.append(ni)

	var flt_count := interior_solid.size() - grounded.size()
	var sample := Vector3i.ZERO
	if flt_count > 0:
		for idx: int in interior_solid:
			if not grounded.has(idx):
				var fx := idx % sx
				var rem := idx / sx
				var fz := rem % szz
				var fy := rem / szz
				sample = Vector3i(fx, fy, fz) + origin
				break
	return {count = flt_count, sample = sample}


# ---------- Standing capsule & stair helpers ----------

static func _standing_clear(grid: _WalkGrid, p: Vector3i) -> bool:
	if not grid.is_solid(p.x, p.y - 1, p.z):
		return false
	for dy in range(0, MIN_HEAD):
		var rad := 4 if dy < CAP_H else 0
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz <= 16:
					if grid.is_solid(p.x + dx, p.y + dy, p.z + dz):
						return false
	return true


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
	var sy := 0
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
		sy = size.y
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
		var y_span := hi.y - lo.y
		for z in range(5, sz - 5):
			for x in range(5, sx - 5):
				var base := (z * sx + x) * (ny + 1)
				# Fast-skip 100% solid bedrock columns (no air anywhere in [lo.y .. hi.y)).
				if pre[base + y_span] >= y_span:
					continue
				var ys := PackedInt32Array()
				for k in range(1, y_span):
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
					stands[Vector2i(x, z)] = ys

	func is_solid(x: int, y: int, z: int) -> bool:
		if x < 0 or y < 0 or z < 0 or x >= sx or y >= sy or z >= sz:
			return true
		return solid[data[x + sx * (z + sz * y)]] == 1

	func headroom(x: int, y: int, z: int) -> int:
		var h := 0
		while y + h < sy and not is_solid(x, y + h, z):
			h += 1
		return h

	func snap_stand(want: Vector3i, max_r := 8) -> Vector3i:
		for r in range(0, max_r + 1):
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if maxi(absi(dx), absi(dz)) != r:
						continue
					var c := Vector2i(want.x + dx, want.z + dz)
					if not stands.has(c):
						continue
					for y: int in stands[c]:
						if absi(y - want.y) <= 4:
							return Vector3i(c.x, y, c.y)
		return Vector3i(0, -1, 0)

	func flood_with_ladders(start_hint: Vector3i, ladder_edges: Array) -> Dictionary:
		var seed_p := snap_stand(start_hint, 10)
		if seed_p.y < 0:
			return {}
		var ladder_map := {}
		for le: Array in ladder_edges:
			var a: Vector3i = le[0]
			var b: Vector3i = le[1]
			if not ladder_map.has(a):
				ladder_map[a] = []
			if not ladder_map.has(b):
				ladder_map[b] = []
			(ladder_map[a] as Array).append(b)
			(ladder_map[b] as Array).append(a)

		var seen := {seed_p: true}
		var q: Array[Vector3i] = [seed_p]
		var qi := 0
		var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		while qi < q.size():
			var p := q[qi]
			qi += 1
			for d: Vector2i in dirs:
				var c := Vector2i(p.x + d.x, p.z + d.y)
				if not stands.has(c):
					continue
				for y: int in stands[c]:
					var dy := y - p.y
					if dy <= STEP and dy >= -CAP_H:
						var np := Vector3i(c.x, y, c.y)
						if not seen.has(np):
							seen[np] = true
							q.append(np)
			if ladder_map.has(p):
				for dst: Vector3i in ladder_map[p]:
					if not seen.has(dst):
						seen[dst] = true
						q.append(dst)
		return seen

	func reach_area(reach: Dictionary, rect: Rect2i, fy: int) -> int:
		var cols := {}
		for p: Vector3i in reach:
			if rect.has_point(Vector2i(p.x, p.z)) and absi(p.y - fy) <= 8:
				cols[Vector2i(p.x, p.z)] = true
		return cols.size()

	func near(reach: Dictionary, xz: Vector2i, y_ref: int, rad: int) -> bool:
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz > rad * rad:
					continue
				var c := Vector2i(xz.x + dx, xz.y + dz)
				if not stands.has(c):
					continue
				for y: int in stands[c]:
					if absi(y - y_ref) <= 6 and reach.has(Vector3i(c.x, y, c.y)):
						return true
		return false
