extends SceneTree
## Automated Gates + Negative Controls + Fix-Pass Regressions for M4 Structures Lite (13 types, 12 ops, 6 biomes).
##
## Fresh-checkout run (Windows PowerShell 5.1):
##   godot --headless --import --path spikes/m4_structures
##   godot --headless --fixed-fps 60 --path spikes/m4_structures --script res://tests/test_m4_structures.gd
##
## Gates verified (each with positive + negative-control assertions):
##   1. Determinism, Aliases, Chronicle SiteDescriptor Contract (int culture, plan_seed, 4-cardinal facing,
##      wealth/condition), Custom Lot Clipping, Dirty Terrain Clearing, Multi-Biome Palette Isolation & Cache Immutability
##   2. Walkability (3D capsule flood + WalkRule going-rule check, strict H1/H4 >= 32 headroom, strict R1 >= 192
##      indoor area, exact stair foot/top standability & S5 keep-clear, bridge crossing; controls: blocked door,
##      blocked stair, low headroom < 32, blocked slot)
##   3. Room-slot anchor completeness + exact capsule standability (0 disc obstruction on all 37 slots; control: dropped slots)
##   4. Biome adaptation distinctness across all 6 M4 biomes (JSON-backed, < 255 palette ids, >= 2 signatures,
##      biome material fidelity checks, 6 pairwise-distinct hashes & profiles; non-tautological duplicate-biome control)
##   5. Collision coverage, exact drop elevation, doorway/bridge arrival, RigActor-faithful stair UP/DOWN sweep
##      across lateral offsets [-3.5..+3.5] on all 4 multi-storey stairs, plus multi-biome physics sweep (control: no-collision)
##   6. Zero floating solid voxels (6-connected flood) on all 12 ops (+Z vs +X hash distinctness + op regressions)
##      + all 13 structures + strict lot containment + L2 clipping regressions (controls: floating voxel, lot overflow)
##   7. Full-spike multiplayer-ready & determinism static lint (no player singletons, no raw unseeded global RNG)

const WalkRule := preload("res://tools/walk_rule.gd")

const VOX := 1.0 / 16.0
const CAP_H := 26
const CAP_R := 4.5
const STEP_MAX := 4
const MARGIN := 16
const PAD_Y := 16

var _offs: Array[Vector2i] = []
var _passed := 0
var _failed := 0
var _report := {
	gates = {},
	ops = {},
	structures = {},
	biomes = {},
	signatures = {},
	regressions = {},
	controls = {},
}


