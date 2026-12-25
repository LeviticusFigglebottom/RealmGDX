extends SceneTree
## Step 3b Integrated Headless Gate Suite + Negative Controls for M5 Dark, Burial & Defence Structures (15 types, 18 ops).
##
## Run (Windows PowerShell 5.1):
##   godot --headless --fixed-fps 60 --path game --script res://world/structures/tests/test_m5_structures_integrated.gd
##
## Gates verified (each with positive + negative-control assertions):
##   S1. Data Contract & Determinism: exact 15 M5 types match data/structures/types/*.json & docs/STRUCTURES.md §11,
##       15/15 built, 15/15 distinct hashes, same-seed identical, seed-flip distinct, aliases, wealth, condition (<60).
##   S2. Walkability, H1/H4 (>=32 vox), D1 doorways (>=12x32), S1-S7 stairs, 100% can_stand_exact on all NPC/guard/
##       prisoner/lair/dungeon slots (+ negative controls: low ceiling <32, blocked slot, blocked door, blocked stair).
##   S3. Geometry & Containment: 0 floating voxels across 18 ops (+Z/+X rot_diff) & all 15 types x 4 cardinal facings
##       (60 builds, 4/4 distinct hashes), 0 out-of-lot voxels, custom lot clipping, dirty_volume_clear, matte cloth
##       check (+ negative controls: floating voxel, lot overflow).
##   S4. Gore Isolation (off vs low vs full): all 10 dark/lair types have 3 distinct states with 0 voxel diffs outside
##       dark_anchors, 0 stain/gore on off, 0 gore on low, non-swaying/non-glowing gore on full; all 5 non-dark types
##       have 0 diffs (+ negative control: synthetic gore voxel outside dark_anchors caught!).
##   S5. Live Physics Collision & Walkthrough: 0 missing collision probes, 0 falls, 0 drop errors across all 15 types,
##       doorway/threshold arrival, watchtower/palisade/cult_lodge stairs UP/DOWN across [-3.5..+3.5] (0 mantles),
##       palisade gate, lock-up cell corridor, crypt/barrow/ossuary dungeon entrance thresholds (+ negative control:
##       omitting collision fails!).
##   S6. Biome Differentiation (6 biomes incl. temperate_meadow, pine_upland, deepwood, underdeep), palette <= 225/255,
##       multi-biome shared VoxelVolume safety, Chronicle SiteDescriptor int-culture compat & static lint (0 singletons,
##       0 unseeded global RNG across all spike .gd files).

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
	gore = {},
	biomes = {},
	physics = {},
	controls = {},
}


func _initialize() -> void:
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			if dx * dx + dz * dz <= 20:
				_offs.append(Vector2i(dx, dz))
	_run.call_deferred()


var _digest_ctx: HashingContext = null

func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	_digest_ctx = HashingContext.new()
	_digest_ctx.start(HashingContext.HASH_SHA256)
	var t0 := Time.get_ticks_msec()
	print("=== STEP 3B INTEGRATED M5 DARK & DEFENCE STRUCTURES SUITE (S1-S6) ===")

	_gate_s1_data_contract_and_determinism()
	_gate_s2_walkability_and_slots()
	_gate_s3_geometry_facings_and_ops()
	_gate_s4_gore_isolation()
	await _gate_s5_live_physics_walkthrough()
	_gate_s6_biomes_chronicle_and_lint()

	var elapsed := Time.get_ticks_msec() - t0
	var digest_hex := _digest_ctx.finish().hex_encode()
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("=== M5 STRUCTURES INTEGRATED SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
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
	var plan := M5StructureBuilder.plan_for(bdict, cdict)
	var box := _make_volume_for(plan)
	var res := M5StructureBuilder.build(plan, box.vol, box.origin)
	return {plan = plan, vol = box.vol, origin = box.origin, res = res}


func _hash_volume(vol: VoxelVolume) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(vol.get_data())
	return ctx.finish().hex_encode()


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


func _check_containment(vol: VoxelVolume, origin: Vector3i, lot: Vector3i) -> Dictionary:
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var sample: Array = []
	var y_lo := origin.y - M5StructureBuilder.GROUND_PAD_DEPTH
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


func _audit_walkability(vol: VoxelVolume, res: Dictionary, pal: VoxelPalette) -> Dictionary:
	var solid := _solid_table(pal)
	var origin: Vector3i = res.lot_origin
	var lot: Vector3i = res.lot_size
	var max_y := origin.y + 88
	var cw := _CapsuleWalk.new(vol, solid, Vector3i(origin.x + 1, origin.y - 8, origin.z + 1), Vector3i(origin.x + lot.x - 1, max_y, origin.z + lot.z - 1), _offs)

	var dpos: Vector3i = res.door_world_pos
	var dfac: Vector3i = res.door_facing
	var approach_dist := 34 if res.type in [&"palisade", &"earthwork"] else 18
	var approach := Vector3i(
		clampi(dpos.x + dfac.x * approach_dist, origin.x + 5, origin.x + lot.x - 6),
		origin.y,
		clampi(dpos.z + dfac.z * approach_dist, origin.z + 5, origin.z + lot.z - 6))
	var reach := cw.flood(approach)

	var violations: Array[String] = []
	var floor_stats := {}
	var min_headroom := 999

	# Check doorway clear opening width >= 12 & height >= 32 (D1) at door_world_pos for enclosed doorways!
	if not (res.type in [&"gallows", &"gibbet"]):
		var perp := Vector3i(dfac.z, 0, -dfac.x)
		var clear_w := 0
		for u in range(-12, 13):
			var p := dpos + perp * u
			var ok_col := true
			for k in range(0, 32):
				if cw.is_solid(p.x, p.y + k, p.z):
					ok_col = false
					break
			if ok_col:
				clear_w += 1
		if clear_w < 12:
			violations.append("d1_door_clear_width:%d<12" % clear_w)

	for fl: Dictionary in res.floors:
		var r: Rect2i = fl.rect
		var fy: int = fl.y
		var cnt := 0
		for p: Vector3i in reach:
			if r.has_point(Vector2i(p.x, p.z)) and absi(p.y - fy) <= 8:
				cnt += 1
				min_headroom = mini(min_headroom, cw.headroom(p.x, p.y, p.z))
		floor_stats[String(fl.id)] = cnt
		var min_cells := 120 if fl.id == &"descent" else 192
		if cnt < min_cells:
			violations.append("floor_%s_low_reach:%d<%d" % [fl.id, cnt, min_cells])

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
	if slots_total == 0:
		violations.append("no_slots_exported")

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
	}


# ===================================================================== Gate S1: Data Contract & Determinism

