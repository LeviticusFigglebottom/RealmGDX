extends SceneTree
## Integrated Headless Gate Suite + Negative Controls for M7 Civic & Seat Structures
## (16 structure types, 18 M7Ops, 6 biomes, execution_scaffold gore isolation, M4+M5+M7 coexistence).
##
## Run twice for bit-identical determinism verification (Windows PowerShell 5.1):
##   godot --headless --fixed-fps 60 --path game --script res://world/structures/tests/test_m7_structures_integrated.gd

const VOX := 1.0 / 16.0
const CAP_H := 26
const CAP_R := 4.5
const STEP_MAX := 4
const MARGIN := 12
const PAD_Y := 16

var _offs: Array[Vector2i] = []
var _passed := 0
var _failed := 0
var _digest_ctx: HashingContext = null


func _initialize() -> void:
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			if dx * dx + dz * dz <= 20:
				_offs.append(Vector2i(dx, dz))
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	_digest_ctx = HashingContext.new()
	_digest_ctx.start(HashingContext.HASH_SHA256)
	var t0 := Time.get_ticks_msec()
	print("=== INTEGRATED M7 CIVIC & SEAT STRUCTURES SUITE (16 TYPES, 18 OPS, 6 BIOMES) ===")

	_gate_m1_data_contract_and_determinism()
	_gate_m2_walkability_headroom_and_slots()
	_gate_m3_geometry_ops_and_4way_containment()
	_gate_m4_gore_isolation()
	await _gate_m5_physics_collision_and_walkthrough()
	_gate_m6_biomes_coexistence_chronicle_and_lint()

	var elapsed := Time.get_ticks_msec() - t0
	var digest_hex := _digest_ctx.finish().hex_encode()
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("=== M7 STRUCTURES INTEGRATED SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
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
	var plan := M7StructureBuilder.plan_for(bdict, cdict)
	var box := _make_volume_for(plan)
	var res := M7StructureBuilder.build(plan, box.vol, box.origin)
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
	var y_lo := origin.y - M7StructureBuilder.GROUND_PAD_DEPTH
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
	var max_y := origin.y + 92
	var cw := _CapsuleWalk.new(vol, solid, Vector3i(origin.x + 1, origin.y - 4, origin.z + 1), Vector3i(origin.x + lot.x - 1, max_y, origin.z + lot.z - 1), _offs)

	var dpos: Vector3i = res.door_world_pos
	var dfac: Vector3i = res.door_facing
	var approach_dist := 16 if res.type == &"fortified_manor" else 18
	var approach := Vector3i(
		clampi(dpos.x + dfac.x * approach_dist, origin.x + 4, origin.x + lot.x - 5),
		origin.y,
		clampi(dpos.z + dfac.z * approach_dist, origin.z + 4, origin.z + lot.z - 5))
	var reach := cw.flood(approach)

	var violations: Array[String] = []
	var floor_stats := {}
	var min_headroom := 999

	# Verify D1 doorway clear opening (>= 12 wide x >= 32 tall) at door_world_pos
	var along := Vector3i(dfac.z, 0, -dfac.x)
	var door_clear_w := 0
	for du in range(-8, 9):
		var p := dpos + along * du
		var col_ok := true
		for dy in range(0, 32):
			if cw.is_solid(p.x, p.y + dy, p.z):
				col_ok = false
				break
		if col_ok:
			door_clear_w += 1
	if door_clear_w < 12:
		violations.append("door_d1_clear_w:%d<12" % door_clear_w)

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
		violations.append("zero_room_slots")
	if min_headroom < 32 and min_headroom < 999:
		violations.append("headroom:%d<32" % min_headroom)

	return {
		ok = violations.is_empty(),
		reached_total = reach.size(),
		floors = floor_stats,
		door_clear_w = door_clear_w,
		slots_ok = slots_ok,
		slots_total = slots_total,
		min_headroom = min_headroom if min_headroom < 999 else 0,
		violations = violations,
	}


# ===================================================================== Gate M1: Data Contract & Determinism

func _gate_m1_data_contract_and_determinism() -> void:
	print("\n[Gate M1] Data Contract (16/16 vs data/structures/_index.json, types/*.json & STRUCTURES.md) & Determinism")
	var idx_data: Variant = DataRoot.load_json("structures/_index.json")
	var index_m7: Array[StringName] = []
	var index_dark: Array[StringName] = []
	if idx_data is Dictionary:
		for entry: Variant in idx_data.get("registry", []):
			if entry is Dictionary and String(entry.get("rollout", "")) == "M7":
				var tid := StringName(String(entry.id))
				index_m7.append(tid)
				if bool(entry.get("dark", false)):
					index_dark.append(tid)
	index_m7.sort()
	index_dark.sort()

	var types_dir := DataRoot.dir().path_join("structures/types")
	var json_m7 := {}
	var da := DirAccess.open(types_dir)
	if da != null:
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if fn.ends_with(".json"):
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(types_dir.path_join(fn)))
				if parsed is Dictionary:
					for t: Variant in parsed.get("types", []):
						if t is Dictionary and String(t.get("rollout", "")) == "M7":
							json_m7[StringName(String(t["id"]))] = t
			fn = da.get_next()
		da.list_dir_end()

	var doc_path := DataRoot.dir().get_base_dir().path_join("docs/STRUCTURES.md")
	var doc_txt := FileAccess.get_file_as_string(doc_path)
	var re_line := RegEx.new()
	re_line.compile("(?m)^- \\*\\*M7\\*\\*[^:]*:(.*)$")
	var lm := re_line.search(doc_txt)
	var docs_m7: Array[StringName] = []
	if lm != null:
		var re_tok := RegEx.new()
		re_tok.compile("`([a-z0-9_]+)`")
		for m: RegExMatch in re_tok.search_all(lm.get_string(1)):
			docs_m7.append(StringName(m.get_string(1)))
	docs_m7.sort()

	var impl_m7 := M7StructureBuilder.ALL_TYPES.duplicate()
	impl_m7.sort()
	var impl_dark := M7StructureBuilder.DARK_TYPES.duplicate()
	impl_dark.sort()

	var meta_match := json_m7.size() == 16
	for t: StringName in M7StructureBuilder.ALL_TYPES:
		if not json_m7.has(t):
			meta_match = false
			continue
		var jd: Dictionary = json_m7[t]
		var md: Dictionary = M7StructureBuilder.TYPE_META[t]
		if StringName(String(jd.get("group", ""))) != md.group \
				or StringName(String(jd.get("role", ""))) != md.role \
				or bool(jd.get("dark", false)) != bool(md.dark) \
				or bool(jd.get("tall", false)) != bool(md.tall):
			meta_match = false

	_check(index_m7.size() == 16 and impl_m7 == index_m7 and docs_m7 == index_m7 and meta_match,
			"M1: Exact 16/16 M7 types match _index.json, types/*.json & STRUCTURES.md §11",
			"index=%d json=%d docs=%d impl=%d meta_ok=%s" % [index_m7.size(), json_m7.size(), docs_m7.size(), impl_m7.size(), meta_match])
	_check(index_dark.size() == 1 and impl_dark == index_dark,
			"M1: Exact dark:true M7 set matches _index.json",
			"dark=%s" % str(impl_dark))

	var unique_hashes := {}
	for i in M7StructureBuilder.ALL_TYPES.size():
		var stype := M7StructureBuilder.ALL_TYPES[i]
		var s := 1000 + i * 29
		var a := _build_isolated(stype, s)
		var b := _build_isolated(stype, s)
		var c := _build_isolated(stype, s + 1)
		var same: bool = a.res.hash == b.res.hash
		var diff: bool = a.res.hash != c.res.hash
		unique_hashes[a.res.hash] = true
		_digest_ctx.update(("m1|%s|%s\n" % [stype, a.res.hash]).to_utf8_buffer())
		_check(same and diff, "M1 Det %-18s" % stype, "same=%s flip_diff=%s hash=%s" % [same, diff, String(a.res.hash).substr(0, 12)])
	_check(unique_hashes.size() == 16, "M1: All 16/16 M7 types produce pairwise distinct hashes", "unique=%d/16" % unique_hashes.size())

	# Wealth, condition & alias checks
	var wp_poor := _build_isolated(&"manor_house", 808, &"temperate_meadow", &"", {wealth = &"poor"})
	var wp_comm := _build_isolated(&"manor_house", 808, &"temperate_meadow", &"", {wealth = &"common"})
	var wp_rich := _build_isolated(&"manor_house", 808, &"temperate_meadow", &"", {wealth = &"wealthy"})
	var wc_worn := _build_isolated(&"manor_house", 808, &"temperate_meadow", &"", {condition = 35})
	var wc_ok: bool = wp_poor.res.hash != wp_comm.res.hash and wp_comm.res.hash != wp_rich.res.hash and wp_poor.res.hash != wp_rich.res.hash and wc_worn.res.hash != wp_comm.res.hash
	_check(wc_ok, "M1: wealth (poor/common/wealthy) & weathered condition (<60) vary builds", "4/4 distinct=%s" % wc_ok)

	var alias_ok := true
	for ak: StringName in M7StructureBuilder.TYPE_ALIASES:
		var canon: StringName = M7StructureBuilder.TYPE_ALIASES[ak]
		var aa := _build_isolated(ak, 505)
		var bb := _build_isolated(canon, 505)
		if aa.res.hash != bb.res.hash or aa.res.type != canon:
			alias_ok = false
	_check(alias_ok, "M1: Type aliases canonicalize identically", "%d aliases" % M7StructureBuilder.TYPE_ALIASES.size())


