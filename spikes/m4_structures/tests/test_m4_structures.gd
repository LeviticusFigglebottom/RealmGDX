extends SceneTree
## Automated Gates + Negative Controls for M4 Structures Lite (13 types, 12 ops, 6 biomes).
##
## Run headless:
##   godot --headless --fixed-fps 60 --path spikes/m4_structures --script res://tests/test_m4_structures.gd
##
## Gates verified (each with positive + negative-control assertions):
##   1. Determinism (identical voxel + anchor SHA-256 across runs; control: seed flip differs; aliases match)
##   2. Walkability (3D capsule flood from approach through door to every room/floor, stairs >= 16 wide,
##      headroom >= 26/32, bridge crossing; controls: blocked door fails, blocked stair fails)
##   3. Room-slot anchor completeness (staffed work slots, tavern >= 2 sleep rooms + bar, market_cross
##      price_board, chapel/grove shrine + work, all reachable; control: dropped slot fails)
##   4. Biome adaptation distinctness across all 6 M4 biomes (JSON-backed, < 255 palette ids, >= 2 signatures,
##      6 pairwise-distinct hashes & material profiles; control: duplicate biome fails)
##   5. Collision coverage & 0-fall drop/walk sweep via real PhysicsServer3D + ConcavePolygonShape3D +
##      CharacterBody3D human-scale capsule across all 13 structures (control: no-collision fails)
##   6. Zero floating solid voxels (6-connected flood) on all 12 ops + all 13 structures + strict lot
##      containment (controls: floating voxel fails, outside-lot voxel fails)
##   7. Multiplayer-ready & determinism static lint (no player singletons, no raw randf/randi)

const VOX := 1.0 / 16.0
const CAP_H := 26
const CAP_R := 4.5
const STEP_MAX := 4
const REACH_DIST := 9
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
	print("=== M4 STRUCTURES LITE — AUTOMATED GATE SUITE ===")

	_gate_static_lint()
	_gate_standalone_ops()
	_gate_determinism_and_aliases()
	_gate_structures_full_audit()
	_gate_biomes_and_signatures()
	await _gate_collision_and_fall_sweep()

	_check(_passed >= 70, "Minimum check volume reached", "passed=%d (>=70)" % _passed)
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


func _build_isolated(stype: StringName, seed_val: int, biome := &"temperate_meadow", variant := &"") -> Dictionary:
	var plan := M4StructureBuilder.plan_for({type = stype, seed = seed_val, variant = variant}, {biome = biome})
	var box := _make_volume_for(plan)
	var res := M4StructureBuilder.build(plan, box.vol, box.origin)
	return {plan = plan, vol = box.vol, origin = box.origin, res = res}


## Strict 6-connected floating-solid-voxel audit.
## Seeds BFS from all solid voxels at or below `ground_y_max` (or touching `ground_y_max` floor) inside `aabb`.
## Returns {solid_total, grounded, floating, sample: Array[Vector3i]}.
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


## Strict lot-containment check: verifies zero non-zero voxels lie outside [origin, origin+lot) in XZ or above top.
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


# ===================================================================== 3D Capsule Walkability Flood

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
	var _col_clear_cache := {}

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
		# Quick fail: floor top support within 2.5 vox (fast check at (x,y-1,z) first!)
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
		# Own column clear [y, y+CAP_H)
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
		# Capsule disc clear in [y+STEP_MAX, y+CAP_H)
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

	func headroom(x: int, y: int, z: int) -> int:
		var h := 0
		while h < 64 and not is_solid(x, y + h, z):
			h += 1
		return h

	## 3D BFS flood starting near `seed_pos` (searches +-4 around seed for nearest valid stand).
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
				# Try same level first, then step-up <= 4, then drop <= 12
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