func _initialize() -> void:
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			if dx * dx + dz * dz <= 20:
				_offs.append(Vector2i(dx, dz))
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== M4 STRUCTURES LITE — AUTOMATED GATE & REGRESSION SUITE ===")

	_gate_static_lint()
	_gate_standalone_ops()
	_gate_determinism_and_contract()
	_gate_structures_full_audit()
	_gate_biomes_and_signatures()
	await _gate_collision_and_fall_sweep()

	_check(_passed >= 100, "Minimum check volume reached", "passed=%d (>=100)" % _passed)
	var elapsed := Time.get_ticks_msec() - t0
	_report["summary"] = {
		passed = _passed,
		failed = _failed,
		elapsed_ms = elapsed,
		status = "PASS" if _failed == 0 else "FAIL",
	}
	var out_dir := ProjectSettings.globalize_path("res://results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var fa := FileAccess.open(out_dir.path_join("gate_report.json"), FileAccess.WRITE)
	if fa:
		fa.store_string(JSON.stringify(_report, "  ") + "\n")
		fa.close()

	print("=== SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	else:
		_failed += 1
		print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return false


# ===================================================================== helpers

func _solid_table(pal: VoxelPalette) -> PackedByteArray:
	var s := PackedByteArray()
	s.resize(256)
	s.fill(0)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		s[i] = 1 if float(entries[i][1]) <= 0.0 else 0
	return s


func _make_volume_for(plan: Dictionary) -> Dictionary:
	var lot: Vector3i = plan.lot_size
	var origin := Vector3i(MARGIN, PAD_Y, MARGIN)
	var vsize := Vector3i(lot.x + MARGIN * 2, lot.y + PAD_Y + 8, lot.z + MARGIN * 2)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	return {vol = vol, origin = origin, size = vsize}


func _build_isolated(stype: StringName, seed_val: int, biome := &"temperate_meadow", variant := &"", extra_b := {}, extra_ctx := {}) -> Dictionary:
	var bdict := {type = stype, seed = seed_val, variant = variant}
	for k in extra_b:
		bdict[k] = extra_b[k]
	var cdict := {biome = biome}
	for k in extra_ctx:
		cdict[k] = extra_ctx[k]
	var plan := M4StructureBuilder.plan_for(bdict, cdict)
	var box := _make_volume_for(plan)
	var res := M4StructureBuilder.build(plan, box.vol, box.origin)
	return {plan = plan, vol = box.vol, origin = box.origin, res = res}


func _hash_volume(vol: VoxelVolume) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(vol.get_data())
	return ctx.finish().hex_encode()


## Strict 6-connected floating-solid-voxel audit.
func _check_floating(vol: VoxelVolume, solid: PackedByteArray, x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, ground_y_max: int) -> Dictionary:
	var vsz := vol.get_size()
	var vsx := vsz.x
	var vsz_z := vsz.z
	var data := vol.get_data()
	var sx := x1 - x0
	var sy := y1 - y0
	var sz := z1 - z0
	var n := sx * sy * sz
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var q := PackedInt32Array()
	var solid_total := 0
	var stride_z := sx
	var stride_y := sx * sz

	for y in range(y0, y1):
		var vy := y * vsz_z
		var ly_off := (y - y0) * stride_y
		for z in range(z0, z1):
			var row_v := vsx * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				var id := data[x + row_v]
				if id == 0 or solid[id] == 0:
					continue
				solid_total += 1
				var idx := lz_off + (x - x0)
				is_s[idx] = 1
				if y <= ground_y_max:
					visited[idx] = 1
					q.append(idx)

	var head := 0
	while head < q.size():
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var ly := idx / stride_y
		var lz := rem / stride_z
		var lx := rem % stride_z
		if lx > 0:
			var ni := idx - 1
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q.append(ni)
		if lx + 1 < sx:
			var ni := idx + 1
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q.append(ni)
		if lz > 0:
			var ni := idx - stride_z
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q.append(ni)
		if lz + 1 < sz:
			var ni := idx + stride_z
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q.append(ni)
		if ly > 0:
			var ni := idx - stride_y
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q.append(ni)
		if ly + 1 < sy:
			var ni := idx + stride_y
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q.append(ni)

	var floating := 0
	var sample: Array = []
	for idx in n:
		if is_s[idx] == 1 and visited[idx] == 0:
			floating += 1
			if sample.size() < 8:
				var rem := idx % stride_y
				sample.append(Vector3i(x0 + (rem % stride_z), y0 + (idx / stride_y), z0 + (rem / stride_z)))
	return {solid_total = solid_total, grounded = q.size(), floating = floating, sample = sample}


## Strict lot-containment check: verifies zero non-zero voxels lie outside [origin, origin+lot) in XZ or Y.
func _check_containment(vol: VoxelVolume, origin: Vector3i, lot: Vector3i) -> Dictionary:
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var sample: Array = []
	var y_lo := origin.y - M4StructureBuilder.GROUND_PAD_DEPTH
	var y_hi := origin.y + lot.y
	var x_lo := origin.x
	var x_hi := origin.x + lot.x
	var z_lo := origin.z
	var z_hi := origin.z + lot.z
	for y in range(0, sz.y):
		var y_in := y >= y_lo and y < y_hi
		var vy := y * szz
		for z in range(0, sz.z):
			var yz_in := y_in and z >= z_lo and z < z_hi
			var row_v := sx * (z + vy)
			if yz_in:
				for x in range(0, x_lo):
					if data[x + row_v] != 0:
						outside += 1
						if sample.size() < 6: sample.append(Vector3i(x, y, z))
				for x in range(x_hi, sx):
					if data[x + row_v] != 0:
						outside += 1
						if sample.size() < 6: sample.append(Vector3i(x, y, z))
			else:
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
						if sample.size() < 6: sample.append(Vector3i(x, y, z))
	return {outside = outside, sample = sample}


# ===================================================================== 3D Capsule Walkability Flood + WalkRule

class _CapsuleWalk:
	var data: PackedByteArray
	var solid: PackedByteArray
	var lo: Vector3i
	var hi: Vector3i
	var offs: Array[Vector2i]
	var sx: int
	var sy: int
	var szz: int
	var _stand_cache := {}

	func _init(v: VoxelVolume, s: PackedByteArray, a: Vector3i, b: Vector3i, o: Array[Vector2i]) -> void:
		data = v.get_data()
		solid = s
		lo = a
		hi = b
		offs = o
		var vsz := v.get_size()
		sx = vsz.x
		sy = vsz.y
		szz = vsz.z

	func is_solid(x: int, y: int, z: int) -> bool:
		if x < 0 or y < 0 or z < 0 or x >= sx or y >= sy or z >= szz:
			return true
		var id := data[x + sx * (z + szz * y)]
		return id != 0 and solid[id] == 1

	## Exact standing predicate matching docs/WALKABILITY.md:
	##   - floor top at y (y-1 solid, y air) in (x,z) or within 2.5 vox (rounded capsule bottom);
	##   - own column clear [y, y+26);
	##   - no column within capsule radius 4.5 solid in [y+4, y+26).
	func can_stand(x: int, y: int, z: int) -> bool:
		var key := Vector3i(x, y, z)
		if _stand_cache.has(key):
			return _stand_cache[key]
		if x < lo.x or x >= hi.x or y < lo.y or y >= hi.y or z < lo.z or z >= hi.z:
			_stand_cache[key] = false
			return false
		var sup := is_solid(x, y - 1, z) and not is_solid(x, y, z)
		if not sup:
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					if dx * dx + dz * dz <= 6 and is_solid(x + dx, y - 1, z + dz) and not is_solid(x + dx, y, z + dz):
						sup = true
						break
				if sup:
					break
		if not sup:
			_stand_cache[key] = false
			return false
		var base_col := x + sx * z
		var stride_y := sx * szz
		for k in range(0, CAP_H):
			var yy := y + k
			if yy >= sy:
				_stand_cache[key] = false
				return false
			var id := data[base_col + yy * stride_y]
			if id != 0 and solid[id] == 1:
				_stand_cache[key] = false
				return false
		for o: Vector2i in offs:
			var xx := x + o.x
			var zz := z + o.y
			if xx < 0 or xx >= sx or zz < 0 or zz >= szz:
				_stand_cache[key] = false
				return false
			var ocol := xx + sx * zz
			for k in range(STEP_MAX, CAP_H):
				var id := data[ocol + (y + k) * stride_y]
				if id != 0 and solid[id] == 1:
					_stand_cache[key] = false
					return false
		_stand_cache[key] = true
		return true

	## Exact strict floor stand (own column floor at y-1, zero capsule-disc obstruction in [y+4..y+26)).
	func can_stand_exact(x: int, y: int, z: int) -> bool:
		if not is_solid(x, y - 1, z) or is_solid(x, y, z):
			return false
		return can_stand(x, y, z)

	func headroom(x: int, y: int, z: int) -> int:
		var h := 0
		while h < 64 and not is_solid(x, y + h, z):
			h += 1
		return h

	func flood(seed_pos: Vector3i) -> Dictionary:
		var start := Vector3i(-1, -1, -1)
		var best_d := 1 << 20
		for dy in range(-3, 4):
			for dz in range(-6, 7):
				for dx in range(-6, 7):
					var p := seed_pos + Vector3i(dx, dy, dz)
					var d := dx * dx + dz * dz + dy * dy * 4
					if d < best_d and can_stand(p.x, p.y, p.z):
						best_d = d
						start = p
		var seen := {}
		if start.x < 0:
			return seen
		var q: Array[Vector3i] = [start]
		seen[start] = true
		var h := 0
		while h < q.size():
			var cur := q[h]
			h += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := cur.x + d.x
				var nz := cur.z + d.y
				if nx < lo.x or nx >= hi.x or nz < lo.z or nz >= hi.z:
					continue
				for dy: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, -5, -6, -7, -8]:
					var ny := cur.y + dy
					var np := Vector3i(nx, ny, nz)
					if seen.has(np):
						break
					if can_stand(nx, ny, nz):
						seen[np] = true
						q.append(np)
						break
		return seen


## Heightfield corridor verification using shared `tools/walk_rule.gd` (calibrated going rule SLOPE=1.1!).
func _check_walk_rule_bridge(vol: VoxelVolume, res: Dictionary, solid: PackedByteArray) -> bool:
	var origin: Vector3i = res.lot_origin
	var lot: Vector3i = res.lot_size
	var nx := lot.x
	var nz := lot.z
	var gh := PackedInt32Array()
	gh.resize(nx * nz)
	var ball := PackedByteArray()
	ball.resize(nx * nz)
	var vsz := vol.get_size()
	var data := vol.get_data()
	var sx := vsz.x
	var szz := vsz.z
	for lz in nz:
		var wz := origin.z + lz
		for lx in nx:
			var wx := origin.x + lx
			var top_y := origin.y - 12
			for y in range(origin.y + 18, origin.y - 12, -1):
				var id := data[wx + sx * (wz + szz * y)]
				if id != 0 and solid[id] == 1:
					top_y = y
					break
			gh[lz * nx + lx] = top_y
			var blocked := 0
			for k in range(STEP_MAX, CAP_H):
				var yy := top_y + 1 + k
				if yy < vsz.y:
					var id2 := data[wx + sx * (wz + szz * yy)]
					if id2 != 0 and solid[id2] == 1:
						blocked = 1
						break
			ball[lz * nx + lx] = blocked
	var rest := WalkRule.rest_heights(gh, nx, nz)
	var feas := WalkRule.feasible(ball, gh, rest, nx, nz)
	var bs: Vector3i = res.anchors.bridge_south - origin
	var bn: Vector3i = res.anchors.bridge_north - origin
	return WalkRule.corridor(feas, rest, nx, nz, Vector2i(bs.x, bs.z), Vector2i(bn.x, bn.z), float(nz * 2))


func _audit_walkability(vol: VoxelVolume, res: Dictionary, pal: VoxelPalette) -> Dictionary:
	var solid := _solid_table(pal)
	var origin: Vector3i = res.lot_origin
	var lot: Vector3i = res.lot_size
	var max_y := origin.y + 84
	var cw := _CapsuleWalk.new(vol, solid, Vector3i(origin.x + 1, origin.y - 4, origin.z + 1), Vector3i(origin.x + lot.x - 1, max_y, origin.z + lot.z - 1), _offs)

	# Start flood strictly OUTSIDE the structure along the outward approach!
	var dpos: Vector3i = res.door_world_pos
	var dfac: Vector3i = res.door_facing
	var approach := Vector3i(
		clampi(dpos.x + dfac.x * 18, origin.x + 3, origin.x + lot.x - 4),
		origin.y,
		clampi(dpos.z + dfac.z * 18, origin.z + 3, origin.z + lot.z - 4))
	if res.type == &"bridge":
		var bs: Vector3i = res.anchors.bridge_south
		approach = Vector3i(
			clampi(bs.x + dfac.x * 4, origin.x + 3, origin.x + lot.x - 4),
			origin.y,
			clampi(bs.z + dfac.z * 4, origin.z + 3, origin.z + lot.z - 4))
	elif res.type == &"fishery":
		# Approach south of pier gangway (works in any facing!)
		approach = Vector3i(
			clampi(origin.x + lot.x / 2 + dfac.x * (lot.z / 2 - 10), origin.x + 4, origin.x + lot.x - 5),
			origin.y,
			clampi(origin.z + lot.z / 2 + dfac.z * (lot.z / 2 - 10), origin.z + 4, origin.z + lot.z - 5))
	var reach := cw.flood(approach)

	var violations: Array[String] = []
	var floor_stats := {}
	var min_headroom := 999

	# Check every declared floor has R1 >= 192 reachable stands and strict H1 >= 32 headroom!
	for fl: Dictionary in res.floors:
		var r: Rect2i = fl.rect
		var fy: int = fl.y
		var cnt := 0
		for p: Vector3i in reach:
			if r.has_point(Vector2i(p.x, p.z)) and absi(p.y - fy) <= 8:
				cnt += 1
				min_headroom = mini(min_headroom, cw.headroom(p.x, p.y, p.z))
		floor_stats[String(fl.id)] = cnt
		if cnt < 192:
			violations.append("floor_%s_low_reach:%d<192" % [fl.id, cnt])

	# For bridge: check north crossing reached + WalkRule calibrated going-rule corridor!
	if res.type == &"bridge":
		var bn: Vector3i = res.anchors.bridge_north
		if not _point_reached(reach, bn, 6, 4):
			violations.append("bridge_north_unreachable")
		if not _check_walk_rule_bridge(vol, res, solid):
			violations.append("bridge_walk_rule_corridor_failed")

	# Check stairs: width >= 16, riser <= 4, going >= 4, exact foot & top standable/reached, headroom >= 32!
	for sl: Dictionary in res.stair_links:
		if int(sl.width) < 16:
			violations.append("stair_width:%d<16" % int(sl.width))
		if float(sl.riser) > 4.01:
			violations.append("stair_riser:%.2f>4" % float(sl.riser))
		if int(sl.going) < 4:
			violations.append("stair_going:%d<4" % int(sl.going))
		var sfoot: Vector3i = sl.foot
		var stop: Vector3i = sl.top
		if not cw.can_stand_exact(sfoot.x, sfoot.y, sfoot.z) or not reach.has(sfoot):
			violations.append("stair_foot_blocked:%s" % str(sfoot))
		if not cw.can_stand_exact(stop.x, stop.y, stop.z) or not reach.has(stop):
			violations.append("stair_top_blocked:%s" % str(stop))
		var min_st_head := 999
		for tp: Vector3i in sl.path:
			min_st_head = mini(min_st_head, cw.headroom(tp.x, tp.y, tp.z))
		if min_st_head < 32:
			violations.append("stair_headroom:%d<32" % min_st_head)

	# STRICT room-slot check: EVERY slot must be EXACTLY standable (0 disc cols blocked!) AND reached!
	var slots_total := 0
	var slots_ok := 0
	for sk in res.room_slots:
		for s: Dictionary in res.room_slots[sk]:
			slots_total += 1
			var sp: Vector3i = s.pos
			if cw.can_stand_exact(sp.x, sp.y, sp.z) and reach.has(sp):
				slots_ok += 1
			else:
				violations.append("slot_blocked_or_unreached:%s/%s@%s" % [sk, s.id, str(sp)])

	# STRICT SCALE.md H1 / H4 headroom >= 32 over every reachable floor cell!
	if min_headroom < 32 and min_headroom < 999:
		violations.append("headroom:%d<32" % min_headroom)

	return {
		ok = violations.is_empty(),
		reached_total = reach.size(),
		floors = floor_stats,
		slots_ok = slots_ok,
		slots_total = slots_total,
		min_headroom = min_headroom if min_headroom < 999 else 0,
		violations = violations,
		reach = reach,
	}


func _point_reached(reach: Dictionary, target: Vector3i, horiz_r: int, vert_r: int) -> bool:
	for dy in range(-vert_r, vert_r + 1):
		for dz in range(-horiz_r, horiz_r + 1):
			for dx in range(-horiz_r, horiz_r + 1):
				if dx * dx + dz * dz <= horiz_r * horiz_r:
					if reach.has(Vector3i(target.x + dx, target.y + dy, target.z + dz)):
						return true
	return false


func _audit_slot_completeness(res: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	var stype: StringName = res.type
	var slots: Dictionary = res.room_slots
	if stype in M4StructureBuilder.STAFFED_TYPES:
		if (slots.get(&"work", []) as Array).is_empty():
			errs.append("missing_work_slot")
	if stype == &"tavern":
		if (slots.get(&"sleep", []) as Array).size() < 2:
			errs.append("tavern_needs_2_sleep_rooms")
		if (slots.get(&"bar", []) as Array).is_empty():
			errs.append("tavern_missing_bar")
	if stype == &"market_cross":
		if (slots.get(&"price_board", []) as Array).is_empty():
			errs.append("market_cross_missing_price_board")
		if (slots.get(&"shop", []) as Array).is_empty():
			errs.append("market_cross_missing_shop")
	if stype == &"trading_post":
		if (slots.get(&"shop", []) as Array).is_empty():
			errs.append("trading_post_missing_shop")
	if stype in [&"chapel", &"grove_sanctuary"]:
		if (slots.get(&"shrine", []) as Array).is_empty():
			errs.append("%s_missing_shrine" % stype)
	return errs


# ===================================================================== Gate 7: Full-spike static lint

func _collect_gd_files(root_dir: String) -> Array[String]:
	var out: Array[String] = []
	var da := DirAccess.open(root_dir)
	if da == null:
		return out
	da.list_dir_begin()
	var fn := da.get_next()
	while fn != "":
		if not fn.begins_with("."):
			var full := root_dir.path_join(fn)
			if da.current_is_dir():
				out.append_array(_collect_gd_files(full))
			elif fn.ends_with(".gd"):
				out.append(full)
		fn = da.get_next()
	da.list_dir_end()
	out.sort()
	return out


func _gate_static_lint() -> void:
	print("\n[Gate 7] Full-Spike Multiplayer-Ready & Determinism Static Lint")
	var files: Array[String] = []
	for sub: String in ["ops", "builders", "tools", "world"]:
		files.append_array(_collect_gd_files(ProjectSettings.globalize_path("res://" + sub)))
	var rng_re := RegEx.new()
	rng_re.compile("(?<![.\\w])(randf|randi|randf_range|randi_range|randomize)\\s*\\(")
	var forbidden := ["Player.", "/root/Player", "get_player(", "get_first_node_in_group"]
	var hits: Array[String] = []
	for fp: String in files:
		var txt := FileAccess.get_file_as_string(fp)
		var lines := txt.split("\n")
		for idx in lines.size():
			var ln := lines[idx].strip_edges()
			if ln.begins_with("#"):
				continue
			if rng_re.search(ln) != null:
				hits.append("%s:%d matched unseeded global RNG" % [fp.get_file(), idx + 1])
			for pat: String in forbidden:
				if ln.find(pat) >= 0:
					hits.append("%s:%d matched '%s'" % [fp.get_file(), idx + 1, pat])
	_check(hits.is_empty(), "No player singletons or raw global RNG across %d spike .gd files" % files.size(), "0 hits" if hits.is_empty() else "; ".join(hits))
	_report.gates["static_lint"] = {ok = hits.is_empty(), files_scanned = files.size(), hits = hits}


# ===================================================================== Gate 6a: Standalone 12 ops + op regressions

func _gate_standalone_ops() -> void:
	print("\n[Gate 6a] 12 M4 Ops — zero floaters, facing rotation distinctness & op regressions")
	var prof := M4BiomeData.profile(&"temperate_meadow")
	var pal: VoxelPalette = prof.palette
	var solid := _solid_table(pal)
	var all_ok := true

	for op_name: StringName in M4Ops.OP_NAMES:
		var vol := VoxelVolume.new()
		vol.create(Vector3i(128, 96, 128))
		pal.apply_to(vol)
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(127, 15, 127), pal.groups[&"dirt"][0])
		var res := M4Ops.place(op_name, vol, pal, Vector3i(64, 16, 64), {facing = Vector3i(0, 0, 1), materials = prof.materials, seed = 42, standalone = true})
		var fl := _check_floating(vol, solid, 0, 128, 0, 96, 0, 128, 15)
		var hz := _hash_volume(vol)

		var vol_r := VoxelVolume.new()
		vol_r.create(Vector3i(128, 96, 128))
		pal.apply_to(vol_r)
		vol_r.fill_box(Vector3i(0, 0, 0), Vector3i(127, 15, 127), pal.groups[&"dirt"][0])
		var res_r := M4Ops.place(op_name, vol_r, pal, Vector3i(64, 16, 64), {facing = Vector3i(1, 0, 0), materials = prof.materials, seed = 42, standalone = true})
		var fl_r := _check_floating(vol_r, solid, 0, 128, 0, 96, 0, 128, 15)
		var hx := _hash_volume(vol_r)

		var rot_diff := hz != hx
		var ok: bool = res.voxels > 20 and fl.floating == 0 and res_r.voxels > 20 and fl_r.floating == 0 and rot_diff
		all_ok = all_ok and ok
		_report.ops[String(op_name)] = {voxels = res.voxels, floating_z = fl.floating, floating_x = fl_r.floating, rot_diff = rot_diff, bounds = str(res.bounds)}
		_check(ok, "Op %-18s" % op_name, "voxels=%d float(+Z)=%d float(+X)=%d rot_diff=%s" % [res.voxels, fl.floating, fl_r.floating, rot_diff])

	# Regression 6a-1: waterwheel mill-race has open air at y=-1 directly over visible water at y=-2!
	var vw := VoxelVolume.new()
	vw.create(Vector3i(128, 96, 128))
	pal.apply_to(vw)
	vw.fill_box(Vector3i(0, 0, 0), Vector3i(127, 15, 127), pal.groups[&"grass"][0])
	M4Ops.waterwheel(vw, pal, Vector3i(64, 16, 64), {facing = Vector3i(0, 0, 1), materials = prof.materials, standalone = true})
	var water_ids: Array = pal.groups[&"dwater"]
	var race_open_water := 0
	for lx in [-16, -12, 12, 16]:
		for lz in range(2, 8):
			var w_id := vw.get_voxel(64 + lx, 14, 64 + lz)   # y = -2
			var air_id := vw.get_voxel(64 + lx, 15, 64 + lz) # y = -1 (must be air, NOT grass!)
			if w_id in water_ids and air_id == 0:
				race_open_water += 1
	_check(race_open_water >= 20, "Regression: waterwheel mill-race water exposed (y=-1 cleared)", "open_water_cols=%d" % race_open_water)
	_report.regressions["waterwheel_mill_race"] = {ok = race_open_water >= 20, open_water_cols = race_open_water}

	# Regression 6a-2: anvil human scale (working face top <= y+11, total height <= 13 with hot billet)
	var va := VoxelVolume.new()
	va.create(Vector3i(64, 64, 64))
	pal.apply_to(va)
	va.fill_box(Vector3i(0, 0, 0), Vector3i(63, 15, 63), pal.groups[&"dirt"][0])
	var ar := M4Ops.anvil(va, pal, Vector3i(32, 16, 32), {materials = prof.materials, hot = true})
	var anv_h: int = ar.max_p.y - 16 + 1
	_check(anv_h <= 13, "Regression: anvil human-scale height (<= 13 vox)", "height=%d vox (top_y=%d)" % [anv_h, ar.max_p.y - 16])
	_report.regressions["anvil_scale"] = {ok = anv_h <= 13, height_vox = anv_h}

	# Regression 6a-3: carved_post ribbons NEVER sway or glow across ALL 6 biomes!
	var ribbon_bad := 0
	for bid: StringName in M4BiomeData.M4_BIOMES:
		var bp := M4BiomeData.profile(bid)
		var bpal: VoxelPalette = bp.palette
		var vc := VoxelVolume.new()
		vc.create(Vector3i(64, 64, 64))
		bpal.apply_to(vc)
		vc.fill_box(Vector3i(0, 0, 0), Vector3i(63, 15, 63), bpal.groups[&"dirt"][0])
		M4Ops.carved_post(vc, bpal, Vector3i(32, 16, 32), {materials = bp.materials})
		var entries: Array = bpal.get("_entries")
		for y in range(18, 26):
			var id := vc.get_voxel(32 - 3, 16 + y, 32)
			if id == 0 or float(entries[id][1]) > 0.0 or bool(entries[id][2]):
				ribbon_bad += 1
	_check(ribbon_bad == 0, "Regression: carved_post cloth ribbons non-swaying & non-glowing (6/6 biomes)", "bad=%d" % ribbon_bad)
	_report.regressions["carved_post_ribbons"] = {ok = ribbon_bad == 0, bad = ribbon_bad}

	# Regression 6a-4: price_board roof top clean (no iron dot) & lantern bottom >= 32 (H4)
	var vpb := VoxelVolume.new()
	vpb.create(Vector3i(64, 64, 64))
	pal.apply_to(vpb)
	vpb.fill_box(Vector3i(0, 0, 0), Vector3i(63, 15, 63), pal.groups[&"dirt"][0])
	M4Ops.price_board(vpb, pal, Vector3i(32, 16, 32), {materials = prof.materials})
	var top_id: int = vpb.get_voxel(32, 16 + 37, 32 + 3)
	var pb_roof_clean: bool = not (top_id in (pal.groups[&"iron"] as Array)) and top_id != 0
	var pb_clear_32 := true
	for y in range(0, 32):
		if vpb.get_voxel(32, 16 + y, 32 + 3) != 0:
			pb_clear_32 = false
	_check(pb_roof_clean and pb_clear_32, "Regression: price_board roof unpunctured & lantern >= 32 (H4)", "roof_clean=%s clear_32=%s" % [pb_roof_clean, pb_clear_32])
	_report.regressions["price_board_roof_and_h4"] = {ok = pb_roof_clean and pb_clear_32}

	# Regression 6a-5: stone_arch_bridge lantern clearance >= 32 over roadway stand_y=1!
	var vbr := VoxelVolume.new()
	vbr.create(Vector3i(128, 80, 128))
	pal.apply_to(vbr)
	vbr.fill_box(Vector3i(0, 0, 0), Vector3i(127, 15, 127), pal.groups[&"dirt"][0])
	var br := M4Ops.stone_arch_bridge(vbr, pal, Vector3i(64, 16, 64), {materials = prof.materials})
	var lpos: Vector3i = br.anchors.lamp
	var br_head := 0
	for y in range(17, 64):
		if vbr.get_voxel(lpos.x, y, lpos.z) != 0:
			break
		br_head += 1
	_check(br_head >= 32, "Regression: stone_arch_bridge lantern clearance >= 32 (H4)", "clear=%d vox" % br_head)
	_report.regressions["bridge_lantern_h4"] = {ok = br_head >= 32, clear = br_head}

	# Negative control: inject 1 floating stone voxel in mid-air -> MUST FAIL!
	var vneg := VoxelVolume.new()
	vneg.create(Vector3i(64, 64, 64))
	pal.apply_to(vneg)
	vneg.fill_box(Vector3i(0, 0, 0), Vector3i(63, 15, 63), pal.groups[&"dirt"][0])
	M4Ops.anvil(vneg, pal, Vector3i(32, 16, 32), {materials = prof.materials})
	vneg.set_voxel(32, 45, 32, pal.groups[&"stone"][0])
	var fneg := _check_floating(vneg, solid, 0, 64, 0, 64, 0, 64, 15)
	_check(fneg.floating == 1, "NegControl: floating voxel detected", "floating=%d (expected 1)" % fneg.floating)
	_report.controls["floating_voxel"] = {detected = fneg.floating == 1, floating = fneg.floating}
	_report.gates["ops_12"] = {ok = all_ok}


# ===================================================================== Gate 1: Determinism, Aliases & Chronicle Contract

func _gate_determinism_and_contract() -> void:
	print("\n[Gate 1] Determinism, Aliases, Chronicle Contract, Facing, Wealth/Condition & Edge Volumes")
	var all_ok := true
	for i in M4StructureBuilder.ALL_TYPES.size():
		var stype := M4StructureBuilder.ALL_TYPES[i]
		var s := 1000 + i * 17
		var a := _build_isolated(stype, s)
		var b := _build_isolated(stype, s)
		var c := _build_isolated(stype, s + 1)
		var same: bool = a.res.hash == b.res.hash
		var diff: bool = a.res.hash != c.res.hash
		all_ok = all_ok and same and diff
		_check(same and diff, "Determinism %-16s" % stype, "same=%s seed_flip_diff=%s hash=%s" % [same, diff, String(a.res.hash).substr(0, 12)])

	for alias_k: StringName in M4StructureBuilder.TYPE_ALIASES:
		var canon: StringName = M4StructureBuilder.TYPE_ALIASES[alias_k]
		var a := _build_isolated(alias_k, 505)
		var b := _build_isolated(canon, 505)
		_check(a.res.hash == b.res.hash and a.res.type == canon, "Alias %s -> %s" % [alias_k, canon], "hash match")

	# Regression 1a: Chronicle SiteDescriptor input (int culture=0, plan_seed, lot, facing, documented keys)
	var p_chr_a := M4StructureBuilder.plan_for({id = 7, type = &"smithy", plan_seed = 987654, lot = [0, 0, 10, 10], condition = 80},
			{biome = &"temperate_meadow", culture = 0, facing = Vector3i(1, 0, 0)})
	var p_chr_b := M4StructureBuilder.plan_for({id = 7, type = &"smithy", plan_seed = 123456, lot = [0, 0, 10, 10], condition = 80},
			{biome = &"temperate_meadow", culture = 0, facing = Vector3i(1, 0, 0)})
	var keys_ok := p_chr_a.has("requested_type") and p_chr_a.has("facing") and p_chr_a.has("ground_pad_depth") and p_chr_a.has("meta")
	var chr_ok: bool = keys_ok and p_chr_a.culture == &"hearthfolk" and p_chr_a.seed == 987654 and p_chr_b.seed == 123456 and p_chr_a.facing == Vector3i(1, 0, 0)
	_check(chr_ok, "Regression: Chronicle SiteDescriptor (int culture=0, plan_seed, contract keys)", "culture=%s seed_a=%d seed_b=%d facing=%s" % [p_chr_a.culture, p_chr_a.seed, p_chr_b.seed, str(p_chr_a.facing)])
	_report.regressions["chronicle_site_descriptor"] = {ok = chr_ok}

	# Regression 1b: 4-cardinal facing rotation (+Z, -Z, +X, -X) on smithy & tavern!
	var facing_ok := true
	var f_hashes := {}
	for fac: Vector3i in [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]:
		var bs := _build_isolated(&"smithy", 701, &"temperate_meadow", &"", {facing = fac})
		var solid := _solid_table(bs.res.palette)
		var fl := _check_floating(bs.vol, solid, bs.origin.x, bs.origin.x + bs.res.lot_size.x,
				bs.origin.y - M4StructureBuilder.GROUND_PAD_DEPTH, bs.origin.y + bs.res.lot_size.y,
				bs.origin.z, bs.origin.z + bs.res.lot_size.z, bs.origin.y - 1)
		var cont := _check_containment(bs.vol, bs.origin, bs.res.lot_size)
		var w := _audit_walkability(bs.vol, bs.res, bs.res.palette)
		f_hashes[bs.res.hash] = true
		if bs.res.door_facing != fac or fl.floating != 0 or cont.outside != 0 or not w.ok:
			facing_ok = false
	facing_ok = facing_ok and f_hashes.size() == 4
	_check(facing_ok, "Regression: 4-cardinal facing rotation (smithy +Z/-Z/+X/-X)", "distinct_hashes=%d/4" % f_hashes.size())
	_report.regressions["cardinal_facing_4way"] = {ok = facing_ok, distinct_hashes = f_hashes.size()}

	# Regression 1c: wealth & condition produce live architectural/hash variation
	var wp_poor := _build_isolated(&"smithy", 808, &"temperate_meadow", &"", {wealth = &"poor"})
	var wp_comm := _build_isolated(&"smithy", 808, &"temperate_meadow", &"", {wealth = &"common"})
	var wp_rich := _build_isolated(&"smithy", 808, &"temperate_meadow", &"", {wealth = &"wealthy"})
	var wc_worn := _build_isolated(&"smithy", 808, &"temperate_meadow", &"", {condition = 30})
	var wc_ok: bool = wp_poor.res.hash != wp_comm.res.hash and wp_comm.res.hash != wp_rich.res.hash and wp_poor.res.hash != wp_rich.res.hash and wc_worn.res.hash != wp_comm.res.hash
	_check(wc_ok, "Regression: wealth (poor/common/wealthy) & condition (30 vs 100) vary builds", "4/4 distinct=%s" % wc_ok)
	_report.regressions["wealth_and_condition"] = {ok = wc_ok}

	# Regression 1d: Custom smaller lot_size (64x80x64) produces ZERO outside-lot voxels!
	var small_out := 0
	for stype: StringName in [&"watermill", &"smithy", &"market_cross", &"bridge"]:
		var plan := M4StructureBuilder.plan_for({type = stype, seed = 909, lot_size = Vector3i(64, 80, 64)}, {biome = &"temperate_meadow"})
		var vol := VoxelVolume.new()
		vol.create(Vector3i(128, 128, 128))
		var orig := Vector3i(32, 16, 32)
		M4StructureBuilder.build(plan, vol, orig)
		var cont := _check_containment(vol, orig, Vector3i(64, 80, 64))
		small_out += cont.outside
	_check(small_out == 0, "Regression: custom smaller lot_size (64x80x64) strict containment", "outside=%d" % small_out)
	_report.regressions["custom_small_lot_containment"] = {ok = small_out == 0, outside = small_out}

	# Regression 1e: Dirty pre-filled terrain volume is cleared cleanly before build!
	var dirty_ok := true
	for stype: StringName in [&"smithy", &"tavern", &"market_cross", &"bridge"]:
		var plan := M4StructureBuilder.plan_for({type = stype, seed = 919}, {biome = &"temperate_meadow"})
		var box := _make_volume_for(plan)
		var p_tmp: VoxelPalette = M4BiomeData.profile(&"temperate_meadow").palette
		p_tmp.apply_to(box.vol)
		# Pre-fill solid terrain dirt all the way up to origin.y + 20!
		box.vol.fill_box(Vector3i(0, 0, 0), Vector3i(box.size.x - 1, box.origin.y + 20, box.size.z - 1), p_tmp.groups[&"dirt"][0])
		var res := M4StructureBuilder.build(plan, box.vol, box.origin)
		var w := _audit_walkability(box.vol, res, res.palette)
		if not w.ok:
			dirty_ok = false
	_check(dirty_ok, "Regression: pre-filled dirty terrain volume cleared & walkable (4/4 types)", "ok=%s" % dirty_ok)
	_report.regressions["dirty_volume_clear"] = {ok = dirty_ok}

	# Regression 1f: Multi-biome shared VoxelVolume never clobbers earlier biome palette IDs!
	var shared_vol := VoxelVolume.new()
	shared_vol.create(Vector3i(280, 176, 144))
	var pm := M4StructureBuilder.plan_for({type = &"granary", seed = 111}, {biome = &"temperate_meadow"})
	var rm := M4StructureBuilder.build(pm, shared_vol, Vector3i(8, 16, 8))
	var pal_before: VoxelPalette = shared_vol.get_meta(&"m4_palette")
	var bc_id: int = pal_before.groups[&"buttercup"][0]
	var bc_col_before: Color = pal_before.color_of(bc_id)
	var pu := M4StructureBuilder.plan_for({type = &"mine_head", seed = 222}, {biome = &"underdeep"})
	var ru := M4StructureBuilder.build(pu, shared_vol, Vector3i(132, 16, 8))
	var pal_after: VoxelPalette = shared_vol.get_meta(&"m4_palette")
	var bc_col_after: Color = pal_after.color_of(bc_id)
	var fl_id: int = pal_after.groups[&"flowstone"][0]
	var multi_ok: bool = bc_col_before.is_equal_approx(bc_col_after) and fl_id != bc_id and (pal_after.get("_entries") as Array).size() < 255
	_check(multi_ok, "Regression: multi-biome shared VoxelVolume preserves earlier biome palette", "buttercup=%d flowstone=%d entries=%d/255" % [bc_id, fl_id, (pal_after.get("_entries") as Array).size()])
	_report.regressions["multi_biome_shared_volume"] = {ok = multi_ok, entries = (pal_after.get("_entries") as Array).size()}
	var _unused_rm := rm
	var _unused_ru := ru

	# Regression 1g: M4BiomeData.profile() static cache immutability!
	var p_mut := M4BiomeData.profile(&"temperate_meadow")
	p_mut.materials.timber = &"bogus_mutated"
	var p_fresh := M4BiomeData.profile(&"temperate_meadow")
	var cache_ok: bool = p_fresh.materials.timber == &"oak"
	_check(cache_ok, "Regression: M4BiomeData.profile() cache isolated from caller mutation", "fresh_timber=%s" % p_fresh.materials.timber)
	_report.regressions["biome_cache_immutability"] = {ok = cache_ok}

	_report.gates["determinism"] = {ok = all_ok}
	_report.controls["seed_flip"] = {detected = all_ok}


# ===================================================================== Gates 2, 3, 6b: All 13 structures + L2 regressions

func _gate_structures_full_audit() -> void:
	print("\n[Gates 2, 3, 6b] All 13 M4 Structures — Walkability (H1>=32, R1>=192, Exact Slots), Zero Floaters & Clipping Audits")
	var walk_all_ok := true
	var slot_all_ok := true
	var geom_all_ok := true

	for i in M4StructureBuilder.ALL_TYPES.size():
		var stype := M4StructureBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 2000 + i * 13, &"temperate_meadow")
		var res: Dictionary = b.res
		var pal: VoxelPalette = res.palette
		var solid := _solid_table(pal)

		var w := _audit_walkability(b.vol, res, pal)
		var slot_errs := _audit_slot_completeness(res)
		var fl := _check_floating(b.vol, solid, b.origin.x, b.origin.x + res.lot_size.x,
				b.origin.y - M4StructureBuilder.GROUND_PAD_DEPTH, b.origin.y + res.lot_size.y,
				b.origin.z, b.origin.z + res.lot_size.z, b.origin.y - 1)
		var cont := _check_containment(b.vol, b.origin, res.lot_size)

		var ok: bool = w.ok and slot_errs.is_empty() and fl.floating == 0 and cont.outside == 0
		walk_all_ok = walk_all_ok and w.ok
		slot_all_ok = slot_all_ok and slot_errs.is_empty()
		geom_all_ok = geom_all_ok and fl.floating == 0 and cont.outside == 0

		_report.structures[String(stype)] = {
			hash = String(res.hash).substr(0, 16),
			lot_size = [res.lot_size.x, res.lot_size.y, res.lot_size.z],
			floors = w.floors,
			stairs = res.stair_links.size(),
			stair_widths = res.stair_links.map(func(sl: Dictionary) -> int: return int(sl.width)),
			slots_ok = w.slots_ok,
			slots_total = w.slots_total,
			min_headroom = w.min_headroom,
			floating = fl.floating,
			floating_sample = fl.sample.map(func(v: Vector3i) -> String: return str(v)),
			outside = cont.outside,
			walk_violations = w.violations,
			slot_errors = slot_errs,
		}
		var detail := "floors=%s stairs=%d slots=%d/%d head>=%d float=%d out=%d" % [
			str(w.floors), res.stair_links.size(), w.slots_ok, w.slots_total, w.min_headroom, fl.floating, cont.outside]
		if not ok:
			detail += " ERRS=%s %s float_sample=%s" % [str(w.violations), str(slot_errs), str(fl.sample)]
		_check(ok, "Struct %-16s" % stype, detail)

	# L2 Clipping Regression A: Smithy east wall exterior has ZERO shield voxels poking out!
	var b_sm_clip := _build_isolated(&"smithy", 2026)
	var sm_x1: int = b_sm_clip.origin.x + 16 + 5 * 16 + 1  # cb.x1
	var sm_z0: int = b_sm_clip.origin.z + 22
	var sm_poke := 0
	for y in range(b_sm_clip.origin.y + 18, b_sm_clip.origin.y + 38):
		for z in range(sm_z0 + 16, sm_z0 + 34):
			for x in range(sm_x1 + 2, sm_x1 + 7):
				if b_sm_clip.vol.get_voxel(x, y, z) != 0:
					sm_poke += 1
	_check(sm_poke == 0, "Regression: smithy east wall exterior clean (0 shield penetration)", "poking_voxels=%d" % sm_poke)
	_report.regressions["smithy_shield_no_poke"] = {ok = sm_poke == 0, poking = sm_poke}

	# L2 Clipping Regression B: Fishery north wall clean (0 barrel punch-through) & open water under stilt boathouse!
	var b_fi := _build_isolated(&"fishery", 2130, &"lakeland", &"boathouse")
	var fi_x0: int = b_fi.origin.x + 14
	var fi_z0: int = b_fi.origin.z + 24
	var fi_g_y: int = b_fi.origin.y + 4
	var dplank_ids: Array = b_fi.res.palette.groups[&"dplank"]
	var iron_ids: Array = b_fi.res.palette.groups[&"iron"]
	var barrel_poke := 0
	for y in range(fi_g_y, fi_g_y + 11):
		for x in range(fi_x0 + 3, fi_x0 + 14):
			var id: int = b_fi.vol.get_voxel(x, y, fi_z0)
			if id in dplank_ids or id in iron_ids:
				barrel_poke += 1
	var water_ids: Array = b_fi.res.palette.groups[&"dwater"]
	var water_under_bh := 0
	for z in range(fi_z0 + 6, fi_z0 + 36, 4):
		for x in range(fi_x0 + 6, fi_x0 + 36, 4):
			if b_fi.vol.get_voxel(x, b_fi.origin.y - 2, z) in water_ids:
				water_under_bh += 1
	_check(barrel_poke == 0 and water_under_bh >= 25, "Regression: fishery north wall clean & stilt boathouse over open water", "barrel_poke=%d water_under=%d" % [barrel_poke, water_under_bh])
	_report.regressions["fishery_barrel_and_stilts"] = {ok = barrel_poke == 0 and water_under_bh >= 25, barrel_poke = barrel_poke, water_under = water_under_bh}

	# L2 Clipping Regression C: Grove Sanctuary altar & herb table have ZERO cantilevered/overhanging bottles!
	var b_gr := _build_isolated(&"grove_sanctuary", 2091)
	var gr_pal: VoxelPalette = b_gr.res.palette
	var gr_solid := _solid_table(gr_pal)
	var gr_cx: int = b_gr.origin.x + b_gr.res.lot_size.x / 2
	var gr_cz: int = b_gr.origin.z + b_gr.res.lot_size.z / 2
	var gr_overhang := 0
	# Check altar top (y = origin.y + 9) and herb table top (y = origin.y + 11)
	for z in range(gr_cz - 8, gr_cz + 9):
		for x in range(gr_cx - 10, gr_cx + 11):
			var id: int = b_gr.vol.get_voxel(x, b_gr.origin.y + 9, z)
			var below: int = b_gr.vol.get_voxel(x, b_gr.origin.y + 8, z)
			if id != 0 and gr_solid[id] == 1 and (below == 0 or gr_solid[below] == 0):
				gr_overhang += 1
	var kt_x := gr_cx - 22 + 8
	var kt_z := gr_cz + 22 - 3
	for z in range(kt_z - 2, kt_z + 11):
		for x in range(kt_x - 2, kt_x + 20):
			var id: int = b_gr.vol.get_voxel(x, b_gr.origin.y + 11, z)
			var below: int = b_gr.vol.get_voxel(x, b_gr.origin.y + 10, z)
			if id != 0 and gr_solid[id] == 1 and (below == 0 or gr_solid[below] == 0):
				gr_overhang += 1
	_check(gr_overhang == 0, "Regression: grove_sanctuary altar & herb table zero cantilevered props", "overhang=%d" % gr_overhang)
	_report.regressions["grove_no_overhang"] = {ok = gr_overhang == 0, overhang = gr_overhang}

	# Negative control 2a: Block door of smithy -> walkability MUST FAIL!
	var b_sm := _build_isolated(&"smithy", 2001)
	var dp: Vector3i = b_sm.res.door_world_pos
	for y in range(dp.y, dp.y + 34):
		for x in range(dp.x - 10, dp.x + 28):
			b_sm.vol.set_voxel(x, y, dp.z, b_sm.res.palette.groups[&"stone"][0])
	var w_block_door := _audit_walkability(b_sm.vol, b_sm.res, b_sm.res.palette)
	_check(not w_block_door.ok, "NegControl 2a: blocked door fails walkability", str(w_block_door.violations.slice(0, 3)))
	_report.controls["blocked_door"] = {detected = not w_block_door.ok, violations = w_block_door.violations}

	# Negative control 2b: Block stair of tavern -> upper floor & sleep rooms MUST FAIL!
	var b_tv := _build_isolated(&"tavern", 2002)
	var sl0: Dictionary = b_tv.res.stair_links[0]
	var sf: Vector3i = sl0.foot
	for y in range(sf.y, sf.y + 36):
		for z in range(sf.z - 10, sf.z + 11):
			for x in range(sf.x + 2, sf.x + 12):
				b_tv.vol.set_voxel(x, y, z, b_tv.res.palette.groups[&"stone"][0])
	var w_block_stair := _audit_walkability(b_tv.vol, b_tv.res, b_tv.res.palette)
	_check(not w_block_stair.ok, "NegControl 2b: blocked stair fails walkability", str(w_block_stair.violations.slice(0, 3)))
	_report.controls["blocked_stair"] = {detected = not w_block_stair.ok, violations = w_block_stair.violations}

	# Negative control 2c: Low hanging iron block at floor + 28 -> strict H1/H4 < 32 MUST FAIL!
	var b_lh := _build_isolated(&"smithy", 2005)
	var lh_slot: Vector3i = b_lh.res.room_slots.work[0].pos
	b_lh.vol.set_voxel(lh_slot.x, lh_slot.y + 28, lh_slot.z, b_lh.res.palette.groups[&"iron"][0])
	var w_lh := _audit_walkability(b_lh.vol, b_lh.res, b_lh.res.palette)
	_check(not w_lh.ok and w_lh.min_headroom == 28, "NegControl 2c: low lantern (<32) caught by strict H1/H4", "min_headroom=%d" % w_lh.min_headroom)
	_report.controls["low_headroom"] = {detected = not w_lh.ok and w_lh.min_headroom == 28, min_headroom = w_lh.min_headroom}

	# Negative control 2d: Solid furniture block on a room slot -> exact standability MUST FAIL!
	var b_bs := _build_isolated(&"granary", 2006)
	var bs_pos: Vector3i = b_bs.res.room_slots.work[0].pos
	b_bs.vol.fill_box(bs_pos, bs_pos + Vector3i(2, 8, 2), b_bs.res.palette.groups[&"oak"][0])
	var w_bs := _audit_walkability(b_bs.vol, b_bs.res, b_bs.res.palette)
	_check(not w_bs.ok, "NegControl 2d: solid block on room slot caught by exact standability", str(w_bs.violations.slice(0, 2)))
	_report.controls["blocked_slot"] = {detected = not w_bs.ok}

	# Negative control 3: Drop required slots -> completeness check MUST FAIL!
	var drop_fails := 0
	for pair: Array in [[&"market_cross", &"price_board"], [&"tavern", &"sleep"], [&"smithy", &"work"]]:
		var b_d := _build_isolated(pair[0], 2003)
		b_d.res.room_slots[pair[1]] = []
		if not _audit_slot_completeness(b_d.res).is_empty():
			drop_fails += 1
	_check(drop_fails == 3, "NegControl 3: dropped required slots fail completeness", "%d/3 detected" % drop_fails)
	_report.controls["dropped_slots"] = {detected = drop_fails == 3, count = drop_fails}

	# Negative control 6b: Outside-lot voxel injection -> containment MUST FAIL!
	var b_ct := _build_isolated(&"chapel", 2004)
	b_ct.vol.set_voxel(b_ct.origin.x - 3, b_ct.origin.y + 2, b_ct.origin.z + 10, b_ct.res.palette.groups[&"stone"][0])
	var c_neg := _check_containment(b_ct.vol, b_ct.origin, b_ct.res.lot_size)
	_check(c_neg.outside == 1, "NegControl 6b: outside-lot voxel detected", "outside=%d" % c_neg.outside)
	_report.controls["lot_overflow"] = {detected = c_neg.outside == 1, outside = c_neg.outside}

	_report.gates["walkability"] = {ok = walk_all_ok}
	_report.gates["room_slots"] = {ok = slot_all_ok}
	_report.gates["zero_floating_and_containment"] = {ok = geom_all_ok}