# ===================================================================== Gate M2: Walkability, Headroom, D1, S3 & Exact Slots

func _gate_m2_walkability_headroom_and_slots() -> void:
	print("\n[Gate M2] Walkability, H1/H4 >= 32, D1 Doorways, S1-S7 Stairs & 100% can_stand_exact Slots (+ 4 Neg Controls)")
	for i in M7StructureBuilder.ALL_TYPES.size():
		var stype := M7StructureBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 2000 + i * 13, &"temperate_meadow")
		var res: Dictionary = b.res
		var w := _audit_walkability(b.vol, res, res.palette)
		var detail := "floors=%s doorW=%d stairs=%d slots=%d/%d head>=%d%s" % [
			str(w.floors), w.door_clear_w, res.stair_links.size(), w.slots_ok, w.slots_total, w.min_headroom,
			(" ERRS=" + str(w.violations)) if not w.ok else ""]
		_check(w.ok, "M2 Walk %-18s" % stype, detail)

	# Negative Control M2a: Lowered ceiling (< 32 vox) MUST FAIL!
	var b_lh := _build_isolated(&"bakery", 2101)
	var lh_slot: Vector3i = b_lh.res.room_slots.work[0].pos
	b_lh.vol.set_voxel(lh_slot.x, lh_slot.y + 28, lh_slot.z, b_lh.res.palette.groups[&"iron"][0])
	var w_lh := _audit_walkability(b_lh.vol, b_lh.res, b_lh.res.palette)
	_check(not w_lh.ok and w_lh.min_headroom == 28, "M2 NegControl: lowered ceiling (<32) caught", "min_headroom=%d" % w_lh.min_headroom)

	# Negative Control M2b: Blocked room slot MUST FAIL can_stand_exact!
	var b_bs := _build_isolated(&"courthouse", 2102)
	var bs_pos: Vector3i = b_bs.res.room_slots.work[0].pos
	b_bs.vol.fill_box(bs_pos, bs_pos + Vector3i(2, 8, 2), b_bs.res.palette.groups[&"oak"][0])
	var w_bs := _audit_walkability(b_bs.vol, b_bs.res, b_bs.res.palette)
	_check(not w_bs.ok, "M2 NegControl: blocked slot caught", str(w_bs.violations.slice(0, 2)))

	# Negative Control M2c: Blocked stair MUST FAIL!
	var b_st := _build_isolated(&"moot_hall", 2103)
	var sl0: Dictionary = b_st.res.stair_links[0]
	var sf: Vector3i = sl0.foot
	for y in range(sf.y, sf.y + 36):
		for z in range(sf.z - 10, sf.z + 11):
			for x in range(sf.x + 2, sf.x + 12):
				b_st.vol.set_voxel(x, y, z, b_st.res.palette.groups[&"stone"][0])
	var w_st := _audit_walkability(b_st.vol, b_st.res, b_st.res.palette)
	_check(not w_st.ok, "M2 NegControl: blocked stair caught", str(w_st.violations.slice(0, 3)))

	# Negative Control M2d: Sealed doorway MUST FAIL!
	var b_dr := _build_isolated(&"bakery", 2104)
	var dp: Vector3i = b_dr.res.door_world_pos
	for y in range(dp.y, dp.y + 34):
		for x in range(dp.x - 10, dp.x + 11):
			b_dr.vol.set_voxel(x, y, dp.z, b_dr.res.palette.groups[&"stone"][0])
	var w_dr := _audit_walkability(b_dr.vol, b_dr.res, b_dr.res.palette)
	_check(not w_dr.ok, "M2 NegControl: blocked doorway caught", str(w_dr.violations.slice(0, 3)))