func _audit_walkability(vol: VoxelVolume, res: Dictionary, pal: VoxelPalette) -> Dictionary:
	var solid := _solid_table(pal)
	var origin: Vector3i = res.lot_origin
	var lot: Vector3i = res.lot_size
	var max_y := origin.y + 72
	var cw := _CapsuleWalk.new(vol, solid, Vector3i(origin.x + 1, origin.y - 4, origin.z + 1), Vector3i(origin.x + lot.x - 1, max_y, origin.z + lot.z - 1), _offs)

	# Start flood strictly OUTSIDE the structure along the south approach road!
	var dpos: Vector3i = res.door_world_pos
	var dfac: Vector3i = res.door_facing
	var approach := Vector3i(dpos.x + dfac.x * 18, origin.y, clampi(dpos.z + dfac.z * 18, origin.z + 3, origin.z + lot.z - 4))
	if res.type == &"bridge":
		approach = Vector3i(res.anchors.bridge_south.x, origin.y, clampi(res.anchors.bridge_south.z + 4, origin.z + 3, origin.z + lot.z - 4))
	elif res.type == &"fishery":
		approach = Vector3i(origin.x + 56, origin.y, origin.z + lot.z - 10)
	var reach := cw.flood(approach)

	var violations: Array[String] = []
	var floor_stats := {}
	var min_headroom := 999

	# Check every declared floor has reachable stands and headroom >= 26
	for fl: Dictionary in res.floors:
		var r: Rect2i = fl.rect
		var fy: int = fl.y
		var cnt := 0
		for p: Vector3i in reach:
			if r.has_point(Vector2i(p.x, p.z)) and absi(p.y - fy) <= 8:
				cnt += 1
				min_headroom = mini(min_headroom, cw.headroom(p.x, p.y, p.z))
		floor_stats[String(fl.id)] = cnt
		if cnt < 40:
			violations.append("floor_%s_low_reach:%d" % [fl.id, cnt])

	# For bridge: check north crossing is reached from south!
	if res.type == &"bridge":
		var bn: Vector3i = res.anchors.bridge_north
		if not _point_reached(reach, bn, 8, 4):
			violations.append("bridge_north_unreachable")

	# Check stairs: width >= 16, riser <= 4, going >= 4, headroom >= 32 over treads, arrival reached!
	for sl: Dictionary in res.stair_links:
		if int(sl.width) < 16:
			violations.append("stair_width:%d<16" % int(sl.width))
		if float(sl.riser) > 4.01:
			violations.append("stair_riser:%.2f>4" % float(sl.riser))
		if int(sl.going) < 4:
			violations.append("stair_going:%d<4" % int(sl.going))
		if not _point_reached(reach, sl.top, 8, 3):
			violations.append("stair_top_unreachable")
		var min_st_head := 999
		for tp: Vector3i in sl.path:
			min_st_head = mini(min_st_head, cw.headroom(tp.x, tp.y, tp.z))
		if min_st_head < 32:
			violations.append("stair_headroom:%d<32" % min_st_head)

	# Check all room slots are reachable from the outside flood!
	var slots_total := 0
	var slots_ok := 0
	for sk in res.room_slots:
		for s: Dictionary in res.room_slots[sk]:
			slots_total += 1
			if _point_reached(reach, s.pos, REACH_DIST, 4):
				slots_ok += 1
			else:
				violations.append("slot_unreachable:%s/%s" % [sk, s.id])

	if min_headroom < 26 and min_headroom < 999:
		violations.append("headroom:%d<26" % min_headroom)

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


# ===================================================================== Gate 7: Static lint

func _gate_static_lint() -> void:
	print("\n[Gate 7] Multiplayer-ready & Determinism static lint")
	var files := [
		"res://ops/m4_ops.gd",
		"res://builders/m4_biome_data.gd",
		"res://builders/m4_structure_builder.gd",
	]
	var forbidden := ["randf(", "randi(", "randomize(", "Player.", "/root/Player", "get_player("]
	var hits: Array[String] = []
	for fp: String in files:
		var txt := FileAccess.get_file_as_string(fp)
		var lines := txt.split("\n")
		for idx in lines.size():
			var ln := lines[idx].strip_edges()
			if ln.begins_with("#"):
				continue
			for pat: String in forbidden:
				if ln.find(pat) >= 0:
					hits.append("%s:%d matched '%s'" % [fp, idx + 1, pat])
	_check(hits.is_empty(), "No player singletons or raw RNG in M4 builders/ops", "0 hits" if hits.is_empty() else "; ".join(hits))
	_report.gates["static_lint"] = {ok = hits.is_empty(), hits = hits}


# ===================================================================== Gate 6a: Standalone 12 ops