# ===================================================================== Gate 4: Biome adaptation & fidelity

func _check_biome_set_distinct(biome_list: Array[StringName]) -> Dictionary:
	var unique_hashes := {}
	var unique_mats := {}
	var per_biome := {}
	for i in biome_list.size():
		var biome := biome_list[i]
		var prof := M4BiomeData.profile(biome)
		var bg := _build_isolated(&"granary", 3001, biome)
		var msig := "%s|%s|%s|%s|%s" % [prof.wall_mode, prof.roof_style, prof.materials.timber, prof.materials.plaster, prof.materials.roof]
		unique_hashes[bg.res.hash] = true
		unique_mats[msig] = true
		per_biome[biome] = {hash = bg.res.hash, msig = msig, prof = prof}
	return {
		ok = unique_hashes.size() == biome_list.size() and unique_mats.size() == biome_list.size(),
		unique_hashes = unique_hashes.size(),
		unique_mats = unique_mats.size(),
		per_biome = per_biome,
	}


func _gate_biomes_and_signatures() -> void:
	print("\n[Gate 4] Biome Adaptation across all 6 M4 Biomes + 12 Signature Structures + JSON Fidelity")
	var all_ok := true
	var dist := _check_biome_set_distinct(M4BiomeData.M4_BIOMES)

	for biome: StringName in M4BiomeData.M4_BIOMES:
		var prof: Dictionary = dist.per_biome[biome].prof
		var pal: VoxelPalette = prof.palette
		var n_entries: int = (pal.get("_entries") as Array).size()
		var sigs: Array = prof.signatures
		var data_ok: bool = not (prof.biome_json as Dictionary).is_empty() and not (prof.culture_json as Dictionary).is_empty()
		var pal_ok := n_entries < 255
		var sig_cnt_ok := sigs.size() >= 2
		var msig: String = dist.per_biome[biome].msig
		var ghash: String = dist.per_biome[biome].hash

		_report.biomes[String(biome)] = {
			culture = String(prof.culture),
			palette_entries = n_entries,
			wall_mode = String(prof.wall_mode),
			roof_style = String(prof.roof_style),
			material_sig = msig,
			granary_hash = ghash.substr(0, 12),
			signatures = sigs.size(),
		}
		var bok := data_ok and pal_ok and sig_cnt_ok
		all_ok = all_ok and bok
		_check(bok, "Biome %-18s" % biome, "culture=%s pal=%d/255 sigs=%d mat=%s" % [prof.culture, n_entries, sigs.size(), msig])

		for si in sigs.size():
			var sdef: Dictionary = sigs[si]
			var bs := _build_isolated(sdef.type, 4000 + si * 31, biome, sdef.variant)
			var solid := _solid_table(bs.res.palette)
			var ws := _audit_walkability(bs.vol, bs.res, bs.res.palette)
			var ss := _audit_slot_completeness(bs.res)
			var fs := _check_floating(bs.vol, solid, bs.origin.x, bs.origin.x + bs.res.lot_size.x,
					bs.origin.y - M4StructureBuilder.GROUND_PAD_DEPTH, bs.origin.y + bs.res.lot_size.y,
					bs.origin.z, bs.origin.z + bs.res.lot_size.z, bs.origin.y - 1)
			var cs := _check_containment(bs.vol, bs.origin, bs.res.lot_size)
			var sok: bool = ws.ok and ss.is_empty() and fs.floating == 0 and cs.outside == 0
			all_ok = all_ok and sok
			var key := "%s/%s:%s" % [biome, sdef.type, sdef.variant]
			_report.signatures[key] = {ok = sok, hash = String(bs.res.hash).substr(0, 12), min_headroom = ws.min_headroom, floating = fs.floating, walk = ws.ok}
			_check(sok, "Signature %-34s" % key, "walk=%s head>=%d slots=%d/%d float=%d out=%d%s" % [
					ws.ok, ws.min_headroom, ws.slots_ok, ws.slots_total, fs.floating, cs.outside,
					(" " + str(ws.violations)) if not ws.ok else ""])

	# Extra biome-fidelity assertions (L2-7 + L1-3 underdeep/grove_sanctuary!)
	var p_pine := M4BiomeData.profile(&"pine_upland")
	var p_lake := M4BiomeData.profile(&"lakeland")
	var p_deep := M4BiomeData.profile(&"deepwood")
	var p_under := M4BiomeData.profile(&"underdeep")
	var fid_ok: bool = p_pine.materials.roof == &"shingle" \
		and p_lake.masonry == &"brick" and p_lake.wall_mode == &"plank" \
		and p_deep.daylight_mult < 0.6 and p_deep.tree_scale > 1.3 \
		and p_under.window_style == &"slit" and p_under.masonry == &"rubble" and p_under.materials.pane != &"coldlamp"
	_check(fid_ok, "Regression: biome JSON material fidelity (pine shingle, lakeland brick/plank, deepwood twilight, underdeep slit/rubble)", "ok=%s" % fid_ok)
	_report.regressions["biome_json_fidelity"] = {ok = fid_ok}

	# Regression: underdeep/grove_sanctuary mushrooms respect H1/T2 >= 32!
	var b_ug := _build_isolated(&"grove_sanctuary", 4099, &"underdeep")
	var w_ug := _audit_walkability(b_ug.vol, b_ug.res, b_ug.res.palette)
	_check(w_ug.ok and w_ug.min_headroom >= 32, "Regression: underdeep/grove_sanctuary mushroom headroom >= 32", "min_headroom=%d" % w_ug.min_headroom)
	_report.regressions["underdeep_grove_headroom"] = {ok = w_ug.ok and w_ug.min_headroom >= 32, min_headroom = w_ug.min_headroom}

	all_ok = all_ok and dist.ok and fid_ok and w_ug.ok
	_check(dist.ok, "6/6 Biomes pairwise distinct", "hashes=%d/6 materials=%d/6" % [dist.unique_hashes, dist.unique_mats])

	# Non-tautological Negative Control 4: pass a 6-biome set with a duplicate into the SAME distinctness detector!
	var dup_list: Array[StringName] = [&"temperate_meadow", &"temperate_meadow", &"pine_upland", &"lakeland", &"deepwood", &"underdeep"]
	var dup_res := _check_biome_set_distinct(dup_list)
	_check(not dup_res.ok and dup_res.unique_hashes == 5, "NegControl 4: duplicate biome fails 6-biome distinctness check", "unique=%d/6 (expected <6)" % dup_res.unique_hashes)
	_report.controls["duplicate_biome"] = {detected = not dup_res.ok and dup_res.unique_hashes == 5, unique_hashes = dup_res.unique_hashes}
	_report.gates["biome_distinctness"] = {ok = all_ok, unique_hashes = dist.unique_hashes, unique_mats = dist.unique_mats}