func _gate_s1_data_contract_and_determinism() -> void:
	print("\n[Gate S1] Data Contract (15 M5 Types vs JSON & STRUCTURES.md) & Determinism")
	var data_dir := DataRoot.dir().path_join("structures/types")
	var json_m5: Array[StringName] = []
	var json_dark: Array[StringName] = []
	var da := DirAccess.open(data_dir)
	if da:
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if fn.ends_with(".json"):
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(data_dir.path_join(fn)))
				if parsed is Dictionary:
					for t: Variant in parsed.get("types", []):
						if t is Dictionary and String(t.get("rollout", "")) == "M5":
							var tid := StringName(String(t.id))
							json_m5.append(tid)
							if bool(t.get("dark", false)):
								json_dark.append(tid)
			fn = da.get_next()
		da.list_dir_end()
	json_m5.sort()
	json_dark.sort()

	var impl_m5 := M5StructureBuilder.ALL_TYPES.duplicate()
	impl_m5.sort()
	var impl_dark := M5StructureBuilder.DARK_TYPES.duplicate()
	impl_dark.sort()

	# Also cross-check docs/STRUCTURES.md §11 M5 line!
	var doc_path := DataRoot.dir().get_base_dir().path_join("docs/STRUCTURES.md")
	var doc_txt := FileAccess.get_file_as_string(doc_path)
	var doc_re := RegEx.new()
	doc_re.compile("(?m)^- \\*\\*M5\\*\\*[^:]*:(.*)$")
	var doc_m := doc_re.search(doc_txt)
	var doc_m5: Array[StringName] = []
	if doc_m:
		var tok_re := RegEx.new()
		tok_re.compile("`([a-z0-9_]+)`")
		for tm: RegExMatch in tok_re.search_all(doc_m.get_string(1)):
			doc_m5.append(StringName(tm.get_string(1)))
	doc_m5.sort()

	var set_match := json_m5.size() == 15 and impl_m5 == json_m5 and doc_m5 == json_m5
	var dark_match := json_dark.size() == 10 and impl_dark == json_dark
	_check(set_match, "S1: Exact 15/15 M5 types match JSON & STRUCTURES.md §11", "json=%d doc=%d impl=%d" % [json_m5.size(), doc_m5.size(), impl_m5.size()])
	_check(dark_match, "S1: Exact 10/10 dark:true M5 types match JSON", "json_dark=%d impl_dark=%d" % [json_dark.size(), impl_dark.size()])

	var unique_hashes := {}
	var det_ok := true
	for i in M5StructureBuilder.ALL_TYPES.size():
		var stype := M5StructureBuilder.ALL_TYPES[i]
		var s := 1000 + i * 19
		var a := _build_isolated(stype, s)
		var b := _build_isolated(stype, s)
		var c := _build_isolated(stype, s + 1)
		var same: bool = a.res.hash == b.res.hash
		var diff: bool = a.res.hash != c.res.hash
		unique_hashes[a.res.hash] = true
		det_ok = det_ok and same and diff
		_check(same and diff, "S1 Det %-16s" % stype, "same=%s flip_diff=%s hash=%s" % [same, diff, String(a.res.hash).substr(0, 12)])

	_check(unique_hashes.size() == 15, "S1: All 15/15 M5 types produce pairwise distinct hashes", "unique=%d/15" % unique_hashes.size())

	# Aliases, wealth & condition variation
	var alias_ok := true
	for ak: StringName in M5StructureBuilder.TYPE_ALIASES:
		var canon: StringName = M5StructureBuilder.TYPE_ALIASES[ak]
		var ba := _build_isolated(ak, 505)
		var bc := _build_isolated(canon, 505)
		if ba.res.hash != bc.res.hash or ba.res.type != canon:
			alias_ok = false
	_check(alias_ok, "S1: Type aliases resolve identically", "%d aliases" % M5StructureBuilder.TYPE_ALIASES.size())

	var w_poor := _build_isolated(&"plague_house", 808, &"temperate_meadow", &"", {wealth = &"poor"})
	var w_comm := _build_isolated(&"plague_house", 808, &"temperate_meadow", &"", {wealth = &"common"})
	var w_rich := _build_isolated(&"plague_house", 808, &"temperate_meadow", &"", {wealth = &"wealthy"})
	var c_worn := _build_isolated(&"plague_house", 808, &"temperate_meadow", &"", {condition = 30})
	var wc_ok: bool = w_poor.res.hash != w_comm.res.hash and w_comm.res.hash != w_rich.res.hash and w_poor.res.hash != w_rich.res.hash and c_worn.res.hash != w_comm.res.hash
	_check(wc_ok, "S1: wealth (poor/common/wealthy) & condition (30 vs 100) vary builds", "4/4 distinct=%s" % wc_ok)

	_report.gates["S1_contract_determinism"] = {ok = set_match and dark_match and det_ok and unique_hashes.size() == 15 and alias_ok and wc_ok, unique_hashes = unique_hashes.size()}


# ===================================================================== Gate S2: Walkability, H1/H4, D1, Stairs & Exact Slots

func _gate_s2_walkability_and_slots() -> void:
	print("\n[Gate S2] Walkability, H1/H4 >= 32, D1 Doorways, S1-S7 Stairs & 100% can_stand_exact Slots")
	var all_ok := true
	var total_slots := 0
	var ok_slots := 0

	for i in M5StructureBuilder.ALL_TYPES.size():
		var stype := M5StructureBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 2000 + i * 17, &"temperate_meadow")
		var res: Dictionary = b.res
		var w := _audit_walkability(b.vol, res, res.palette)
		total_slots += w.slots_total
		ok_slots += w.slots_ok
		all_ok = all_ok and w.ok
		_report.structures[String(stype)] = {
			hash = String(res.hash).substr(0, 16),
			lot_size = [res.lot_size.x, res.lot_size.y, res.lot_size.z],
			dark = res.dark,
			floors = w.floors,
			stairs = res.stair_links.size(),
			slots_ok = w.slots_ok,
			slots_total = w.slots_total,
			min_headroom = w.min_headroom,
			walk_ok = w.ok,
			violations = w.violations,
		}
		var detail := "floors=%s stairs=%d slots=%d/%d head>=%d%s" % [
			str(w.floors), res.stair_links.size(), w.slots_ok, w.slots_total, w.min_headroom,
			(" ERRS=" + str(w.violations)) if not w.ok else ""]
		_check(w.ok, "S2 Walk %-16s" % stype, detail)

	# Negative Control S2a: Lowered ceiling / hanging block < 32 vox MUST FAIL!
	var b_lh := _build_isolated(&"lockup", 2101)
	var lh_slot: Vector3i = b_lh.res.room_slots.work[0].pos
	b_lh.vol.set_voxel(lh_slot.x, lh_slot.y + 28, lh_slot.z, b_lh.res.palette.groups[&"iron"][0])
	var w_lh := _audit_walkability(b_lh.vol, b_lh.res, b_lh.res.palette)
	_check(not w_lh.ok and w_lh.min_headroom == 28, "S2 NegControl: lowered ceiling (<32) caught", "min_headroom=%d" % w_lh.min_headroom)
	_report.controls["low_headroom"] = {detected = not w_lh.ok and w_lh.min_headroom == 28, min_headroom = w_lh.min_headroom}

	# Negative Control S2b: Blocked room slot MUST FAIL can_stand_exact!
	var b_bs := _build_isolated(&"crypt", 2102)
	var bs_pos: Vector3i = b_bs.res.room_slots.dungeon_entrance[0].pos
	b_bs.vol.fill_box(bs_pos, bs_pos + Vector3i(2, 10, 2), b_bs.res.palette.groups[&"stone"][0])
	var w_bs := _audit_walkability(b_bs.vol, b_bs.res, b_bs.res.palette)
	_check(not w_bs.ok, "S2 NegControl: blocked slot caught by can_stand_exact", str(w_bs.violations.slice(0, 2)))
	_report.controls["blocked_slot"] = {detected = not w_bs.ok}

	# Negative Control S2c: Blocked watchtower stair MUST FAIL!
	var b_st := _build_isolated(&"watchtower", 2103)
	var sl0: Dictionary = b_st.res.stair_links[0]
	var sf: Vector3i = sl0.foot
	for y in range(sf.y, sf.y + 36):
		for z in range(sf.z - 8, sf.z + 9):
			for x in range(sf.x + 2, sf.x + 12):
				b_st.vol.set_voxel(x, y, z, b_st.res.palette.groups[&"stone"][0])
	var w_st := _audit_walkability(b_st.vol, b_st.res, b_st.res.palette)
	_check(not w_st.ok, "S2 NegControl: blocked watchtower stair caught", str(w_st.violations.slice(0, 2)))
	_report.controls["blocked_stair"] = {detected = not w_st.ok}

	_report.gates["S2_walkability"] = {ok = all_ok, slots_ok = ok_slots, slots_total = total_slots}