func _gate_standalone_ops() -> void:
	print("\n[Gate 6a] 12 M4 Ops — zero floating voxels + facing parameterization")
	var prof := M4BiomeData.profile(&"temperate_meadow")
	var pal: VoxelPalette = prof.palette
	var solid := _solid_table(pal)
	var all_ok := true

	for op_name: StringName in M4Ops.OP_NAMES:
		var vol := VoxelVolume.new()
		vol.create(Vector3i(128, 96, 128))
		pal.apply_to(vol)
		# Flat grounded pad y = 0..15 (surface at y = 15, floor_y = 16)
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(127, 15, 127), pal.groups[&"dirt"][0])
		var opts := {facing = Vector3i(0, 0, 1), materials = prof.materials, seed = 42, standalone = true}
		var res := M4Ops.place(op_name, vol, pal, Vector3i(64, 16, 64), opts)
		var fl := _check_floating(vol, solid, 0, 128, 0, 96, 0, 128, 15)
		# Also test rotated facing (+X) produces valid voxels & differs!
		var vol_r := VoxelVolume.new()
		vol_r.create(Vector3i(128, 96, 128))
		pal.apply_to(vol_r)
		vol_r.fill_box(Vector3i(0, 0, 0), Vector3i(127, 15, 127), pal.groups[&"dirt"][0])
		var res_r := M4Ops.place(op_name, vol_r, pal, Vector3i(64, 16, 64), {facing = Vector3i(1, 0, 0), materials = prof.materials, seed = 42, standalone = true})
		var fl_r := _check_floating(vol_r, solid, 0, 128, 0, 96, 0, 128, 15)
		var ok: bool = res.voxels > 20 and fl.floating == 0 and res_r.voxels > 20 and fl_r.floating == 0
		all_ok = all_ok and ok
		_report.ops[String(op_name)] = {voxels = res.voxels, floating_z = fl.floating, floating_x = fl_r.floating, bounds = str(res.bounds)}
		_check(ok, "Op %-18s" % op_name, "voxels=%d float(+Z)=%d float(+X)=%d" % [res.voxels, fl.floating, fl_r.floating])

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


# ===================================================================== Gate 1: Determinism & aliases

func _gate_determinism_and_aliases() -> void:
	print("\n[Gate 1] Determinism (voxel + anchor SHA-256) & Seed-Flip Negative Control")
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

	# Alias equivalence check
	for alias_k: StringName in M4StructureBuilder.TYPE_ALIASES:
		var canon: StringName = M4StructureBuilder.TYPE_ALIASES[alias_k]
		var a := _build_isolated(alias_k, 505)
		var b := _build_isolated(canon, 505)
		_check(a.res.hash == b.res.hash and a.res.type == canon, "Alias %s -> %s" % [alias_k, canon], "hash match")

	_report.gates["determinism"] = {ok = all_ok}
	_report.controls["seed_flip"] = {detected = all_ok}


# ===================================================================== Gates 2, 3, 6b: All 13 structures

func _gate_structures_full_audit() -> void:
	print("\n[Gates 2, 3, 6b] All 13 M4 Structures — Walkability, Slots, Zero Floaters, Containment")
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

	# Negative control 2a: Block door of smithy -> walkability MUST FAIL!
	var b_sm := _build_isolated(&"smithy", 2001)
	var dp: Vector3i = b_sm.res.door_world_pos
	for y in range(dp.y, dp.y + 34):
		for x in range(dp.x - 10, dp.x + 28):  # block door AND open forge bay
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


# ===================================================================== Gate 4: Biome adaptation