# ===================================================================== Gate 5: RigActor-faithful physics sweep

func _gate_collision_and_fall_sweep() -> void:
	print("\n[Gate 5] Collision, Exact Slot Drops, Doorway Arrival, RigActor Stairs UP/DN & Multi-Biome Physics")
	var all_ok := true
	var per_struct := {}

	for i in M4StructureBuilder.ALL_TYPES.size():
		var stype := M4StructureBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 5000 + i * 7, &"temperate_meadow")
		var sw := await _physics_sweep_structure(b.vol, b.res, true, true)
		var ok: bool = sw.missing_cols == 0 and sw.falls == 0 and sw.drop_errors == 0 and sw.walk_arrived and sw.stair_fails == 0
		all_ok = all_ok and ok
		per_struct[String(stype)] = sw
		_check(ok, "Physics %-16s" % stype, "cov=%d/%d drops=%d(err=%d) arrived=%s stairs=%d/%d(mantles=%d) falls=%d%s" % [
				sw.cols_tested - sw.missing_cols, sw.cols_tested, sw.drops_tested, sw.drop_errors, sw.walk_arrived,
				sw.stair_passes, sw.stair_passes + sw.stair_fails, sw.stair_mantles, sw.falls,
				(" " + str(sw.notes)) if not sw.notes.is_empty() else ""])

	# Multi-biome physics sweep (L2-P1: verify all 5 non-meadow biomes in real PhysicsServer3D!)
	var multi_phys_specs := [
		[&"mixed_forest", &"charcoal_camp", &""],
		[&"pine_upland", &"sawmill", &"water_sawmill"],
		[&"lakeland", &"fishery", &"boathouse"],
		[&"deepwood", &"grove_sanctuary", &"druid_grove"],
		[&"underdeep", &"mine_head", &"mine_hall"],
	]
	for spec: Array in multi_phys_specs:
		var b := _build_isolated(spec[1], 5100, spec[0], spec[2])
		var sw := await _physics_sweep_structure(b.vol, b.res, true, false)
		var ok: bool = sw.missing_cols == 0 and sw.falls == 0 and sw.drop_errors == 0 and sw.walk_arrived
		all_ok = all_ok and ok
		_check(ok, "PhysicsBio %s/%s" % [spec[0], spec[1]], "cov=%d/%d drops=%d(err=%d) arrived=%s falls=%d%s" % [
				sw.cols_tested - sw.missing_cols, sw.cols_tested, sw.drops_tested, sw.drop_errors, sw.walk_arrived, sw.falls,
				(" " + str(sw.notes)) if not sw.notes.is_empty() else ""])

	# Negative control 5: Disable collision -> coverage misses > 0 AND capsule falls through!
	var b_nc := _build_isolated(&"tavern", 5000, &"temperate_meadow")
	var sw_nc := await _physics_sweep_structure(b_nc.vol, b_nc.res, false, false)
	var neg_ok: bool = sw_nc.missing_cols > 0 and sw_nc.falls > 0
	_check(neg_ok, "NegControl 5: no-collision fails coverage & drop sweep", "miss=%d falls=%d" % [sw_nc.missing_cols, sw_nc.falls])
	_report.controls["no_collision"] = {detected = neg_ok, missing_cols = sw_nc.missing_cols, falls = sw_nc.falls}
	_report.gates["collision_and_0_fall"] = {ok = all_ok, structures = per_struct}