# ===================================================================== Gate S3: Ops, 15x4 Cardinal Facings, Floaters & Containment

func _gate_s3_geometry_facings_and_ops() -> void:
	print("\n[Gate S3] 18 M5 Ops + All 15 Types x 4 Cardinal Facings (0 Floaters, 0 Out-of-Lot, Dirty Clear, Matte Cloth)")
	var prof := M5StructureBuilder.m5_profile(&"temperate_meadow")
	var pal: VoxelPalette = prof.palette
	var solid := _solid_table(pal)

	# 1. All 18 standalone ops: 0 floaters in +Z & +X, distinct rotated hashes!
	var ops_ok := true
	for op_name: StringName in M5Ops.OP_NAMES:
		var vol := VoxelVolume.new()
		vol.create(Vector3i(128, 96, 128))
		pal.apply_to(vol)
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(127, 15, 127), pal.groups[&"dirt"][0])
		var rz := M5Ops.place(op_name, vol, pal, Vector3i(64, 16, 64), {facing = Vector3i(0, 0, 1), materials = prof.materials, seed = 42})
		var flz := _check_floating(vol, solid, 0, 128, 0, 96, 0, 128, 15)
		var hz := _hash_volume(vol)

		var volx := VoxelVolume.new()
		volx.create(Vector3i(128, 96, 128))
		pal.apply_to(volx)
		volx.fill_box(Vector3i(0, 0, 0), Vector3i(127, 15, 127), pal.groups[&"dirt"][0])
		var rx := M5Ops.place(op_name, volx, pal, Vector3i(64, 16, 64), {facing = Vector3i(1, 0, 0), materials = prof.materials, seed = 42})
		var flx := _check_floating(volx, solid, 0, 128, 0, 96, 0, 128, 15)
		var hx := _hash_volume(volx)

		var ok: bool = rz.voxels > 20 and rx.voxels > 20 and flz.floating == 0 and flx.floating == 0 and hz != hx
		_digest_ctx.update(("op|%s|%s|%s\n" % [op_name, hz, hx]).to_utf8_buffer())
		ops_ok = ops_ok and ok
		_report.ops[String(op_name)] = {voxels = rz.voxels, float_z = flz.floating, float_x = flx.floating, rot_diff = hz != hx}
		_check(ok, "S3 Op  %-16s" % op_name, "vox=%d float(+Z)=%d float(+X)=%d rot_diff=%s%s" % [
			rz.voxels, flz.floating, flx.floating, hz != hx, (" sample=" + str(flz.sample)) if flz.floating > 0 else ""])

	# 2. All 15 structures x 4 cardinal facings (+Z, -Z, +X, -X): 0 floaters, 0 out-of-lot, 4/4 distinct rotated hashes!
	var facings: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]
	var structs_ok := true
	var total_builds := 0
	for i in M5StructureBuilder.ALL_TYPES.size():
		var stype := M5StructureBuilder.ALL_TYPES[i]
		var hashes := {}
		var fl_sum := 0
		var out_sum := 0
		var fac_match := true
		var fl_sample: Array = []
		for fac: Vector3i in facings:
			total_builds += 1
			var b := _build_isolated(stype, 3000 + i * 13, &"temperate_meadow", &"", {facing = fac})
			var s_tbl := _solid_table(b.res.palette)
			var fl := _check_floating(b.vol, s_tbl, b.origin.x, b.origin.x + b.res.lot_size.x,
					b.origin.y - M5StructureBuilder.GROUND_PAD_DEPTH, b.origin.y + b.res.lot_size.y,
					b.origin.z, b.origin.z + b.res.lot_size.z, b.origin.y - 1)
			var cont := _check_containment(b.vol, b.origin, b.res.lot_size)
			fl_sum += fl.floating
			out_sum += cont.outside
			if fl.floating > 0 and fl_sample.is_empty():
				fl_sample = fl.sample
			if b.res.door_facing != fac:
				fac_match = false
			hashes[b.res.hash] = true
			_digest_ctx.update(("s4|%s|%s|%s\n" % [stype, fac, b.res.hash]).to_utf8_buffer())
		var ok := fl_sum == 0 and out_sum == 0 and fac_match and hashes.size() == 4
		structs_ok = structs_ok and ok
		_check(ok, "S3 4-Way %-14s" % stype, "hashes=%d/4 float=%d out=%d%s" % [hashes.size(), fl_sum, out_sum, (" sample=" + str(fl_sample)) if fl_sum > 0 else ""])

	# 3. Custom smaller lot_size containment + dirty pre-filled volume clear!
	var small_out := 0
	for stype: StringName in [&"watchtower", &"palisade", &"crypt", &"boss_hall"]:
		var plan := M5StructureBuilder.plan_for({type = stype, seed = 909, lot_size = Vector3i(64, 80, 64)}, {biome = &"temperate_meadow"})
		var vol := VoxelVolume.new()
		vol.create(Vector3i(128, 128, 128))
		var orig := Vector3i(32, 16, 32)
		M5StructureBuilder.build(plan, vol, orig)
		small_out += _check_containment(vol, orig, Vector3i(64, 80, 64)).outside
	_check(small_out == 0, "S3: Custom smaller lot_size (64x80x64) strict containment", "outside=%d" % small_out)

	var dirty_ok := true
	for stype: StringName in [&"watchtower", &"lockup", &"palisade", &"crypt", &"boss_hall"]:
		var plan := M5StructureBuilder.plan_for({type = stype, seed = 919}, {biome = &"temperate_meadow"})
		var box := _make_volume_for(plan)
		var p_tmp: VoxelPalette = M5StructureBuilder.m5_profile(&"temperate_meadow").palette
		p_tmp.apply_to(box.vol)
		box.vol.fill_box(Vector3i(0, 0, 0), Vector3i(box.size.x - 1, box.origin.y + 22, box.size.z - 1), p_tmp.groups[&"dirt"][0])
		var res := M5StructureBuilder.build(plan, box.vol, box.origin)
		var w := _audit_walkability(box.vol, res, res.palette)
		if not w.ok:
			dirty_ok = false
	_check(dirty_ok, "S3: dirty_volume_clear verified across 5 M5 structures", "ok=%s" % dirty_ok)

	# 4. Matte non-swaying cloth banners/pennants check (STYLE_RULES §3.4: cloth NEVER sways or glows!)
	var cloth_bad := 0
	for gname: StringName in [&"rug", &"rpaint", &"canvas", &"linen", &"rag"]:
		var entries: Array = pal.get("_entries")
		for id: int in pal.groups.get(gname, []):
			if float(entries[id][1]) > 0.0 or bool(entries[id][2]):
				cloth_bad += 1
	_check(cloth_bad == 0, "S3: Matte non-swaying cloth groups (STYLE §3.4)", "bad=%d" % cloth_bad)

	# 5. Architectural clearance regressions: plague_house east chimney wall & cult_lodge partition wall have 0 buried/bisected windows!
	var b_ph := _build_isolated(&"plague_house", 3201)
	var ph_vol: VoxelVolume = b_ph.vol
	var ph_orig: Vector3i = b_ph.origin
	var ph_pane: Array = b_ph.res.palette.groups.get(&"pane", [])
	var ph_lead: Array = b_ph.res.palette.groups.get(&"lead", [])
	var ph_buried := 0
	for y in range(ph_orig.y + 7, ph_orig.y + 48):
		for z in range(ph_orig.z + 18, ph_orig.z + 67):
			for x in range(ph_orig.x + 91, ph_orig.x + 104):
				var vid: int = ph_vol.get_voxel(x, y, z)
				if vid in ph_pane or vid in ph_lead:
					ph_buried += 1
	var b_cl := _build_isolated(&"cult_lodge", 3202)
	var cl_vol: VoxelVolume = b_cl.vol
	var cl_orig: Vector3i = b_cl.origin
	var cl_pane: Array = b_cl.res.palette.groups.get(&"pane", [])
	var cl_lead: Array = b_cl.res.palette.groups.get(&"lead", [])
	var cl_bisect := 0
	for y in range(cl_orig.y + 7, cl_orig.y + 45):
		for z in range(cl_orig.z + 68, cl_orig.z + 72):
			for x: int in [cl_orig.x + 22, cl_orig.x + 23, cl_orig.x + 101, cl_orig.x + 102]:
				var vid: int = cl_vol.get_voxel(x, y, z)
				if vid in cl_pane or vid in cl_lead:
					cl_bisect += 1
	var arch_clear_ok := ph_buried == 0 and cl_bisect == 0
	_check(arch_clear_ok, "S3: Zero buried chimney windows (plague_house) & bisected partition windows (cult_lodge)", "plague_buried=%d cult_bisected=%d" % [ph_buried, cl_bisect])

	# Negative Control S3a: Synthetic floating voxel caught!
	var vneg := VoxelVolume.new()
	vneg.create(Vector3i(64, 64, 64))
	pal.apply_to(vneg)
	vneg.fill_box(Vector3i(0, 0, 0), Vector3i(63, 15, 63), pal.groups[&"dirt"][0])
	M5Ops.stocks(vneg, pal, Vector3i(32, 16, 32), {materials = prof.materials})
	vneg.set_voxel(32, 46, 32, pal.groups[&"stone"][0])
	var fneg := _check_floating(vneg, solid, 0, 64, 0, 64, 0, 64, 15)
	_check(fneg.floating == 1, "S3 NegControl: synthetic floating voxel caught", "floating=%d" % fneg.floating)
	_report.controls["floating_voxel"] = {detected = fneg.floating == 1, floating = fneg.floating}

	# Negative Control S3b: Outside-lot voxel caught!
	var b_ct := _build_isolated(&"lockup", 3099)
	b_ct.vol.set_voxel(b_ct.origin.x - 2, b_ct.origin.y + 4, b_ct.origin.z + 10, b_ct.res.palette.groups[&"stone"][0])
	var c_neg := _check_containment(b_ct.vol, b_ct.origin, b_ct.res.lot_size)
	_check(c_neg.outside == 1, "S3 NegControl: lot overflow voxel caught", "outside=%d" % c_neg.outside)
	_report.controls["lot_overflow"] = {detected = c_neg.outside == 1, outside = c_neg.outside}

	_report.gates["S3_geometry_containment"] = {ok = ops_ok and structs_ok and small_out == 0 and dirty_ok and cloth_bad == 0 and arch_clear_ok, four_way_builds = total_builds}