# ===================================================================== Gate M3: 18 Ops + 16x4 Cardinal Builds, Floaters & Containment

func _gate_m3_geometry_ops_and_4way_containment() -> void:
	print("\n[Gate M3] 18 M7Ops + 16x4=64 Cardinal Builds (0 float, 0 out-of-lot) + Custom Lot + Dirty Clear (+ 2 Neg Controls)")
	var prof := M7BiomeData.profile(&"temperate_meadow")
	var pal: VoxelPalette = prof.palette
	var solid := _solid_table(pal)

	# 1. All 18 M7Ops standalone (+Z and +X: 0 floaters & distinct hashes!)
	for op_name: StringName in M7Ops.OP_NAMES:
		var vol := VoxelVolume.new()
		vol.create(Vector3i(112, 96, 112))
		pal.apply_to(vol)
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(111, 15, 111), pal.groups[&"dirt"][0])
		var rz := M7Ops.place(op_name, vol, pal, Vector3i(56, 16, 56), {facing = Vector3i(0, 0, 1), materials = prof.materials, seed = 42})
		var flz := _check_floating(vol, solid, 0, 112, 0, 96, 0, 112, 15)
		var hz := _hash_volume(vol)

		var volx := VoxelVolume.new()
		volx.create(Vector3i(112, 96, 112))
		pal.apply_to(volx)
		volx.fill_box(Vector3i(0, 0, 0), Vector3i(111, 15, 111), pal.groups[&"dirt"][0])
		var rx := M7Ops.place(op_name, volx, pal, Vector3i(56, 16, 56), {facing = Vector3i(1, 0, 0), materials = prof.materials, seed = 42})
		var flx := _check_floating(volx, solid, 0, 112, 0, 96, 0, 112, 15)
		var hx := _hash_volume(volx)

		var ok: bool = rz.voxels > 20 and rx.voxels > 20 and flz.floating == 0 and flx.floating == 0 and hz != hx
		_digest_ctx.update(("op|%s|%s|%s\n" % [op_name, hz, hx]).to_utf8_buffer())
		_check(ok, "M3 Op  %-18s" % op_name, "vox=%d fl(+Z)=%d fl(+X)=%d rot_diff=%s%s" % [
			rz.voxels, flz.floating, flx.floating, hz != hx, (" sample=" + str(flz.sample)) if flz.floating > 0 else ""])

	# 2. Matte non-swaying, non-glowing heraldic_banner cloth across all 6 biomes (STYLE_RULES §3.4)
	var banner_bad := 0
	for bid: StringName in M7BiomeData.M7_BIOMES:
		var bp := M7BiomeData.profile(bid)
		var bpal: VoxelPalette = bp.palette
		var vb := VoxelVolume.new()
		vb.create(Vector3i(64, 80, 64))
		bpal.apply_to(vb)
		vb.fill_box(Vector3i(0, 0, 0), Vector3i(63, 15, 63), bpal.groups[&"dirt"][0])
		M7Ops.heraldic_banner(vb, bpal, Vector3i(32, 16, 32), {materials = bp.materials})
		var entries: Array = bpal.get("_entries")
		for y in range(28, 41):
			var id := vb.get_voxel(32, 16 + y, 33)
			if id == 0 or float(entries[id][1]) > 0.0 or bool(entries[id][2]):
				banner_bad += 1
	_check(banner_bad == 0, "M3: Matte non-swaying heraldic_banner cloth across 6/6 biomes (STYLE §3.4)", "bad=%d" % banner_bad)

	# 3. All 16 x 4 = 64 cardinal builds (+Z, -Z, +X, -X): 0 floaters, 0 out-of-lot, 4/4 distinct hashes!
	var facings: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]
	for i in M7StructureBuilder.ALL_TYPES.size():
		var stype := M7StructureBuilder.ALL_TYPES[i]
		var hashes := {}
		var s_float := 0
		var s_out := 0
		var fac_ok := true
		var sample_f: Array = []
		for fac: Vector3i in facings:
			var bs := _build_isolated(stype, 3000 + i * 19, &"temperate_meadow", &"", {facing = fac})
			var s_tbl := _solid_table(bs.res.palette)
			var fl := _check_floating(bs.vol, s_tbl, bs.origin.x, bs.origin.x + bs.res.lot_size.x,
					bs.origin.y - M7StructureBuilder.GROUND_PAD_DEPTH, bs.origin.y + bs.res.lot_size.y,
					bs.origin.z, bs.origin.z + bs.res.lot_size.z, bs.origin.y - 1)
			var cont := _check_containment(bs.vol, bs.origin, bs.res.lot_size)
			s_float += fl.floating
			s_out += cont.outside
			if fl.floating > 0 and sample_f.is_empty():
				sample_f = fl.sample
			if bs.res.door_facing != fac:
				fac_ok = false
			hashes[bs.res.hash] = true
			_digest_ctx.update(("m3|%s|%s|%s\n" % [stype, fac, bs.res.hash]).to_utf8_buffer())
		var ok := s_float == 0 and s_out == 0 and fac_ok and hashes.size() == 4
		_check(ok, "M3 4-Way %-16s" % stype, "hashes=%d/4 float=%d out=%d%s" % [
			hashes.size(), s_float, s_out, (" sample=" + str(sample_f)) if s_float > 0 else ""])

	# 4. Custom smaller lot_size (64x80x64) strict containment (0 out-of-lot!)
	var small_out := 0
	for stype: StringName in [&"bakery", &"courthouse", &"stone_keep", &"temple"]:
		var plan := M7StructureBuilder.plan_for({type = stype, seed = 909, lot_size = Vector3i(64, 80, 64)}, {biome = &"temperate_meadow"})
		var vol := VoxelVolume.new()
		vol.create(Vector3i(128, 128, 128))
		var orig := Vector3i(32, 16, 32)
		M7StructureBuilder.build(plan, vol, orig)
		small_out += _check_containment(vol, orig, Vector3i(64, 80, 64)).outside
	_check(small_out == 0, "M3: Custom smaller lot_size (64x80x64) strict containment", "outside=%d" % small_out)

	# 5. Dirty volume clear (pre-filled dirt terrain up to origin.y + 20 cleared & walkable!)
	var dirty_ok := true
	for stype: StringName in [&"bakery", &"courthouse", &"temple", &"stone_keep"]:
		var plan := M7StructureBuilder.plan_for({type = stype, seed = 919}, {biome = &"temperate_meadow"})
		var box := _make_volume_for(plan)
		var p_tmp: VoxelPalette = M7BiomeData.profile(&"temperate_meadow").palette
		p_tmp.apply_to(box.vol)
		box.vol.fill_box(Vector3i(0, 0, 0), Vector3i(box.size.x - 1, box.origin.y + 20, box.size.z - 1), p_tmp.groups[&"dirt"][0])
		var res := M7StructureBuilder.build(plan, box.vol, box.origin)
		var w := _audit_walkability(box.vol, res, res.palette)
		if not w.ok:
			dirty_ok = false
	_check(dirty_ok, "M3: dirty_volume_clear (pre-filled dirt cleared & walkable 4/4)", "ok=%s" % dirty_ok)

	# Negative Control M3a: Synthetic floating voxel MUST FAIL!
	var vneg := VoxelVolume.new()
	vneg.create(Vector3i(64, 64, 64))
	pal.apply_to(vneg)
	vneg.fill_box(Vector3i(0, 0, 0), Vector3i(63, 15, 63), pal.groups[&"dirt"][0])
	M7Ops.brick_oven(vneg, pal, Vector3i(32, 16, 32), {materials = prof.materials})
	vneg.set_voxel(32, 55, 32, pal.groups[&"stone"][0])
	var fneg := _check_floating(vneg, solid, 0, 64, 0, 64, 0, 64, 15)
	_check(fneg.floating == 1, "M3 NegControl: synthetic floating voxel caught", "floating=%d" % fneg.floating)

	# Negative Control M3b: Synthetic lot overflow MUST FAIL!
	var b_ct := _build_isolated(&"toll_house", 3099)
	b_ct.vol.set_voxel(b_ct.origin.x - 3, b_ct.origin.y + 4, b_ct.origin.z + 10, b_ct.res.palette.groups[&"stone"][0])
	var c_neg := _check_containment(b_ct.vol, b_ct.origin, b_ct.res.lot_size)
	_check(c_neg.outside == 1, "M3 NegControl: synthetic lot overflow caught", "outside=%d" % c_neg.outside)