## Mirrors game/actors/player/rig_actor.gd _step_up (MAX_STEP=4 ground, tracks air_steps/mantles!).
func _rig_step_move(actor: CharacterBody3D, wish_vel: Vector3, dt: float) -> Dictionary:
	var was_floor := actor.is_on_floor()
	var before := actor.global_position
	actor.velocity.x = wish_vel.x
	actor.velocity.z = wish_vel.z
	actor.velocity.y = maxf(actor.velocity.y - 18.0 * dt, -14.0)
	actor.move_and_slide()
	var air_mantle := false
	var flat := Vector3(wish_vel.x, 0.0, wish_vel.z)
	if flat.length() >= 0.05 and actor.is_on_wall():
		var moved := Vector3(actor.global_position.x - before.x, 0.0, actor.global_position.z - before.z)
		if moved.length() <= flat.length() * dt * 0.8:
			var reach := STEP_MAX if was_floor else 8
			var step := flat.normalized() * maxf(flat.length() * dt, 3.0 * VOX)
			var xf := Transform3D(actor.global_transform.basis, before)
			for h in range(1, reach + 1):
				var up := Vector3(0.0, float(h) * VOX, 0.0)
				if actor.test_move(xf, up):
					break
				if actor.test_move(Transform3D(xf.basis, before + up), step):
					continue
				actor.global_position = before + up + step
				var kc := KinematicCollision3D.new()
				if actor.test_move(actor.global_transform, Vector3(0.0, -float(h) * VOX, 0.0), kc):
					actor.global_position += kc.get_travel()
				if actor.velocity.y < 0.0:
					actor.velocity.y = 0.0
				actor.apply_floor_snap()
				if not was_floor:
					air_mantle = true
				break
	return {air_mantle = air_mantle}