# ===================================================================== Gate S4: Gore Isolation (off vs low vs full)

func _diff_volumes_against_anchors(va: VoxelVolume, vb: VoxelVolume, anchors: Array) -> Dictionary:
	var sz := va.get_size()
	var da := va.get_data()
	var db := vb.get_data()
	var sx := sz.x
	var szz := sz.z
	var inside := 0
	var outside := 0
	var out_sample: Array = []
	for y in sz.y:
		var yb := y * szz
		for z in sz.z:
			var row := sx * (z + yb)
			for x in sx:
				var i := x + row
				if da[i] != db[i]:
					var in_a := false
					for a: Dictionary in anchors:
						var mn: Vector3i = a.min_p
						var mx: Vector3i = a.max_p
						if x >= mn.x and x <= mx.x and y >= mn.y and y <= mx.y and z >= mn.z and z <= mx.z:
							in_a = true
							break
					if in_a:
						inside += 1
					else:
						outside += 1
						if out_sample.size() < 6:
							out_sample.append(Vector3i(x, y, z))
	return {inside = inside, outside = outside, sample = out_sample}


func _count_group_voxels(vol: VoxelVolume, pal: VoxelPalette, gname: StringName) -> int:
	var ids: Array = pal.groups.get(gname, [])
	if ids.is_empty():
		return 0
	var lut := PackedByteArray()
	lut.resize(256)
	lut.fill(0)
	for id: int in ids:
		lut[id] = 1
	var cnt := 0
	for b in vol.get_data():
		if lut[b] == 1:
			cnt += 1
	return cnt