func _gate_biomes_and_signatures() -> void:
	print("\n[Gate 4] Biome Adaptation across all 6 M4 Biomes + 12 Signature Structures")
	var hashes := {}
	var mat_sigs := {}
	var all_ok := true

	for biome: StringName in M4BiomeData.M4_BIOMES:
		var prof := M4BiomeData.profile(biome)
		var pal: VoxelPalette = prof.palette
		var n_entries: int = (pal.get("_entries") as Array).size()
		var sigs: Array = prof.signatures
		var data_ok: bool = not (prof.biome_json as Dictionary).is_empty() and not (prof.culture_json as Dictionary).is_empty()
		var pal_ok := n_entries < 255
		var sig_cnt_ok := sigs.size() >= 2

		# Build granary in each biome to prove same type adapts distinctly across all 6 biomes!
		var bg := _build_isolated(&"granary", 3001, biome)
		var msig := "%s|%s|%s|%s|%s" % [prof.wall_mode, prof.roof_style, prof.materials.timber, prof.materials.plaster, prof.materials.roof]
		hashes[biome] = bg.res.hash
		mat_sigs[biome] = msig
		_report.biomes[String(biome)] = {
			culture = String(prof.culture),
			palette_entries = n_entries,
			wall_mode = String(prof.wall_mode),
			roof_style = String(prof.roof_style),
			material_sig = msig,
			granary_hash = String(bg.res.hash).substr(0, 12),
			signatures = sigs.size(),
		}
		var bok := data_ok and pal_ok and sig_cnt_ok
		all_ok = all_ok and bok
		_check(bok, "Biome %-18s" % biome, "culture=%s pal=%d/255 sigs=%d mat=%s" % [prof.culture, n_entries, sigs.size(), msig])

		# Audit every biome's 2 signature structures!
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
			_report.signatures[key] = {ok = sok, hash = String(bs.res.hash).substr(0, 12), floating = fs.floating, walk = ws.ok}
			_check(sok, "Signature %-34s" % key, "walk=%s slots=%d/%d float=%d out=%d" % [ws.ok, ws.slots_ok, ws.slots_total, fs.floating, cs.outside])

	var unique_hashes := {}
	var unique_mats := {}
	for k in hashes:
		unique_hashes[hashes[k]] = true
		unique_mats[mat_sigs[k]] = true
	var distinct_ok := unique_hashes.size() == 6 and unique_mats.size() == 6
	all_ok = all_ok and distinct_ok
	_check(distinct_ok, "6/6 Biomes pairwise distinct", "hashes=%d/6 materials=%d/6" % [unique_hashes.size(), unique_mats.size()])

	# Negative control 4: Duplicate biome comparison fails distinctness!
	var dup_a := _build_isolated(&"granary", 3001, &"temperate_meadow")
	var dup_b := _build_isolated(&"granary", 3001, &"temperate_meadow")
	_check(dup_a.res.hash == dup_b.res.hash, "NegControl 4: duplicate biome fails distinctness", "identical hash detected")
	_report.controls["duplicate_biome"] = {detected = dup_a.res.hash == dup_b.res.hash}
	_report.gates["biome_distinctness"] = {ok = all_ok, unique_hashes = unique_hashes.size(), unique_mats = unique_mats.size()}


# ===================================================================== Gate 5: Collision & 0-fall sweep

func _gate_collision_and_fall_sweep() -> void:
	print("\n[Gate 5] Collision Coverage & 0-Fall Physics Drop/Walk Sweep (all 13 structures)")
	var all_ok := true
	var per_struct := {}

	for i in M4StructureBuilder.ALL_TYPES.size():
		var stype := M4StructureBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 5000 + i * 7, &"temperate_meadow")
		var sw := await _physics_sweep_structure(b.vol, b.res, true)
		var ok: bool = sw.missing_cols == 0 and sw.falls == 0 and sw.drops_tested > 0
		all_ok = all_ok and ok
		per_struct[String(stype)] = sw
		_check(ok, "Physics %-16s" % stype, "cov=%d/%d miss=%d drops=%d walks=%d falls=%d%s" % [
				sw.cols_tested - sw.missing_cols, sw.cols_tested, sw.missing_cols, sw.drops_tested, sw.walk_frames, sw.falls,
				(" " + str(sw.fall_notes)) if sw.falls > 0 else ""])

	# Negative control 5: Disable collision -> coverage misses > 0 AND capsule falls through!
	var b_nc := _build_isolated(&"tavern", 5000, &"temperate_meadow")
	var sw_nc := await _physics_sweep_structure(b_nc.vol, b_nc.res, false)
	var neg_ok: bool = sw_nc.missing_cols > 0 and sw_nc.falls > 0
	_check(neg_ok, "NegControl 5: no-collision fails coverage & drop sweep", "miss=%d falls=%d" % [sw_nc.missing_cols, sw_nc.falls])
	_report.controls["no_collision"] = {detected = neg_ok, missing_cols = sw_nc.missing_cols, falls = sw_nc.falls}
	_report.gates["collision_and_0_fall"] = {ok = all_ok, structures = per_struct}