# ===================================================================== Gate M4: execution_scaffold Gore Isolation (off/low/full)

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


func _gate_m4_gore_isolation() -> void:
	print("\n[Gate M4] execution_scaffold Gore Isolation (off / low / full) — Diffs Strictly Inside dark_anchors (+ Neg Control)")
	var bo := _build_isolated(&"execution_scaffold", 4001, &"temperate_meadow", &"", {gore_level = &"off"})
	var bl := _build_isolated(&"execution_scaffold", 4001, &"temperate_meadow", &"", {gore_level = &"low"})
	var bf := _build_isolated(&"execution_scaffold", 4001, &"temperate_meadow", &"", {gore_level = &"full"})

	var anchors: Array = bf.res.dark_anchors
	var d_ol := _diff_volumes_against_anchors(bo.vol, bl.vol, anchors)
	var d_lf := _diff_volumes_against_anchors(bl.vol, bf.vol, anchors)
	var d_of := _diff_volumes_against_anchors(bo.vol, bf.vol, anchors)

	var off_stain := _count_group_voxels(bo.vol, bo.res.palette, &"stain")
	var off_gore := _count_group_voxels(bo.vol, bo.res.palette, &"gore")
	var low_stain := _count_group_voxels(bl.vol, bl.res.palette, &"stain")
	var low_gore := _count_group_voxels(bl.vol, bl.res.palette, &"gore")
	var full_gore := _count_group_voxels(bf.vol, bf.res.palette, &"gore")

	var solid_f := _solid_table(bf.res.palette)
	var fl_o := _check_floating(bo.vol, solid_f, bo.origin.x, bo.origin.x + bo.res.lot_size.x,
			bo.origin.y - M7StructureBuilder.GROUND_PAD_DEPTH, bo.origin.y + bo.res.lot_size.y,
			bo.origin.z, bo.origin.z + bo.res.lot_size.z, bo.origin.y - 1)
	var fl_l := _check_floating(bl.vol, solid_f, bl.origin.x, bl.origin.x + bl.res.lot_size.x,
			bl.origin.y - M7StructureBuilder.GROUND_PAD_DEPTH, bl.origin.y + bl.res.lot_size.y,
			bl.origin.z, bl.origin.z + bl.res.lot_size.z, bl.origin.y - 1)
	var fl_f := _check_floating(bf.vol, solid_f, bf.origin.x, bf.origin.x + bf.res.lot_size.x,
			bf.origin.y - M7StructureBuilder.GROUND_PAD_DEPTH, bf.origin.y + bf.res.lot_size.y,
			bf.origin.z, bf.origin.z + bf.res.lot_size.z, bf.origin.y - 1)
	var w_o := _audit_walkability(bo.vol, bo.res, bo.res.palette)
	var w_f := _audit_walkability(bf.vol, bf.res, bf.res.palette)

	var distinct_3: bool = bo.res.hash != bl.res.hash and bl.res.hash != bf.res.hash and bo.res.hash != bf.res.hash
	var zero_outside: bool = d_ol.outside == 0 and d_lf.outside == 0 and d_of.outside == 0
	var inside_pos: bool = d_ol.inside > 0 and d_lf.inside > 0 and d_of.inside > 0
	var palette_rules := off_stain == 0 and off_gore == 0 and low_stain > 0 and low_gore == 0 and full_gore > 0
	var scaf_ok: bool = anchors.size() >= 2 and distinct_3 and zero_outside and inside_pos and palette_rules \
			and fl_o.floating == 0 and fl_l.floating == 0 and fl_f.floating == 0 and w_o.ok and w_f.ok
	_digest_ctx.update(("m4|%s|%s|%s\n" % [bo.res.hash, bl.res.hash, bf.res.hash]).to_utf8_buffer())
	_check(scaf_ok, "M4 Gore execution_scaffold (off/low/full isolation)",
			"anchors=%d in(ol/lf)=%d/%d out=0 stain(o/l)=%d/%d gore(o/l/f)=%d/%d/%d float=%d/%d/%d walk=%s/%s" % [
				anchors.size(), d_ol.inside, d_lf.inside, off_stain, low_stain, off_gore, low_gore, full_gore,
				fl_o.floating, fl_l.floating, fl_f.floating, w_o.ok, w_f.ok])

	# 4-way rotated execution_scaffold gore isolation across all 4 cardinal facings!
	var rot_out := 0
	for fac: Vector3i in [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]:
		var ro := _build_isolated(&"execution_scaffold", 4100, &"temperate_meadow", &"", {facing = fac, gore_level = &"off"})
		var rf := _build_isolated(&"execution_scaffold", 4100, &"temperate_meadow", &"", {facing = fac, gore_level = &"full"})
		var dr := _diff_volumes_against_anchors(ro.vol, rf.vol, rf.res.dark_anchors)
		if dr.outside > 0 or dr.inside == 0:
			rot_out += maxi(1, dr.outside)
	_check(rot_out == 0, "M4: 4-way rotated execution_scaffold gore isolation (4/4 facings)", "outside=%d" % rot_out)

	# All 15 non-dark M7 types MUST be immutable across off vs full and have 0 dark_anchors!
	var nondark_ok := true
	for stype: StringName in M7StructureBuilder.ALL_TYPES:
		if stype in M7StructureBuilder.DARK_TYPES:
			continue
		var no := _build_isolated(stype, 4500, &"temperate_meadow", &"", {gore_level = &"off"})
		var nf := _build_isolated(stype, 4500, &"temperate_meadow", &"", {gore_level = &"full"})
		if not no.res.dark_anchors.is_empty() or no.res.hash != nf.res.hash:
			nondark_ok = false
	_check(nondark_ok, "M4: All 15 non-dark M7 structures immutable under gore_level (off == full)", "ok=%s" % nondark_ok)

	# gore & stain groups NEVER sway or glow (STYLE_RULES §7.2!)
	var prof := M7BiomeData.profile(&"temperate_meadow")
	var entries: Array = prof.palette.get("_entries")
	var gore_clean := true
	for g: StringName in [&"gore", &"stain", &"seep"]:
		for id: int in prof.palette.groups.get(g, []):
			if float(entries[id][1]) > 0.0 or bool(entries[id][2]):
				gore_clean = false
	_check(gore_clean, "M4: gore/stain/seep groups never sway or glow (STYLE §7.2)", "ok=%s" % gore_clean)

	# Negative Control M4: Inject 1 synthetic gore voxel OUTSIDE dark_anchors -> MUST FAIL isolation!
	var nc_o := _build_isolated(&"execution_scaffold", 4999, &"temperate_meadow", &"", {gore_level = &"off"})
	var nc_f := _build_isolated(&"execution_scaffold", 4999, &"temperate_meadow", &"", {gore_level = &"full"})
	nc_f.vol.set_voxel(nc_f.origin.x + 8, nc_f.origin.y - 1, nc_f.origin.z + 8, nc_f.res.palette.groups[&"gore"][0])
	var d_neg := _diff_volumes_against_anchors(nc_o.vol, nc_f.vol, nc_f.res.dark_anchors)
	_check(d_neg.outside == 1, "M4 NegControl: leaked gore voxel outside dark_anchors caught", "outside=%d" % d_neg.outside)