func _gate_s4_gore_isolation() -> void:
	print("\n[Gate S4] Gore Isolation (off vs low vs full) — Diffs Strictly Inside dark_anchors, 0 Outside")
	var all_ok := true

	# 1. All 10 dark/lair types: 3 distinct gore states, 0 diffs outside dark_anchors, strict palette rules, walkable & 0 floaters!
	for i in M5StructureBuilder.DARK_TYPES.size():
		var stype := M5StructureBuilder.DARK_TYPES[i]
		var bo := _build_isolated(stype, 4000 + i * 23, &"temperate_meadow", &"", {gore_level = &"off"})
		var bl := _build_isolated(stype, 4000 + i * 23, &"temperate_meadow", &"", {gore_level = &"low"})
		var bf := _build_isolated(stype, 4000 + i * 23, &"temperate_meadow", &"", {gore_level = &"full"})

		var anchors: Array = bf.res.dark_anchors
		var d_ol := _diff_volumes_against_anchors(bo.vol, bl.vol, anchors)
		var d_lf := _diff_volumes_against_anchors(bl.vol, bf.vol, anchors)
		var d_of := _diff_volumes_against_anchors(bo.vol, bf.vol, anchors)

		var off_stain := _count_group_voxels(bo.vol, bo.res.palette, &"stain")
		var off_gore := _count_group_voxels(bo.vol, bo.res.palette, &"gore")
		var low_gore := _count_group_voxels(bl.vol, bl.res.palette, &"gore")
		var full_gore := _count_group_voxels(bf.vol, bf.res.palette, &"gore")

		var solid_f := _solid_table(bf.res.palette)
		var fl_o := _check_floating(bo.vol, solid_f, bo.origin.x, bo.origin.x + bo.res.lot_size.x,
				bo.origin.y - M5StructureBuilder.GROUND_PAD_DEPTH, bo.origin.y + bo.res.lot_size.y,
				bo.origin.z, bo.origin.z + bo.res.lot_size.z, bo.origin.y - 1)
		var fl_f := _check_floating(bf.vol, solid_f, bf.origin.x, bf.origin.x + bf.res.lot_size.x,
				bf.origin.y - M5StructureBuilder.GROUND_PAD_DEPTH, bf.origin.y + bf.res.lot_size.y,
				bf.origin.z, bf.origin.z + bf.res.lot_size.z, bf.origin.y - 1)
		var w_f := _audit_walkability(bf.vol, bf.res, bf.res.palette)

		var distinct_3: bool = bo.res.hash != bl.res.hash and bl.res.hash != bf.res.hash and bo.res.hash != bf.res.hash
		var zero_outside: bool = d_ol.outside == 0 and d_lf.outside == 0 and d_of.outside == 0
		var inside_pos: bool = d_ol.inside > 0 and d_lf.inside > 0 and d_of.inside > 0
		var palette_rules := off_stain == 0 and off_gore == 0 and low_gore == 0 and full_gore > 0
		var ok: bool = not anchors.is_empty() and distinct_3 and zero_outside and inside_pos and palette_rules and fl_o.floating == 0 and fl_f.floating == 0 and w_f.ok
		all_ok = all_ok and ok
		_report.gore[String(stype)] = {
			anchors = anchors.size(),
			in_ol = d_ol.inside, in_lf = d_lf.inside, out_total = d_ol.outside + d_lf.outside + d_of.outside,
			off_stain = off_stain, off_gore = off_gore, low_gore = low_gore, full_gore = full_gore,
			float_off = fl_o.floating, float_full = fl_f.floating, walk_full = w_f.ok,
		}
		_check(ok, "S4 Gore %-15s" % stype, "anchors=%d in(ol/lf)=%d/%d out=0 gore(o/l/f)=%d/%d/%d float=%d/%d walk=%s" % [
			anchors.size(), d_ol.inside, d_lf.inside, off_gore, low_gore, full_gore, fl_o.floating, fl_f.floating, w_f.ok])

	# 2. All 5 non-dark structures: 0 diffs across off/low/full (gore never touches non-dark structures!)
	var nondark_ok := true
	for stype: StringName in M5StructureBuilder.ALL_TYPES:
		if stype in M5StructureBuilder.DARK_TYPES:
			continue
		var bo := _build_isolated(stype, 4500, &"temperate_meadow", &"", {gore_level = &"off"})
		var bf := _build_isolated(stype, 4500, &"temperate_meadow", &"", {gore_level = &"full"})
		var ok: bool = bo.res.dark_anchors.is_empty() and bo.res.hash == bf.res.hash
		nondark_ok = nondark_ok and ok
	_check(nondark_ok, "S4: All 5 non-dark structures immutable under gore_level (off == full)", "ok=%s" % nondark_ok)

	# 3. Gore palette group never sways or glows (STYLE §7.2!)
	var prof := M5StructureBuilder.m5_profile(&"temperate_meadow")
	var entries: Array = prof.palette.get("_entries")
	var gore_clean := true
	for g: StringName in [&"gore", &"stain"]:
		for id: int in prof.palette.groups.get(g, []):
			if float(entries[id][1]) > 0.0 or bool(entries[id][2]):
				gore_clean = false
	_check(gore_clean, "S4: gore/stain groups never sway or glow (STYLE §7.2)", "ok=%s" % gore_clean)

	# 4. 4-Way rotated gore isolation check (verifies dark_anchors transform accurately across all 4 cardinal facings!)
	var rot_gore_out := 0
	var rot_gore_cases := 0
	for stype: StringName in [&"gallows", &"gibbet", &"cult_lodge"]:
		for fac: Vector3i in [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]:
			rot_gore_cases += 1
			var bo := _build_isolated(stype, 4600, &"temperate_meadow", &"", {facing = fac, gore_level = &"off"})
			var bf := _build_isolated(stype, 4600, &"temperate_meadow", &"", {facing = fac, gore_level = &"full"})
			var dr := _diff_volumes_against_anchors(bo.vol, bf.vol, bf.res.dark_anchors)
			if dr.outside > 0 or dr.inside == 0:
				rot_gore_out += maxi(1, dr.outside)
	var rot_gore_ok := rot_gore_out == 0
	_check(rot_gore_ok, "S4: 4-way rotated gore isolation across 3 dark types x 4 facings", "cases=%d/12 out=%d" % [rot_gore_cases, rot_gore_out])

	# Negative Control S4: Inject 1 synthetic gore voxel OUTSIDE dark_anchors -> MUST FAIL isolation!
	var b_nc_o := _build_isolated(&"gallows", 4999, &"temperate_meadow", &"", {gore_level = &"off"})
	var b_nc_f := _build_isolated(&"gallows", 4999, &"temperate_meadow", &"", {gore_level = &"full"})
	b_nc_f.vol.set_voxel(b_nc_f.origin.x + 8, b_nc_f.origin.y - 1, b_nc_f.origin.z + 8, b_nc_f.res.palette.groups[&"gore"][0])
	var d_neg := _diff_volumes_against_anchors(b_nc_o.vol, b_nc_f.vol, b_nc_f.res.dark_anchors)
	_check(d_neg.outside == 1, "S4 NegControl: leaked gore voxel outside dark_anchors caught", "outside=%d" % d_neg.outside)
	_report.controls["gore_leak"] = {detected = d_neg.outside == 1, outside = d_neg.outside}

	_report.gates["S4_gore_isolation"] = {ok = all_ok and nondark_ok and gore_clean and rot_gore_ok}