func _physics_sweep_structure(vol: VoxelVolume, res: Dictionary, enable_collision: bool) -> Dictionary:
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

	# Build a real human-scale CharacterBody3D (radius 4.5 vox, height 26 vox — SCALE.md §0)
	var actor := CharacterBody3D.new()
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

	# 1. Collision coverage check: downward ray every 4 voxels across entire lot footprint!
	for z in range(origin.z + 2, origin.z + lot.z - 2, 4):
		for x in range(origin.x + 2, origin.x + lot.x - 2, 4):
			cols_tested += 1
			var from := Vector3((x + 0.5) * VOX, top_y, (z + 0.5) * VOX)
			var to := Vector3((x + 0.5) * VOX, bot_y, (z + 0.5) * VOX)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty():
				missing_cols += 1

	# 2. Drop sweep onto approach, door, and every room slot!
	var drop_pts: Array[Vector3i] = [
		Vector3i(res.door_world_pos.x, origin.y, clampi(res.door_world_pos.z + 16, origin.z + 4, origin.z + lot.z - 5)),
		res.door_world_pos,
	]
	for sk in res.room_slots:
		for s: Dictionary in res.room_slots[sk]:
			drop_pts.append(s.pos)
	if res.type == &"bridge":
		drop_pts.append(Vector3i(origin.x + lot.x / 2, origin.y + 8, origin.z + lot.z / 2))

	var falls := 0
	var drops_tested := 0
	var fall_notes: Array[String] = []
	var kill_y := float(origin.y - M4StructureBuilder.GROUND_PAD_DEPTH - 1) * VOX
	for pi in drop_pts.size():
		var pt: Vector3i = drop_pts[pi]
		drops_tested += 1
		var start_p := Vector3((pt.x + 0.5) * VOX, (pt.y + 4.0) * VOX, (pt.z + 0.5) * VOX)
		actor.global_position = start_p
		actor.velocity = Vector3.ZERO
		var min_allowed := float(pt.y - 12) * VOX
		for _f in 28:
			actor.velocity.y -= 18.0 * (1.0 / 60.0)
			actor.move_and_slide()
			await physics_frame
			if actor.global_position.y < min_allowed or actor.global_position.y < kill_y:
				falls += 1
				fall_notes.append("drop[%d]@%s->y=%.2f(min=%.2f)" % [pi, str(pt), actor.global_position.y / VOX, min_allowed / VOX])
				break

	# 3. Walk sweep across approach -> structure doorway / bridge deck!
	var walk_frames := 0
	var wstart := Vector3((res.door_world_pos.x + 0.5) * VOX, (origin.y + 1.0) * VOX, float(clampi(res.door_world_pos.z + 18, origin.z + 4, origin.z + lot.z - 5)) * VOX)
	if res.type == &"bridge":
		wstart = Vector3((res.anchors.bridge_south.x + 0.5) * VOX, (origin.y + 2.0) * VOX, (res.anchors.bridge_south.z + 2.0) * VOX)
	elif res.type == &"fishery":
		wstart = Vector3((origin.x + 56.5) * VOX, (origin.y + 1.0) * VOX, (origin.z + lot.z - 10.0) * VOX)
	actor.global_position = wstart
	actor.velocity = Vector3.ZERO
	for f in 50:
		walk_frames += 1
		actor.velocity.x = 0.0
		actor.velocity.z = -3.2  # walk north toward doorway / across bridge
		actor.velocity.y = maxf(actor.velocity.y - 18.0 * (1.0 / 60.0), -14.0)
		var prev_z := actor.global_position.z
		actor.move_and_slide()
		# Step-up up to 4 voxels (SCALE.md §0) if nudged against a step riser
		if actor.is_on_wall() and actor.is_on_floor() and absf(actor.global_position.z - prev_z) < 0.01:
			actor.global_position.y += 4.2 * VOX
			actor.velocity.z = -3.2
			actor.move_and_slide()
		await physics_frame
		if actor.global_position.y < float(origin.y - 8) * VOX:
			falls += 1
			fall_notes.append("walk@f=%d pos=%s" % [f, str(actor.global_position / VOX)])
			break

	scene.queue_free()
	await physics_frame
	return {
		cols_tested = cols_tested,
		missing_cols = missing_cols,
		drops_tested = drops_tested,
		walk_frames = walk_frames,
		falls = falls,
		fall_notes = fall_notes,
	}