# ===================================================================== Gate M5: Live Physics Collision & RigActor Stair Sweeps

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
	var bot_y := float(origin.y - M7StructureBuilder.GROUND_PAD_DEPTH - 8) * VOX

	for z in range(origin.z + 2, origin.z + lot.z - 2, 4):
		for x in range(origin.x + 2, origin.x + lot.x - 2, 4):
			cols_tested += 1
			var from := Vector3((x + 0.5) * VOX, top_y, (z + 0.5) * VOX)
			var to := Vector3((x + 0.5) * VOX, bot_y, (z + 0.5) * VOX)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty():
				missing_cols += 1

	var drop_pts: Array[Vector3i] = [res.door_world_pos]
	for sk in res.room_slots:
		for s: Dictionary in res.room_slots[sk]:
			drop_pts.append(s.pos)

	var falls := 0
	var drops_tested := 0
	var drop_errors := 0
	var notes: Array[String] = []
	var kill_y := float(origin.y - M7StructureBuilder.GROUND_PAD_DEPTH - 1) * VOX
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
			if absf(final_y - float(pt.y)) > 1.35:
				drop_errors += 1
				notes.append("elev[%d]@%s->y=%.2f(exp=%d)" % [pi, str(pt), final_y, pt.y])

	# Doorway arrival walk sweep (starts outside along +Z, walks straight through threshold!)
	var walk_arrived := false
	var start_z := float(clampi(res.door_world_pos.z + 18, origin.z + 4, origin.z + lot.z - 5))
	var wstart := Vector3((res.door_world_pos.x + 0.5) * VOX, (origin.y + 0.5) * VOX, start_z * VOX)
	var wtarget_z := float(res.door_world_pos.z - 6) * VOX
	actor.global_position = wstart
	actor.velocity = Vector3.ZERO
	for _s in 6:
		actor.velocity.y -= 18.0 * (1.0 / 60.0)
		actor.move_and_slide()
		await physics_frame
	for f in 90:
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

	# RigActor-faithful stair UP & DOWN sweep across ALL 5 lateral offsets [-3.5..+3.5] (supports +-X & +-Z stairs!)
	var stair_passes := 0
	var stair_fails := 0
	var stair_mantles := 0
	if test_stairs and enable_collision:
		for sl: Dictionary in res.stair_links:
			var sfoot: Vector3i = sl.foot
			var stop: Vector3i = sl.top
			var sdir: Vector3i = sl.dir
			var sw_w := float(int(sl.width))
			var along_x := absi(sdir.x) > 0
			var well: Rect2i = sl.well
			var lat_ctr := (float(well.position.y) + sw_w * 0.5) if along_x else (float(well.position.x) + sw_w * 0.5)
			for off: float in [-3.5, -2.0, 0.0, 2.0, 3.5]:
				var p_up := Vector3((sfoot.x + 0.5) * VOX, (sfoot.y + 0.5) * VOX, (lat_ctr + off) * VOX) if along_x \
						else Vector3((lat_ctr + off) * VOX, (sfoot.y + 0.5) * VOX, (sfoot.z + 0.5) * VOX)
				actor.global_position = p_up
				actor.velocity = Vector3.ZERO
				for _s in 6:
					actor.velocity.y -= 18.0 * (1.0 / 60.0)
					actor.move_and_slide()
					await physics_frame
				var reached_up := false
				var m_up := 0
				var vel_up := Vector3(float(sdir.x) * 2.8, 0.0, float(sdir.z) * 2.8)
				for _f in 120:
					var mr := _rig_step_move(actor, vel_up, 1.0 / 60.0)
					if mr.air_mantle:
						m_up += 1
					await physics_frame
					var past_top := false
					if along_x:
						past_top = (sdir.x > 0 and actor.global_position.x >= float(stop.x - 1) * VOX) or (sdir.x < 0 and actor.global_position.x <= float(stop.x + 1) * VOX)
					else:
						past_top = (sdir.z > 0 and actor.global_position.z >= float(stop.z - 1) * VOX) or (sdir.z < 0 and actor.global_position.z <= float(stop.z + 1) * VOX)
					if past_top and absf(actor.global_position.y / VOX - float(stop.y)) <= 1.5:
						reached_up = true
						break
				stair_mantles += m_up
				if reached_up and m_up == 0:
					stair_passes += 1
				else:
					stair_fails += 1
					notes.append("stair_UP(off=%.1f)@y=%.1f(exp=%d),m=%d" % [off, actor.global_position.y / VOX, stop.y, m_up])

				var p_dn := Vector3((stop.x + 0.5) * VOX, (stop.y + 0.5) * VOX, (lat_ctr + off) * VOX) if along_x \
						else Vector3((lat_ctr + off) * VOX, (stop.y + 0.5) * VOX, (stop.z + 0.5) * VOX)
				actor.global_position = p_dn
				actor.velocity = Vector3.ZERO
				for _s in 6:
					actor.velocity.y -= 18.0 * (1.0 / 60.0)
					actor.move_and_slide()
					await physics_frame
				var reached_dn := false
				var m_dn := 0
				var vel_dn := Vector3(-float(sdir.x) * 2.8, 0.0, -float(sdir.z) * 2.8)
				for _f in 120:
					var mr := _rig_step_move(actor, vel_dn, 1.0 / 60.0)
					if mr.air_mantle:
						m_dn += 1
					await physics_frame
					var past_foot := false
					if along_x:
						past_foot = (sdir.x > 0 and actor.global_position.x <= float(sfoot.x + 1) * VOX) or (sdir.x < 0 and actor.global_position.x >= float(sfoot.x - 1) * VOX)
					else:
						past_foot = (sdir.z > 0 and actor.global_position.z <= float(sfoot.z + 1) * VOX) or (sdir.z < 0 and actor.global_position.z >= float(sfoot.z - 1) * VOX)
					if past_foot and absf(actor.global_position.y / VOX - float(sfoot.y)) <= 1.5:
						reached_dn = true
						break
				stair_mantles += m_dn
				if reached_dn and m_dn == 0:
					stair_passes += 1
				else:
					stair_fails += 1
					notes.append("stair_DN(off=%.1f)@y=%.1f(exp=%d),m=%d" % [off, actor.global_position.y / VOX, sfoot.y, m_dn])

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