# ===================================================================== Gate S5: Live Physics Collision & Walkthrough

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
	var bot_y := float(origin.y - M5StructureBuilder.GROUND_PAD_DEPTH - 8) * VOX

	for z in range(origin.z + 2, origin.z + lot.z - 2, 4):
		for x in range(origin.x + 2, origin.x + lot.x - 2, 4):
			cols_tested += 1
			var from := Vector3((x + 0.5) * VOX, top_y, (z + 0.5) * VOX)
			var to := Vector3((x + 0.5) * VOX, bot_y, (z + 0.5) * VOX)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty():
				missing_cols += 1

	# Drop sweep on doorway & EVERY exported room slot
	var drop_pts: Array[Vector3i] = [res.door_world_pos]
	for sk in res.room_slots:
		for s: Dictionary in res.room_slots[sk]:
			drop_pts.append(s.pos)

	var falls := 0
	var drops_tested := 0
	var drop_errors := 0
	var notes: Array[String] = []
	var kill_y := float(origin.y - M5StructureBuilder.GROUND_PAD_DEPTH - 1) * VOX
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
				notes.append("fall[%d]@%s" % [pi, str(pt)])
				break
		if not fell and enable_collision:
			var final_y := actor.global_position.y / VOX
			if absf(final_y - float(pt.y)) > 1.45:
				drop_errors += 1
				notes.append("elev[%d]@%s->%.2f(exp=%d)" % [pi, str(pt), final_y, pt.y])

	# Doorway / Gate / Cell Corridor / Dungeon Entrance Threshold Walkthrough!
	var walk_arrived := false
	var start_z: int = clampi(int(res.door_world_pos.z) + (32 if res.type in [&"palisade", &"earthwork"] else 16), origin.z + 4, origin.z + lot.z - 5)
	var target_z: int = int(res.door_world_pos.z) - 8
	var max_frames := 85
	if res.type == &"palisade":
		start_z = res.anchors.gate_south.z
		target_z = res.anchors.gate_north.z
		max_frames = 160
	elif res.type == &"lockup":
		# Walk straight through outer door -> guard vestibule -> iron cell corridor -> inside gaol_cell!
		target_z = res.anchors.cell_center.z
		max_frames = 140
	elif res.type == &"crypt":
		# Walk straight from approach -> mausoleum doorway -> down steps to dungeon entrance threshold!
		target_z = res.anchors.dungeon_portal.z + 2
		max_frames = 180
	elif res.type == &"barrow":
		# Walk straight from approach -> megalithic passage portal -> inner barrow dungeon threshold!
		target_z = res.anchors.dungeon_portal.z + 2
		max_frames = 180
	elif res.type == &"gallows":
		# Walk straight up front timber steps onto the gallows platform!
		start_z = res.door_world_pos.z + 6
		target_z = res.door_world_pos.z - 16
		max_frames = 90

	actor.global_position = Vector3((res.door_world_pos.x + 0.5) * VOX, (origin.y + 0.5) * VOX, float(start_z) * VOX)
	actor.velocity = Vector3.ZERO
	for _s in 6:
		actor.velocity.y -= 18.0 * (1.0 / 60.0)
		actor.move_and_slide()
		await physics_frame
	for f in max_frames:
		_rig_step_move(actor, Vector3(0.0, 0.0, -3.0), 1.0 / 60.0)
		await physics_frame
		if actor.global_position.y < float(origin.y - 10) * VOX:
			falls += 1
			notes.append("walk_fall@f=%d" % f)
			break
		if actor.global_position.z <= float(target_z) * VOX:
			walk_arrived = true
			break
	if not walk_arrived and enable_collision:
		notes.append("walk_stalled@z=%.1f(tgt=%d)" % [actor.global_position.z / VOX, target_z])

	# Stair UP & DOWN sweep across all 5 lateral offsets [-3.5, -2.0, 0.0, +2.0, +3.5]!
	var stair_passes := 0
	var stair_fails := 0
	var stair_mantles := 0
	if enable_collision:
		for sl: Dictionary in res.stair_links:
			var sfoot: Vector3i = sl.foot
			var stop: Vector3i = sl.top
			var dir_x := float((sl.dir as Vector3i).x)
			var sw_w := float(int(sl.width))
			var z_ctr := float((sl.well as Rect2i).position.y) + sw_w * 0.5
			for off_z: float in [-3.5, -2.0, 0.0, 2.0, 3.5]:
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


func _gate_s5_live_physics_walkthrough() -> void:
	print("\n[Gate S5] Live Physics Collision, Slot Drops, Door/Gate/Cell/Dungeon Walkthrough & Stair Sweeps")
	var all_ok := true
	for i in M5StructureBuilder.ALL_TYPES.size():
		var stype := M5StructureBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 5000 + i * 7, &"temperate_meadow")
		var sw := await _physics_sweep_structure(b.vol, b.res, true)
		var ok: bool = sw.missing_cols == 0 and sw.falls == 0 and sw.drop_errors == 0 and sw.walk_arrived and sw.stair_fails == 0
		all_ok = all_ok and ok
		_report.physics[String(stype)] = sw
		_check(ok, "S5 Phys %-16s" % stype, "cov=%d/%d drops=%d(err=%d) arrived=%s stairs=%d/%d(m=%d) falls=%d%s" % [
			sw.cols_tested - sw.missing_cols, sw.cols_tested, sw.drops_tested, sw.drop_errors, sw.walk_arrived,
			sw.stair_passes, sw.stair_passes + sw.stair_fails, sw.stair_mantles, sw.falls,
			(" " + str(sw.notes)) if not sw.notes.is_empty() else ""])

	# Negative Control S5: Omitting collision MUST fail coverage & drop sweep!
	var b_nc := _build_isolated(&"watchtower", 5000, &"temperate_meadow")
	var sw_nc := await _physics_sweep_structure(b_nc.vol, b_nc.res, false)
	var neg_ok: bool = sw_nc.missing_cols > 0 and sw_nc.falls > 0
	_check(neg_ok, "S5 NegControl: omitting collision fails coverage & falls", "miss=%d falls=%d" % [sw_nc.missing_cols, sw_nc.falls])
	_report.controls["no_collision"] = {detected = neg_ok, missing_cols = sw_nc.missing_cols, falls = sw_nc.falls}
	_report.gates["S5_physics_walkthrough"] = {ok = all_ok}