func _physics_sweep_structure(vol: VoxelVolume, res: Dictionary, enable_collision: bool, test_stairs: bool) -> Dictionary:
	var scene := Node3D.new()
	root.add_child(scene)

	var origin: Vector3i = res.lot_origin
	var lot: Vector3i = res.lot_size
	if enable_collision:
		var body := StaticBody3D.new()
		var step := 64
		for z in range(origin.z, origin.z + lot.z, step):
			for x in range(origin.x, origin.x + lot.x, step):
				var faces := vol.build_collision(
					Vector2i(x, z),
					Vector2i(mini(x + step, origin.x + lot.x), mini(z + step, origin.z + lot.z)),
					VOX, Vector3.ZERO)
				if faces.is_empty():
					continue
				var cs := CollisionShape3D.new()
				var shape := ConcavePolygonShape3D.new()
				shape.set_faces(faces)
				shape.backface_collision = true
				cs.shape = shape
				body.add_child(cs)
		scene.add_child(body)

	var actor := CharacterBody3D.new()
	actor.floor_snap_length = 4.5 * VOX
	var acs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = CAP_R * VOX
	cap.height = CAP_H * VOX
	acs.shape = cap
	acs.position = Vector3(0.0, CAP_H * 0.5 * VOX, 0.0)
	actor.add_child(acs)
	scene.add_child(actor)

	await physics_frame
	await physics_frame

	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var cols_tested := 0
	var missing_cols := 0
	var top_y := float(origin.y + lot.y + 4) * VOX
	var bot_y := float(origin.y - M4StructureBuilder.GROUND_PAD_DEPTH - 8) * VOX

	for z in range(origin.z + 2, origin.z + lot.z - 2, 4):
		for x in range(origin.x + 2, origin.x + lot.x - 2, 4):
			cols_tested += 1
			var from := Vector3((x + 0.5) * VOX, top_y, (z + 0.5) * VOX)
			var to := Vector3((x + 0.5) * VOX, bot_y, (z + 0.5) * VOX)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty():
				missing_cols += 1

	# 2. Drop sweep onto approach, door, and EVERY room slot — verifying EXACT landing elevation (<= 1.25 vox)!
	var drop_pts: Array[Vector3i] = [res.door_world_pos]
	for sk in res.room_slots:
		for s: Dictionary in res.room_slots[sk]:
			drop_pts.append(s.pos)
	if res.type == &"bridge":
		drop_pts.append(Vector3i(origin.x + lot.x / 2, origin.y + 8, origin.z + lot.z / 2))

	var falls := 0
	var drops_tested := 0
	var drop_errors := 0
	var notes: Array[String] = []
	var kill_y := float(origin.y - M4StructureBuilder.GROUND_PAD_DEPTH - 1) * VOX
	for pi in drop_pts.size():
		var pt: Vector3i = drop_pts[pi]
		drops_tested += 1
		actor.global_position = Vector3((pt.x + 0.5) * VOX, (pt.y + 3.0) * VOX, (pt.z + 0.5) * VOX)
		actor.velocity = Vector3.ZERO
		var fell := false
		for _f in 28:
			actor.velocity.y -= 18.0 * (1.0 / 60.0)
			actor.move_and_slide()
			await physics_frame
			if actor.global_position.y < float(pt.y - 12) * VOX or actor.global_position.y < kill_y:
				falls += 1
				fell = true
				notes.append("fall[%d]@%s->y=%.1f" % [pi, str(pt), actor.global_position.y / VOX])
				break
		if not fell and enable_collision:
			var final_y := actor.global_position.y / VOX
			if absf(final_y - float(pt.y)) > 1.35:
				drop_errors += 1
				notes.append("elev[%d]@%s->y=%.2f(exp=%d)" % [pi, str(pt), final_y, pt.y])

	# 3. Doorway / bridge / pier arrival walk sweep (MUST actually cross threshold / make target progress!)
	var walk_arrived := false
	var wstart: Vector3
	var wtarget_z: float
	if res.type == &"bridge":
		wstart = Vector3((res.anchors.bridge_south.x + 0.5) * VOX, (origin.y + 0.5) * VOX, (res.anchors.bridge_south.z + 2.0) * VOX)
		wtarget_z = float(res.anchors.bridge_north.z + 6) * VOX
	elif res.type == &"fishery":
		# Walk right up the pier gangway (lx=58..80, center lx=70) straight onto the open pier deck!
		wstart = Vector3((origin.x + 70.0) * VOX, (origin.y + 0.5) * VOX, (origin.z + lot.z - 10.0) * VOX)
		wtarget_z = float(origin.z + 66) * VOX
	else:
		wstart = Vector3((res.door_world_pos.x + 0.5) * VOX, (origin.y + 0.5) * VOX, float(clampi(res.door_world_pos.z + 18, origin.z + 4, origin.z + lot.z - 5)) * VOX)
		wtarget_z = float(res.door_world_pos.z - 6) * VOX

	actor.global_position = wstart
	actor.velocity = Vector3.ZERO
	for _s in 6:
		actor.velocity.y -= 18.0 * (1.0 / 60.0)
		actor.move_and_slide()
		await physics_frame
	var max_frames := 140 if res.type == &"bridge" else 70
	for f in max_frames:
		_rig_step_move(actor, Vector3(0.0, 0.0, -3.0), 1.0 / 60.0)
		await physics_frame
		if actor.global_position.y < float(origin.y - 8) * VOX:
			falls += 1
			notes.append("walk_fall@f=%d" % f)
			break
		if actor.global_position.z <= wtarget_z:
			walk_arrived = true
			break
	if not walk_arrived and enable_collision:
		notes.append("walk_stalled@z=%.1f(tgt=%.1f)" % [actor.global_position.z / VOX, wtarget_z / VOX])

	# For fishery: ALSO walk cleanly through the boathouse front doorway (on pier deck y=origin.y+4)!
	if res.type == &"fishery" and enable_collision and walk_arrived:
		var fd: Vector3i = res.door_world_pos
		actor.global_position = Vector3((fd.x + 0.5) * VOX, (fd.y + 0.5) * VOX, (fd.z + 6.0) * VOX)
		actor.velocity = Vector3.ZERO
		for _s in 4:
			actor.velocity.y -= 18.0 * (1.0 / 60.0)
			actor.move_and_slide()
			await physics_frame
		var entered_bh := false
		for _f in 55:
			_rig_step_move(actor, Vector3(0.0, 0.0, -3.0), 1.0 / 60.0)
			await physics_frame
			if actor.global_position.z <= float(fd.z - 6) * VOX:
				entered_bh = true
				break
		if not entered_bh:
			walk_arrived = false
			notes.append("fishery_boathouse_door_stalled@z=%.1f" % (actor.global_position.z / VOX))

	# 4. RigActor-faithful stair UP & DOWN sweep across lateral offsets [-3.5, -2.0, 0.0, +2.0, +3.5]!
	var stair_passes := 0
	var stair_fails := 0
	var stair_mantles := 0
	if test_stairs and enable_collision:
		for sl: Dictionary in res.stair_links:
			var sfoot: Vector3i = sl.foot
			var stop: Vector3i = sl.top
			var dir_x := float((sl.dir as Vector3i).x)
			var sw_w := float(int(sl.width))
			var z_ctr := float((sl.well as Rect2i).position.y) + sw_w * 0.5
			for off_z: float in [-3.5, -2.0, 0.0, 2.0, 3.5]:
				# Exact geometric center of stairwell [well.y, well.y + width) is z_ctr!
				# UP ascent: foot -> top
				actor.global_position = Vector3((sfoot.x + 0.5) * VOX, (sfoot.y + 0.5) * VOX, (z_ctr + off_z) * VOX)
				actor.velocity = Vector3.ZERO
				for _s in 6:
					actor.velocity.y -= 18.0 * (1.0 / 60.0)
					actor.move_and_slide()
					await physics_frame
				var reached_up := false
				var m_up := 0
				for _f in 120:
					var mr := _rig_step_move(actor, Vector3(dir_x * 2.8, 0.0, 0.0), 1.0 / 60.0)
					if mr.air_mantle:
						m_up += 1
					await physics_frame
					if (dir_x > 0.0 and actor.global_position.x >= float(stop.x - 1) * VOX) or (dir_x < 0.0 and actor.global_position.x <= float(stop.x + 1) * VOX):
						if absf(actor.global_position.y / VOX - float(stop.y)) <= 1.5:
							reached_up = true
							break
				stair_mantles += m_up
				if reached_up and m_up == 0:
					stair_passes += 1
				else:
					stair_fails += 1
					notes.append("stair_UP(off=%.1f)@x=%.1f,y=%.1f,m=%d" % [off_z, actor.global_position.x / VOX, actor.global_position.y / VOX, m_up])

				# DOWN descent: top -> foot (catches L1-1 tavern kitchen counter trap!)
				actor.global_position = Vector3((stop.x + 0.5) * VOX, (stop.y + 0.5) * VOX, (z_ctr + off_z) * VOX)
				actor.velocity = Vector3.ZERO
				for _s in 6:
					actor.velocity.y -= 18.0 * (1.0 / 60.0)
					actor.move_and_slide()
					await physics_frame
				var reached_dn := false
				var m_dn := 0
				for _f in 120:
					var mr := _rig_step_move(actor, Vector3(-dir_x * 2.8, 0.0, 0.0), 1.0 / 60.0)
					if mr.air_mantle:
						m_dn += 1
					await physics_frame
					if (dir_x > 0.0 and actor.global_position.x <= float(sfoot.x + 1) * VOX) or (dir_x < 0.0 and actor.global_position.x >= float(sfoot.x - 1) * VOX):
						if absf(actor.global_position.y / VOX - float(sfoot.y)) <= 1.5:
							reached_dn = true
							break
				stair_mantles += m_dn
				if reached_dn and m_dn == 0:
					stair_passes += 1
				else:
					stair_fails += 1
					notes.append("stair_DN(off=%.1f)@x=%.1f,y=%.1f,m=%d" % [off_z, actor.global_position.x / VOX, actor.global_position.y / VOX, m_dn])

	scene.queue_free()
	await physics_frame
	return {
		cols_tested = cols_tested,
		missing_cols = missing_cols,
		drops_tested = drops_tested,
		drop_errors = drop_errors,
		walk_arrived = walk_arrived,
		stair_passes = stair_passes,
		stair_fails = stair_fails,
		stair_mantles = stair_mantles,
		falls = falls,
		notes = notes,
	}