func _gate_m5_physics_collision_and_walkthrough() -> void:
	print("\n[Gate M5] Live PhysicsServer3D Collision Coverage, Slot Drops, Doorway & Stair Walkthroughs (+ Neg Control)")
	for i in M7StructureBuilder.ALL_TYPES.size():
		var stype := M7StructureBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 5000 + i * 7, &"temperate_meadow")
		var sw := await _physics_sweep_structure(b.vol, b.res, true, true)
		var ok: bool = sw.missing_cols == 0 and sw.falls == 0 and sw.drop_errors == 0 and sw.walk_arrived and sw.stair_fails == 0
		_check(ok, "M5 Phys %-18s" % stype, "cov=%d/%d drops=%d(err=%d) arrived=%s stairs=%d/%d(m=%d) falls=%d%s" % [
			sw.cols_tested - sw.missing_cols, sw.cols_tested, sw.drops_tested, sw.drop_errors, sw.walk_arrived,
			sw.stair_passes, sw.stair_passes + sw.stair_fails, sw.stair_mantles, sw.falls,
			(" " + str(sw.notes)) if not sw.notes.is_empty() else ""])

	# Negative Control M5: Omitting collision MUST FAIL coverage & drop sweep!
	var b_nc := _build_isolated(&"courthouse", 5099, &"temperate_meadow")
	var sw_nc := await _physics_sweep_structure(b_nc.vol, b_nc.res, false, false)
	_check(sw_nc.missing_cols > 0 and sw_nc.falls > 0, "M5 NegControl: omitting collision fails coverage & falls",
			"miss=%d falls=%d" % [sw_nc.missing_cols, sw_nc.falls])


# ===================================================================== Gate M6: Biomes, M4+M5+M7 Coexistence, Chronicle & Static Lint

func _check_biome_set_distinct(biome_list: Array[StringName]) -> Dictionary:
	var unique_hashes := {}
	var unique_mats := {}
	var per_biome := {}
	for biome: StringName in biome_list:
		var prof := M7BiomeData.profile(biome)
		var bg := _build_isolated(&"manor_house", 6001, biome)
		var msig := "%s|%s|%s|%s|%s" % [prof.wall_mode, prof.roof_style, prof.materials.timber, prof.materials.plaster, prof.materials.roof]
		unique_hashes[bg.res.hash] = true
		unique_mats[msig] = true
		per_biome[biome] = {hash = bg.res.hash, msig = msig, prof = prof, build = bg}
	return {
		ok = unique_hashes.size() == biome_list.size() and unique_mats.size() == biome_list.size(),
		unique_hashes = unique_hashes.size(),
		unique_mats = unique_mats.size(),
		per_biome = per_biome,
	}