# ===================================================================== Gate S6: Biomes, Palette Cap, Chronicle & Static Lint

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


func _gate_s6_biomes_chronicle_and_lint() -> void:
	print("\n[Gate S6] Biome Differentiation (6 Biomes), Palette <= 225/255, Chronicle SiteDescriptor & Static Lint")
	var biome_hashes := {}
	var biome_mats := {}
	var biomes_ok := true

	for biome: StringName in M4BiomeData.M4_BIOMES:
		var prof := M5StructureBuilder.m5_profile(biome)
		var n_entries: int = (prof.palette.get("_entries") as Array).size()
		var bw := _build_isolated(&"watchtower", 6001, biome)
		var w := _audit_walkability(bw.vol, bw.res, bw.res.palette)
		var msig := "%s|%s|%s|%s|%s" % [prof.wall_mode, prof.roof_style, prof.materials.timber, prof.materials.plaster, prof.materials.roof]
		biome_hashes[bw.res.hash] = true
		biome_mats[msig] = true
		_digest_ctx.update(("bm|%s|%s|%d\n" % [biome, bw.res.hash, n_entries]).to_utf8_buffer())
		var ok: bool = n_entries <= 225 and bool(w.ok) and not (prof.biome_json as Dictionary).is_empty()
		biomes_ok = biomes_ok and ok
		_report.biomes[String(biome)] = {culture = String(prof.culture), palette_entries = n_entries, mat_sig = msig, hash = String(bw.res.hash).substr(0, 12), walk = w.ok}
		_check(ok, "S6 Biome %-18s" % biome, "pal=%d/255 (<=225) walk=%s mat=%s" % [n_entries, w.ok, msig])

	_check(biome_hashes.size() == M4BiomeData.M4_BIOMES.size(), "S6: All 6/6 biomes produce pairwise distinct watchtower hashes", "unique=%d/6" % biome_hashes.size())
	_check(biome_mats.size() == M4BiomeData.M4_BIOMES.size(), "S6: All 6/6 biomes have distinct material signatures", "unique=%d/6" % biome_mats.size())

	# Multi-biome shared VoxelVolume safety across ALL 6/6 biomes in both canonical & alternate orders (< 255, 0 dropped groups)!
	var shared_vol := VoxelVolume.new()
	shared_vol.create(Vector3i(760, 160, 140))
	var bc_id := -1
	var bc_col_before := Color.BLACK
	var missing_6 := 0
	for bi in M4BiomeData.M4_BIOMES.size():
		var bm := M4BiomeData.M4_BIOMES[bi]
		var _bm_res := M5StructureBuilder.build(M5StructureBuilder.plan_for({type = &"watchtower", seed = 71 + bi}, {biome = bm}), shared_vol, Vector3i(4 + bi * 122, 16, 8))
		var act: VoxelPalette = shared_vol.get_meta(&"m4_palette")
		if bi == 0:
			bc_id = act.groups[&"buttercup"][0]
			bc_col_before = act.color_of(bc_id)
		var bprof := M5StructureBuilder.m5_profile(bm)
		for gn: StringName in bprof.palette.groups:
			if gn == &"dwater":
				if bi > 0 and not act.groups.has(StringName("dwater_" + String(bm))):
					missing_6 += 1
			elif not act.groups.has(gn):
				missing_6 += 1
	var pal_after: VoxelPalette = shared_vol.get_meta(&"m4_palette")
	var bc_col_after: Color = pal_after.color_of(bc_id)
	var fl_id: int = pal_after.groups[&"flowstone"][0]
	var shared_n: int = (pal_after.get("_entries") as Array).size()

	# Alternate order (mixed_forest first -> temperate_meadow last) must also stay < 255 with 0 dropped groups!
	var shared_alt := VoxelVolume.new()
	shared_alt.create(Vector3i(760, 160, 140))
	var alt_order: Array[StringName] = [&"mixed_forest", &"lakeland", &"deepwood", &"pine_upland", &"underdeep", &"temperate_meadow"]
	for bi in alt_order.size():
		var bm: StringName = alt_order[bi]
		M5StructureBuilder.build(M5StructureBuilder.plan_for({type = &"watchtower", seed = 81 + bi}, {biome = bm}), shared_alt, Vector3i(4 + bi * 122, 16, 8))
		var act_a: VoxelPalette = shared_alt.get_meta(&"m4_palette")
		var bprof_a := M5StructureBuilder.m5_profile(bm)
		for gn: StringName in bprof_a.palette.groups:
			if gn == &"dwater":
				if bi > 0 and not act_a.groups.has(StringName("dwater_" + String(bm))):
					missing_6 += 1
			elif not act_a.groups.has(gn):
				missing_6 += 1
	var alt_n: int = ((shared_alt.get_meta(&"m4_palette") as VoxelPalette).get("_entries") as Array).size()
	var multi_ok: bool = bc_col_before.is_equal_approx(bc_col_after) and fl_id != bc_id and shared_n < 255 and alt_n < 255 and missing_6 == 0
	_check(multi_ok, "S6: Multi-biome shared VoxelVolume (ALL 6/6 biomes, 2 orders) preserves palette IDs", "canon=%d/255 alt=%d/255 (<255) missing=%d buttercup=%d flowstone=%d" % [shared_n, alt_n, missing_6, bc_id, fl_id])

	# M4 + M5 coexistence on the SAME shared VoxelVolume (M4 granary + M5 gallows full gore, zero ID clobbering!)
	var coex_vol := VoxelVolume.new()
	coex_vol.create(Vector3i(260, 176, 140))
	M4StructureBuilder.build(M4StructureBuilder.plan_for({type = &"granary", seed = 101}, {biome = &"temperate_meadow"}), coex_vol, Vector3i(8, 16, 8))
	var pal_m4_first: VoxelPalette = coex_vol.get_meta(&"m4_palette")
	var m4_bc_id: int = pal_m4_first.groups[&"buttercup"][0]
	var m4_bc_col: Color = pal_m4_first.color_of(m4_bc_id)
	var m5_coex_res := M5StructureBuilder.build(M5StructureBuilder.plan_for({type = &"gallows", seed = 202, gore_level = &"full"}, {biome = &"temperate_meadow"}), coex_vol, Vector3i(132, 16, 8))
	var pal_coex: VoxelPalette = coex_vol.get_meta(&"m4_palette")
	var coex_n: int = (pal_coex.get("_entries") as Array).size()
	var coex_ok: bool = m4_bc_col.is_equal_approx(pal_coex.color_of(m4_bc_id)) and pal_coex.groups.has(&"gore") and pal_coex.groups.has(&"cstone") and coex_n < 255 and not String(m5_coex_res.hash).is_empty()
	_check(coex_ok, "S6: M4 + M5 coexistence on shared VoxelVolume preserves M4 IDs & appends M5 dark groups", "entries=%d/255" % coex_n)

	# Chronicle SiteDescriptor int-culture compatibility (0..10 + culture_map) & cache immutability!
	var p_chr_a := M5StructureBuilder.plan_for({id = 11, type = &"crypt", plan_seed = 987654, lot = [0, 0, 8, 8], condition = 75, gore = &"full"},
			{biome = &"temperate_meadow", culture = 0, facing = Vector3i(1, 0, 0)})
	var p_chr_b := M5StructureBuilder.plan_for({id = 11, type = &"crypt", plan_seed = 123456, lot = [0, 0, 8, 8], condition = 75, gore = &"off"},
			{biome = &"temperate_meadow", culture = 0, facing = Vector3i(1, 0, 0)})
	var int_cul_ok := true
	for cid in range(0, 11):
		var pc := M5StructureBuilder.plan_for({type = &"crypt", seed = 77}, {biome = &"temperate_meadow", culture = cid})
		if pc.culture != &"hearthfolk":
			int_cul_ok = false
	var p_cmap := M5StructureBuilder.plan_for({type = &"crypt", seed = 77}, {biome = &"temperate_meadow", culture = 3, culture_map = {3: &"fjordfolk"}})
	var chr_ok: bool = p_chr_a.culture == &"hearthfolk" and p_chr_a.seed == 987654 and p_chr_b.seed == 123456 and p_chr_a.facing == Vector3i(1, 0, 0) and p_chr_a.gore_level == &"full" and p_chr_b.gore_level == &"off" and int_cul_ok and p_cmap.culture == &"fjordfolk"
	_check(chr_ok, "S6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level)", "culture=%s mapped=%s seed=%d gore=%s" % [p_chr_a.culture, p_cmap.culture, p_chr_a.seed, p_chr_a.gore_level])

	# Adversarial Edge-Case Resilience: null VoxelVolume, non-numeric JSON fields, extreme seeds, degenerate lot_size!
	var adv_ok := true
	var r_null_vol := M5StructureBuilder.build(p_chr_a, null, Vector3i.ZERO)
	var r_null_op := M5Ops.place(&"gallows", null, M4BiomeData.profile(&"temperate_meadow").palette, Vector3i.ZERO)
	var r_null_bind := M4BiomeData.bind_palette_to_volume(null, M4BiomeData.profile(&"temperate_meadow"))
	if not r_null_vol.is_empty() or not r_null_op.is_empty() or not r_null_bind.has("palette"):
		adv_ok = false
	var p_bad := M5StructureBuilder.plan_for(
		{type = &"nonexistent", seed = null, plan_seed = [1, 2], id = null, condition = "broken", storeys = "two",
		 wealth = "kingly", gore_level = {}, facing = "north", lot_size = [0, 0]},
		{biome = &"mars", culture = {}, culture_map = null, wealth_tier = null}
	)
	if p_bad.type != &"watchtower" or p_bad.biome != &"temperate_meadow" or p_bad.facing != Vector3i(0, 0, 1) or p_bad.gore_level != &"low":
		adv_ok = false
	var p_arr16 := M5StructureBuilder.plan_for({type = &"watchtower", seed = -999999999, lot_size = [16, 16]}, {biome = &"temperate_meadow"})
	var v_adv := VoxelVolume.new()
	v_adv.create(Vector3i(160, 180, 160))
	var r_arr16 := M5StructureBuilder.build(p_arr16, v_adv, Vector3i(16, 16, 16))
	var r_empty := M5StructureBuilder.build({}, v_adv, Vector3i(16, 16, 16))
	var p_zero := M5StructureBuilder.plan_for({type = &"gallows", seed = 9223372036854775807, gore_level = &"full"}, {biome = &"temperate_meadow"})
	p_zero.lot_size = Vector3i(0, 0, 0)
	var r_zero := M5StructureBuilder.build(p_zero, v_adv, Vector3i(16, 16, 16))
	if r_arr16.lot_size != Vector3i(16, 140, 16) or r_empty.is_empty() or r_zero.lot_size.x <= 0 or String(r_zero.hash).is_empty():
		adv_ok = false
	_check(adv_ok, "S6: Adversarial edge cases (null volume, bad JSON fields, extreme seeds, degenerate lot_size)", "ok=%s" % adv_ok)

	var p_mut := M4BiomeData.profile(&"temperate_meadow")
	p_mut.materials.timber = &"bogus_mutated"
	var p_fresh := M4BiomeData.profile(&"temperate_meadow")
	_check(p_fresh.materials.timber == &"oak", "S6: M4BiomeData static cache isolated from caller mutation", "fresh_timber=%s" % p_fresh.materials.timber)

	# Static lint: 0 player singletons, 0 unseeded RNG, 0 var_to_bytes across all M5 structure scripts!
	var files: Array[String] = [
		ProjectSettings.globalize_path("res://world/structures/m5_ops.gd"),
		ProjectSettings.globalize_path("res://world/structures/m5_dark_builders.gd"),
		ProjectSettings.globalize_path("res://world/structures/m5_structure_builder.gd"),
	]
	var rng_re := RegEx.new()
	rng_re.compile("\\b(randf|randi|randf_range|randi_range|randomize|randfn|RandomNumberGenerator)\\b")
	var forbidden := ["Player.", "/root/Player", "get_player(", "get_first_node_in_group", "var_to_bytes", "store_var"]
	var hits: Array[String] = []
	for fp: String in files:
		var txt := FileAccess.get_file_as_string(fp)
		var lines := txt.split("\n")
		for idx in lines.size():
			var ln := lines[idx].split("#")[0].strip_edges()
			if ln == "":
				continue
			if rng_re.search(ln) != null:
				hits.append("%s:%d unseeded RNG" % [fp.get_file(), idx + 1])
			for pat: String in forbidden:
				if ln.find(pat) >= 0:
					hits.append("%s:%d matched '%s'" % [fp.get_file(), idx + 1, pat])
	_check(hits.is_empty(), "S6 Static Lint: 0 singletons, 0 unseeded RNG & 0 var_to_bytes across %d M5 structure scripts" % files.size(), "0 hits" if hits.is_empty() else "; ".join(hits))
	_report.gates["S6_biomes_chronicle_lint"] = {ok = biomes_ok and biome_hashes.size() == 6 and multi_ok and coex_ok and chr_ok and adv_ok and hits.is_empty(), files_scanned = files.size(), hits = hits}