func _gate_m6_biomes_coexistence_chronicle_and_lint() -> void:
	print("\n[Gate M6] 6 Biomes, Shared Multi-Biome + M4/M5/M7 Coexistence (<255), Chronicle Int-Culture & Static Lint")
	var dist := _check_biome_set_distinct(M7BiomeData.M7_BIOMES)
	for biome: StringName in M7BiomeData.M7_BIOMES:
		var entry: Dictionary = dist.per_biome[biome]
		var prof: Dictionary = entry.prof
		var bg: Dictionary = entry.build
		var n_entries: int = (prof.palette.get("_entries") as Array).size()
		var w := _audit_walkability(bg.vol, bg.res, bg.res.palette)
		_digest_ctx.update(("bm|%s|%s|%d\n" % [biome, bg.res.hash, n_entries]).to_utf8_buffer())
		var ok: bool = not (prof.biome_json as Dictionary).is_empty() and not (prof.culture_json as Dictionary).is_empty() and n_entries <= 225 and w.ok
		_check(ok, "M6 Biome %-18s" % biome, "culture=%s pal=%d/255 walk=%s mat=%s" % [prof.culture, n_entries, w.ok, entry.msig])
	_check(dist.ok, "M6: 6/6 Biomes pairwise distinct (hashes & materials)", "hashes=%d/6 materials=%d/6" % [dist.unique_hashes, dist.unique_mats])

	# Negative Control M6a: Duplicate biome detected!
	var dup_list: Array[StringName] = [&"temperate_meadow", &"temperate_meadow", &"pine_upland", &"lakeland", &"deepwood", &"underdeep"]
	var dup_res := _check_biome_set_distinct(dup_list)
	_check(not dup_res.ok and dup_res.unique_hashes == 5, "M6 NegControl: duplicate biome detected", "unique=%d/6" % dup_res.unique_hashes)

	# Multi-biome shared VoxelVolume (ALL 6/6 biomes in 2 orders -> < 255 & 0 missing groups!)
	var shared_vol := VoxelVolume.new()
	shared_vol.create(Vector3i(420, 148, 280))
	var first_bc_id := -1
	var first_bc_col := Color.BLACK
	var missing_6 := 0
	for i in M7BiomeData.M7_BIOMES.size():
		var bid := M7BiomeData.M7_BIOMES[i]
		var ox := 8 + (i % 3) * 132
		var oz := 8 + (i / 3) * 132
		M7StructureBuilder.build(M7StructureBuilder.plan_for({type = &"toll_house", seed = 700 + i}, {biome = bid}), shared_vol, Vector3i(ox, 16, oz))
		var cur_pal: VoxelPalette = shared_vol.get_meta(&"m4_palette")
		if i == 0:
			first_bc_id = cur_pal.groups[&"buttercup"][0]
			first_bc_col = cur_pal.color_of(first_bc_id)
		var bprof := M7BiomeData.profile(bid)
		for gn: StringName in bprof.palette.groups:
			if gn == &"dwater":
				if i > 0 and not cur_pal.groups.has(StringName("dwater_" + String(bid))):
					missing_6 += 1
			elif not cur_pal.groups.has(gn):
				missing_6 += 1
	var final_pal: VoxelPalette = shared_vol.get_meta(&"m4_palette")
	var merged_canon: int = (final_pal.get("_entries") as Array).size()

	var shared_alt := VoxelVolume.new()
	shared_alt.create(Vector3i(420, 148, 280))
	var alt_order: Array[StringName] = [&"mixed_forest", &"lakeland", &"deepwood", &"pine_upland", &"underdeep", &"temperate_meadow"]
	for i in alt_order.size():
		var bid: StringName = alt_order[i]
		var ox := 8 + (i % 3) * 132
		var oz := 8 + (i / 3) * 132
		M7StructureBuilder.build(M7StructureBuilder.plan_for({type = &"toll_house", seed = 720 + i}, {biome = bid}), shared_alt, Vector3i(ox, 16, oz))
		var act_a: VoxelPalette = shared_alt.get_meta(&"m4_palette")
		var bprof_a := M7BiomeData.profile(bid)
		for gn: StringName in bprof_a.palette.groups:
			if gn == &"dwater":
				if i > 0 and not act_a.groups.has(StringName("dwater_" + String(bid))):
					missing_6 += 1
			elif not act_a.groups.has(gn):
				missing_6 += 1
	var merged_alt: int = ((shared_alt.get_meta(&"m4_palette") as VoxelPalette).get("_entries") as Array).size()
	var multi_ok: bool = first_bc_col.is_equal_approx(final_pal.color_of(first_bc_id)) and final_pal.groups.has(&"flowstone") and merged_canon < 255 and merged_alt < 255 and missing_6 == 0
	_check(multi_ok, "M6: Multi-biome shared VoxelVolume (ALL 6/6 biomes, 2 orders, <255)",
			"canon=%d/255 alt=%d/255 missing=%d" % [merged_canon, merged_alt, missing_6])

	# M4 + M5 + M7 Coexistence on the SAME shared VoxelVolume (M4 -> M5 -> M7 AND M7 -> M4 -> M5)!
	var coex_a := VoxelVolume.new()
	coex_a.create(Vector3i(400, 188, 160))
	var r_m4 := M4StructureBuilder.build(M4StructureBuilder.plan_for({type = &"granary", seed = 101}, {biome = &"temperate_meadow"}), coex_a, Vector3i(8, 16, 8))
	var pal_a0: VoxelPalette = coex_a.get_meta(&"m4_palette")
	var m4_bc_id: int = pal_a0.groups[&"buttercup"][0]
	var m4_bc_col: Color = pal_a0.color_of(m4_bc_id)
	var r_m5 := M5StructureBuilder.build(M5StructureBuilder.plan_for({type = &"gallows", seed = 202, gore_level = &"full"}, {biome = &"pine_upland"}), coex_a, Vector3i(132, 16, 8))
	var r_m7 := M7StructureBuilder.build(M7StructureBuilder.plan_for({type = &"temple", seed = 303}, {biome = &"lakeland"}), coex_a, Vector3i(244, 16, 8))
	var pal_a: VoxelPalette = coex_a.get_meta(&"m4_palette")
	var coex_a_n: int = (pal_a.get("_entries") as Array).size()
	var coex_a_ok: bool = m4_bc_col.is_equal_approx(pal_a.color_of(m4_bc_id)) \
			and pal_a.groups.has(&"cstone") and pal_a.groups.has(&"gore") and pal_a.groups.has(&"marble") \
			and coex_a_n < 255 and not String(r_m4.hash).is_empty() and not String(r_m5.hash).is_empty() and not String(r_m7.hash).is_empty()

	var coex_b := VoxelVolume.new()
	coex_b.create(Vector3i(400, 188, 160))
	M7StructureBuilder.build(M7StructureBuilder.plan_for({type = &"execution_scaffold", seed = 404, gore_level = &"full"}, {biome = &"temperate_meadow"}), coex_b, Vector3i(8, 16, 8))
	M4StructureBuilder.build(M4StructureBuilder.plan_for({type = &"watermill", seed = 505}, {biome = &"deepwood"}), coex_b, Vector3i(124, 16, 8))
	M5StructureBuilder.build(M5StructureBuilder.plan_for({type = &"watchtower", seed = 606}, {biome = &"underdeep"}), coex_b, Vector3i(276, 16, 8))
	var pal_b: VoxelPalette = coex_b.get_meta(&"m4_palette")
	var coex_b_n: int = (pal_b.get("_entries") as Array).size()
	var coex_b_ok: bool = pal_b.groups.has(&"marble") and pal_b.groups.has(&"cstone") and pal_b.groups.has(&"gore") and pal_b.groups.has(&"flowstone") and coex_b_n < 255
	_digest_ctx.update(("coex|%d|%d|%s\n" % [coex_a_n, coex_b_n, r_m7.hash]).to_utf8_buffer())
	_check(coex_a_ok and coex_b_ok, "M6: M4 + M5 + M7 multi-biome coexistence on shared VoxelVolume (<255)",
			"M4->M5->M7=%d/255 M7->M4->M5=%d/255" % [coex_a_n, coex_b_n])

	# Chronicle SiteDescriptor int-culture compatibility (0..10 + culture_map + plan_seed + gore_level) & cache immutability!
	var p_chr_a := M7StructureBuilder.plan_for({id = 14, type = &"council_hall", plan_seed = 987654, lot = [0, 0, 14, 10], condition = 80, gore = &"full"},
			{biome = &"temperate_meadow", culture = 0, facing = Vector3i(1, 0, 0)})
	var p_chr_b := M7StructureBuilder.plan_for({id = 14, type = &"council_hall", plan_seed = 123456, lot = [0, 0, 14, 10], condition = 80, gore = &"off"},
			{biome = &"temperate_meadow", culture = 0, facing = Vector3i(1, 0, 0)})
	var int_cul_ok := true
	for cid in range(0, 11):
		var pc := M7StructureBuilder.plan_for({type = &"council_hall", seed = 77}, {biome = &"temperate_meadow", culture = cid})
		if pc.culture != &"hearthfolk":
			int_cul_ok = false
	var p_cmap := M7StructureBuilder.plan_for({type = &"council_hall", seed = 77}, {biome = &"temperate_meadow", culture = 3, culture_map = {3: &"fjordfolk"}})
	var chr_ok: bool = p_chr_a.culture == &"hearthfolk" and p_chr_a.seed == 987654 and p_chr_b.seed == 123456 \
			and p_chr_a.facing == Vector3i(1, 0, 0) and p_chr_a.gore_level == &"full" and p_chr_b.gore_level == &"off" \
			and int_cul_ok and p_cmap.culture == &"fjordfolk"
	_check(chr_ok, "M6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level)",
			"culture=%s mapped=%s seeds=%d/%d" % [p_chr_a.culture, p_cmap.culture, p_chr_a.seed, p_chr_b.seed])

	var p_mut := M7BiomeData.profile(&"temperate_meadow")
	p_mut.materials.timber = &"bogus_mutated"
	var p_fresh := M7BiomeData.profile(&"temperate_meadow")
	_check(p_fresh.materials.timber == &"oak", "M6: M7BiomeData.profile() isolated from caller mutation", "timber=%s" % p_fresh.materials.timber)

	# Adversarial Edge-Case Resilience
	var adv_ok := true
	var r_null_vol := M7StructureBuilder.build(p_chr_a, null, Vector3i.ZERO)
	var r_null_op := M7Ops.place(&"brick_oven", null, M7BiomeData.profile(&"temperate_meadow").palette, Vector3i.ZERO)
	var r_null_bind := M7BiomeData.bind_palette_to_volume(null, M7BiomeData.profile(&"temperate_meadow"))
	if not r_null_vol.is_empty() or not r_null_op.is_empty() or not r_null_bind.has("palette"):
		adv_ok = false
	var p_bad := M7StructureBuilder.plan_for(
		{type = &"nonexistent", seed = null, plan_seed = [1, 2], id = null, condition = "broken", storeys = "two",
		 wealth = "kingly", gore_level = {}, facing = "north", lot_size = [0, 0]},
		{biome = &"mars", culture = {}, culture_map = null, wealth_tier = null}
	)
	if p_bad.type != &"bakery" or p_bad.biome != &"temperate_meadow" or p_bad.facing != Vector3i(0, 0, 1) or p_bad.gore_level != &"low":
		adv_ok = false
	var p_arr16 := M7StructureBuilder.plan_for({type = &"toll_house", seed = -999999999, lot_size = [16, 16]}, {biome = &"temperate_meadow"})
	var v_adv := VoxelVolume.new()
	v_adv.create(Vector3i(160, 180, 160))
	var r_arr16 := M7StructureBuilder.build(p_arr16, v_adv, Vector3i(16, 16, 16))
	var r_empty := M7StructureBuilder.build({}, v_adv, Vector3i(16, 16, 16))
	var p_zero := M7StructureBuilder.plan_for({type = &"execution_scaffold", seed = 9223372036854775807, gore_level = &"full"}, {biome = &"temperate_meadow"})
	p_zero.lot_size = Vector3i(0, 0, 0)
	var r_zero := M7StructureBuilder.build(p_zero, v_adv, Vector3i(16, 16, 16))
	if r_arr16.lot_size != Vector3i(16, 112, 16) or r_empty.is_empty() or r_zero.lot_size.x <= 0 or String(r_zero.hash).is_empty():
		adv_ok = false
	_check(adv_ok, "M6: Adversarial edge cases (null volume, bad JSON fields, extreme seeds, degenerate lot_size)", "ok=%s" % adv_ok)

	# Static lint across all 5 owned M7 runtime scripts!
	var files: Array[String] = [
		ProjectSettings.globalize_path("res://world/structures/m7_biome_data.gd"),
		ProjectSettings.globalize_path("res://world/structures/m7_ops.gd"),
		ProjectSettings.globalize_path("res://world/structures/m7_civic_builders.gd"),
		ProjectSettings.globalize_path("res://world/structures/m7_seat_builders.gd"),
		ProjectSettings.globalize_path("res://world/structures/m7_structure_builder.gd"),
	]
	var rng_re := RegEx.new()
	rng_re.compile("\\b(randf|randi|randf_range|randi_range|randomize|randfn|RandomNumberGenerator)\\b")
	var raw_key_re := RegEx.new()
	raw_key_re.compile("\\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\\b")
	var pers_re := RegEx.new()
	pers_re.compile("\\bfunc\\s+(to_dict|from_dict)\\s*\\(")
	var forbidden := ["Play" + "er.", "/root/" + "Player", "get_play" + "er(", "get_first_node_" + "in_group", "var_to_bytes", "store_var"]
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
			if raw_key_re.search(ln) != null:
				hits.append("%s:%d raw KEY/MOUSE_BUTTON" % [fp.get_file(), idx + 1])
			if pers_re.search(ln) != null:
				hits.append("%s:%d unmapped to_dict/from_dict" % [fp.get_file(), idx + 1])
			for pat: String in forbidden:
				if ln.find(pat) >= 0:
					hits.append("%s:%d matched '%s'" % [fp.get_file(), idx + 1, pat])
	_check(hits.is_empty(), "M6 Static Lint: 0 singletons, 0 raw RNG, 0 raw keys, 0 var_to_bytes, 0 to_dict/from_dict across %d M7 scripts" % files.size(),
			"0 hits" if hits.is_empty() else "; ".join(hits))
