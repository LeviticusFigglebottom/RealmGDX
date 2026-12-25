extends SceneTree
## Integrated Headless Gate Suite + Negative Controls for M12 Pack B Structures (18 types, 18 ops).
##
## Run (Windows PowerShell 5.1):
##   godot --headless --fixed-fps 60 --path game --script res://world/structures/tests/test_m12_grand_sacred_integrated.gd
##
## Gates verified (each with positive + negative-control assertions):
##   S1. Data Contract & Determinism: exact 18 M12 Pack B types match data/structures/types/*.json (rollout=M12,
##       group & role match), exact 4 dark:true types (sky_burial_tower, leper_house, necropolis_quarter, anatomy_theatre),
##       18/18 built & pairwise distinct, same-seed identical, seed-flip distinct, aliases, build_type() API forms,
##       wealth (poor/common/wealthy) & condition (<60).
##   S2. Walkability, H1/H4 (>=32 vox), D1 doorways (>=12x32), S1-S7 stairs, 100% can_stand_exact on all slots
##       (+ negative controls: low ceiling <32, blocked slot, blocked stair).
##   S3. Geometry & Containment: 0 floating voxels across 18 M12GrandSacredOps (+Z/+X rot_diff) & all 18 types x 4 cardinal
##       facings (72 builds, 4/4 distinct hashes), 0 out-of-lot voxels, custom lot clipping, dirty_volume_clear,
##       matte cloth/metal check (+ negative controls: floating voxel, lot overflow).
##   S4. Gore Isolation (off vs low vs full): all 4 dark types have 3 distinct states with 0 voxel diffs outside
##       dark_anchors, 0 stain/gore on off, 0 gore on low, >0 gore on full; all 14 non-dark types immutable (off == full);
##       4-way rotated gore isolation (4x4=16 cases) (+ negative control: leaked gore voxel outside dark_anchors caught!).
##   S5. Live Physics Collision & RigActor Walkthrough: 0 missing collision probes, 0 falls, 0 drop errors across
##       all 18 types, doorway/gate/bridge/aqueduct/step walkthrough arrival, all stairs UP/DOWN across [-3.5..+3.5]
##       (0 air mantles) (+ negative control: omitting collision fails!).
##   S6. Multi-Biome Differentiation (6 biomes), palette <= 225/255, multi-biome shared VoxelVolume (<255),
##       M4 + M5 + M7 + M8 + M12 coexistence on shared VoxelVolume (<255), Chronicle SiteDescriptor compat,
##       adversarial inputs, and static hygiene lint (0 singletons, 0 raw KEY/MOUSE, 0 unseeded RNG, 0 var_to_bytes,
##       0 to_dict/from_dict).

const VOX := 1.0 / 16.0
const CAP_H := 26
const CAP_R := 4.5
const STEP_MAX := 4
const MARGIN := 16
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
	print("=== M12 PACK B GRAND CIVIC, SEATS, INFRA, RELIGIOUS & DARK STRUCTURES SUITE (S1-S6) ===")

	_gate_s1_data_contract_and_determinism()
	_gate_s2_walkability_and_slots()
	_gate_s3_geometry_facings_and_ops()
	_gate_s4_gore_isolation()
	await _gate_s5_live_physics_walkthrough()
	_gate_s6_biomes_chronicle_and_lint()

	var elapsed := Time.get_ticks_msec() - t0
	var digest_hex := _digest_ctx.finish().hex_encode()
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("=== M12 GRAND SACRED INTEGRATED SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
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
	var plan := M12GrandSacredBuilder.plan_for(bdict, cdict)
	var box := _make_volume_for(plan)
	var res := M12GrandSacredBuilder.build(plan, box.vol, box.origin)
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
	var sy0 := maxi(y0, ground_y_max)
	var sx := x1 - x0
	var sy := y1 - sy0
	var sz := z1 - z0
	if sx <= 0 or sy <= 0 or sz <= 0:
		return {solid_total = 0, grounded = 0, floating = 0, sample = []}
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

	var slab_sz := vsx * vsz_z
	var zero_slab := PackedByteArray()
	zero_slab.resize(slab_sz)
	zero_slab.fill(0)
	for y in range(sy0, y1):
		var vy := y * vsz_z
		if data.slice(vy * vsx, vy * vsx + slab_sz) == zero_slab:
			continue
		var ly_off := (y - sy0) * stride_y
		var is_base := y <= ground_y_max
		for z in range(z0, z1):
			var row_v := vsx * (z + vy) + x0
			var lz_off := ly_off + (z - z0) * stride_z
			for x_i in sx:
				var id := data[row_v + x_i]
				if id == 0 or solid[id] == 0:
					continue
				solid_total += 1
				var idx := lz_off + x_i
				is_s[idx] = 1
				if is_base:
					visited[idx] = 1

	if sy > 1:
		for z_i in sz:
			var row_base := z_i * stride_z
			for x_i in sx:
				var base_idx := row_base + x_i
				if visited[base_idx] == 1:
					var up_idx := base_idx + stride_y
					if is_s[up_idx] == 1 and visited[up_idx] == 0:
						visited[up_idx] = 1
						q.append(up_idx)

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
	for idx in range(stride_y, n):
		if is_s[idx] == 1 and visited[idx] == 0:
			floating += 1
			if sample.size() < 8:
				var rem := idx % stride_y
				sample.append(Vector3i(x0 + (rem % stride_z), sy0 + (idx / stride_y), z0 + (rem / stride_z)))
	return {solid_total = solid_total, grounded = q.size(), floating = floating, sample = sample}


func _check_containment(vol: VoxelVolume, origin: Vector3i, lot: Vector3i) -> Dictionary:
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var slab_sz := sx * szz
	var outside := 0
	var sample: Array = []
	var y_lo := origin.y - M12GrandSacredBuilder.GROUND_PAD_DEPTH
	var y_hi := origin.y + lot.y
	var x_lo := origin.x
	var x_hi := origin.x + lot.x
	var z_lo := origin.z
	var z_hi := origin.z + lot.z
	var zero_slab := PackedByteArray(); zero_slab.resize(slab_sz); zero_slab.fill(0)
	var zero_row := PackedByteArray(); zero_row.resize(sx); zero_row.fill(0)
	var zero_l := PackedByteArray(); zero_l.resize(x_lo); zero_l.fill(0)
	var zero_r := PackedByteArray(); zero_r.resize(maxi(0, sx - x_hi)); zero_r.fill(0)
	for y in range(0, sz.y):
		var y_in := y >= y_lo and y < y_hi
		var vy := y * szz
		if not y_in:
			if data.slice(vy * sx, vy * sx + slab_sz) == zero_slab:
				continue
			for z in range(0, sz.z):
				var row_v := sx * (z + vy)
				if data.slice(row_v, row_v + sx) == zero_row:
					continue
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
						if sample.size() < 6: sample.append(Vector3i(x, y, z))
		else:
			for z in range(0, sz.z):
				var row_v := sx * (z + vy)
				if z < z_lo or z >= z_hi:
					if data.slice(row_v, row_v + sx) == zero_row:
						continue
					for x in range(0, sx):
						if data[x + row_v] != 0:
							outside += 1
							if sample.size() < 6: sample.append(Vector3i(x, y, z))
				else:
					if x_lo > 0 and data.slice(row_v, row_v + x_lo) != zero_l:
						for x in range(0, x_lo):
							if data[x + row_v] != 0:
								outside += 1
								if sample.size() < 6: sample.append(Vector3i(x, y, z))
					if x_hi < sx and data.slice(row_v + x_hi, row_v + sx) != zero_r:
						for x in range(x_hi, sx):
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
	var cw := _CapsuleWalk.new(vol, solid, Vector3i(origin.x + 1, origin.y - 6, origin.z + 1), Vector3i(origin.x + lot.x - 1, max_y, origin.z + lot.z - 1), _offs)

	var dpos: Vector3i = res.door_world_pos
	var dfac: Vector3i = res.door_facing
	var approach := Vector3i(
		clampi(dpos.x + dfac.x * 18, origin.x + 6, origin.x + lot.x - 7),
		origin.y,
		clampi(dpos.z + dfac.z * 18, origin.z + 6, origin.z + lot.z - 7))
	if res.anchors.has(&"gate_south"):
		approach = res.anchors[&"gate_south"]
	var reach := cw.flood(approach)

	var violations: Array[String] = []
	var floor_stats := {}
	var min_headroom := 999

	# Check doorway clear opening width >= 12 & height >= 32 (D1) at door_world_pos
	if not (res.type in [&"sky_altar", &"sky_burial_tower"]):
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
		var min_cells := 100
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
	print("\n[Gate S1] Data Contract (18 M12 Pack B Types vs JSON) & Determinism")
	var data_dir := DataRoot.dir().path_join("structures/types")
	var json_map := {}
	var da := DirAccess.open(data_dir)
	if da:
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if fn.ends_with(".json"):
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(data_dir.path_join(fn)))
				if parsed is Dictionary:
					for t: Variant in parsed.get("types", []):
						if t is Dictionary:
							json_map[StringName(String(t.id))] = t
			fn = da.get_next()
		da.list_dir_end()

	var found_m12 := 0
	var group_role_ok := true
	var json_dark: Array[StringName] = []
	for tid: StringName in M12GrandSacredBuilder.ALL_TYPES:
		if json_map.has(tid) and String(json_map[tid].get("rollout", "")) == "M12":
			found_m12 += 1
			var jt: Dictionary = json_map[tid]
			var p := M12GrandSacredBuilder.plan_for({type = tid, seed = 101})
			if String(p.group) != String(jt.get("group", "")) or String(p.role) != String(jt.get("role", "")):
				group_role_ok = false
			if bool(jt.get("dark", false)):
				json_dark.append(tid)
	json_dark.sort()
	var impl_dark := M12GrandSacredBuilder.DARK_TYPES.duplicate()
	impl_dark.sort()

	_check(M12GrandSacredBuilder.ALL_TYPES.size() == 18 and found_m12 == 18 and group_role_ok,
		"S1: Exact 18/18 M12 Pack B types match data/structures/types/*.json (rollout=M12, group & role)",
		"found=%d/18 group_role=%s" % [found_m12, group_role_ok])
	_check(json_dark.size() == 4 and impl_dark == json_dark,
		"S1: Exact 4/4 dark:true Pack B types match JSON (sky_burial_tower, leper_house, necropolis_quarter, anatomy_theatre)",
		"json_dark=%s impl_dark=%s" % [str(json_dark), str(impl_dark)])

	var unique_hashes := {}
	for i in M12GrandSacredBuilder.ALL_TYPES.size():
		var stype := M12GrandSacredBuilder.ALL_TYPES[i]
		var s := 1000 + i * 29
		var a := _build_isolated(stype, s)
		var b := _build_isolated(stype, s)
		var c := _build_isolated(stype, s + 1)
		var same: bool = a.res.hash == b.res.hash
		var diff: bool = a.res.hash != c.res.hash
		unique_hashes[a.res.hash] = true
		_digest_ctx.update(("s1|%s|%s\n" % [stype, a.res.hash]).to_utf8_buffer())
		_check(same and diff, "S1 Det %-18s" % stype, "same=%s flip_diff=%s hash=%s" % [same, diff, String(a.res.hash).substr(0, 12)])

	_check(unique_hashes.size() == 18, "S1: All 18/18 M12 Pack B types produce pairwise distinct hashes", "unique=%d/18" % unique_hashes.size())

	# Aliases, build_type() (both origin & pal overloads), build(plan, world, pal), wealth & condition variation
	var alias_ok := true
	for ak: StringName in M12GrandSacredBuilder.TYPE_ALIASES:
		var canon: StringName = M12GrandSacredBuilder.TYPE_ALIASES[ak]
		var ba := _build_isolated(ak, 505)
		var bc := _build_isolated(canon, 505)
		if ba.res.hash != bc.res.hash or ba.res.type != canon:
			alias_ok = false
	_check(alias_ok, "S1: Type aliases resolve identically", "%d aliases" % M12GrandSacredBuilder.TYPE_ALIASES.size())

	var bt_vol1 := VoxelVolume.new()
	bt_vol1.create(Vector3i(180, 196, 176))
	var bt_res1 := M12GrandSacredBuilder.build_type(&"library", {biome = &"mixed_forest"}, bt_vol1, Vector3i(16, 16, 16), 707)
	var bt_vol2 := VoxelVolume.new()
	bt_vol2.create(Vector3i(180, 196, 176))
	var tmp_pal: VoxelPalette = M12GrandSacredBuilder.m12_profile(&"mixed_forest").palette
	var bt_res2 := M12GrandSacredBuilder.build_type(&"library", {biome = &"mixed_forest"}, bt_vol2, tmp_pal, 707)
	var bt_vol3 := VoxelVolume.new()
	bt_vol3.create(Vector3i(180, 196, 176))
	var bt_plan := M12GrandSacredBuilder.plan_for({type = &"library", seed = 707, biome = &"mixed_forest"})
	var bt_res3 := M12GrandSacredBuilder.build(bt_plan, bt_vol3, tmp_pal)
	var bt_ref := _build_isolated(&"library", 707, &"mixed_forest")
	var bt_ok: bool = bt_res1.hash == bt_ref.res.hash and bt_res2.hash == bt_ref.res.hash and bt_res3.hash == bt_ref.res.hash
	_check(bt_ok, "S1: build_type() & build(plan, world, pal) match plan_for()+build() bit-identically", "hash=%s" % String(bt_res1.hash).substr(0, 12))

	var w_poor := _build_isolated(&"library", 808, &"temperate_meadow", &"", {wealth = &"poor"})
	var w_comm := _build_isolated(&"library", 808, &"temperate_meadow", &"", {wealth = &"common"})
	var w_rich := _build_isolated(&"library", 808, &"temperate_meadow", &"", {wealth = &"wealthy"})
	var c_worn := _build_isolated(&"library", 808, &"temperate_meadow", &"", {condition = 30})
	var wc_ok: bool = w_poor.res.hash != w_comm.res.hash and w_comm.res.hash != w_rich.res.hash and w_poor.res.hash != w_rich.res.hash and c_worn.res.hash != w_comm.res.hash
	_check(wc_ok, "S1: wealth (poor/common/wealthy) & condition (30 vs 100) vary builds", "4/4 distinct=%s" % wc_ok)


# ===================================================================== Gate S2: Walkability, H1/H4, D1, Stairs & Exact Slots

func _gate_s2_walkability_and_slots() -> void:
	print("\n[Gate S2] Walkability, H1/H4 >= 32, D1 Doorways, S1-S7 Stairs & 100% can_stand_exact Slots")
	for i in M12GrandSacredBuilder.ALL_TYPES.size():
		var stype := M12GrandSacredBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 2000 + i * 17, &"temperate_meadow")
		var res: Dictionary = b.res
		var w := _audit_walkability(b.vol, res, res.palette)
		var detail := "floors=%s stairs=%d slots=%d/%d head>=%d%s" % [
			str(w.floors), res.stair_links.size(), w.slots_ok, w.slots_total, w.min_headroom,
			(" ERRS=" + str(w.violations)) if not w.ok else ""]
		_check(w.ok, "S2 Walk %-18s" % stype, detail)

	# Negative Control S2a: Lowered ceiling < 32 MUST FAIL!
	var b_lh := _build_isolated(&"library", 2101)
	var lh_slot: Vector3i = b_lh.res.room_slots.work[0].pos
	b_lh.vol.set_voxel(lh_slot.x, lh_slot.y + 28, lh_slot.z, b_lh.res.palette.groups[&"iron"][0])
	var w_lh := _audit_walkability(b_lh.vol, b_lh.res, b_lh.res.palette)
	_check(not w_lh.ok and w_lh.min_headroom == 28, "S2 NegControl: lowered ceiling (<32) caught", "min_headroom=%d" % w_lh.min_headroom)

	# Negative Control S2b: Blocked room slot MUST FAIL!
	var b_bs := _build_isolated(&"twin_temple", 2102)
	var bs_pos: Vector3i = b_bs.res.room_slots.shrine[0].pos
	b_bs.vol.fill_box(bs_pos, bs_pos + Vector3i(2, 10, 2), b_bs.res.palette.groups[&"stone"][0])
	var w_bs := _audit_walkability(b_bs.vol, b_bs.res, b_bs.res.palette)
	_check(not w_bs.ok, "S2 NegControl: blocked slot caught by can_stand_exact", str(w_bs.violations.slice(0, 2)))

	# Negative Control S2c: Blocked citadel stair MUST FAIL!
	var b_st := _build_isolated(&"citadel", 2103)
	var sl0: Dictionary = b_st.res.stair_links[0]
	var sf: Vector3i = sl0.foot
	for y in range(sf.y, sf.y + 36):
		for z in range(sf.z - 8, sf.z + 9):
			for x in range(sf.x + 2, sf.x + 12):
				b_st.vol.set_voxel(x, y, z, b_st.res.palette.groups[&"stone"][0])
	var w_st := _audit_walkability(b_st.vol, b_st.res, b_st.res.palette)
	_check(not w_st.ok, "S2 NegControl: blocked citadel stair caught", str(w_st.violations.slice(0, 2)))


# ===================================================================== Gate S3: 18 Ops, 18x4 Facings, Floaters & Containment

func _gate_s3_geometry_facings_and_ops() -> void:
	print("\n[Gate S3] 18 M12GrandSacredOps + All 18 Types x 4 Cardinal Facings (0 Floaters, 0 Out-of-Lot, Dirty Clear, Matte Cloth)")
	var prof := M12GrandSacredBuilder.m12_profile(&"temperate_meadow")
	var pal: VoxelPalette = prof.palette
	var solid := _solid_table(pal)

	# 1. All 18 standalone ops: 0 floaters in +Z & +X, distinct rotated hashes!
	for op_name: StringName in M12GrandSacredOps.OP_NAMES:
		var vol := VoxelVolume.new()
		vol.create(Vector3i(112, 96, 112))
		pal.apply_to(vol)
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(111, 15, 111), pal.groups[&"dirt"][0])
		var rz := M12GrandSacredOps.place(op_name, vol, pal, Vector3i(56, 16, 56), {facing = Vector3i(0, 0, 1), materials = prof.materials, seed = 42})
		var flz := _check_floating(vol, solid, 0, 112, 0, 96, 0, 112, 15)
		var hz := _hash_volume(vol)

		var volx := VoxelVolume.new()
		volx.create(Vector3i(112, 96, 112))
		pal.apply_to(volx)
		volx.fill_box(Vector3i(0, 0, 0), Vector3i(111, 15, 111), pal.groups[&"dirt"][0])
		var rx := M12GrandSacredOps.place(op_name, volx, pal, Vector3i(56, 16, 56), {facing = Vector3i(1, 0, 0), materials = prof.materials, seed = 42})
		var flx := _check_floating(volx, solid, 0, 112, 0, 96, 0, 112, 15)
		var hx := _hash_volume(volx)

		var ok: bool = rz.voxels > 20 and rx.voxels > 20 and flz.floating == 0 and flx.floating == 0 and hz != hx
		_digest_ctx.update(("op|%s|%s|%s\n" % [op_name, hz, hx]).to_utf8_buffer())
		_check(ok, "S3 Op  %-26s" % op_name, "vox=%d float(+Z)=%d float(+X)=%d rot_diff=%s%s" % [
			rz.voxels, flz.floating, flx.floating, hz != hx, (" sample=" + str(flz.sample)) if flz.floating > 0 else ""])

	# 2. All 18 structures x 4 cardinal facings (+Z, -Z, +X, -X = 72 builds!): 0 floaters, 0 out-of-lot, 4/4 distinct hashes!
	var facings: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]
	for i in M12GrandSacredBuilder.ALL_TYPES.size():
		var stype := M12GrandSacredBuilder.ALL_TYPES[i]
		var hashes := {}
		var fl_sum := 0
		var out_sum := 0
		var fac_match := true
		var fl_sample: Array = []
		for fac: Vector3i in facings:
			var b := _build_isolated(stype, 3000 + i * 13, &"temperate_meadow", &"", {facing = fac})
			var s_tbl := _solid_table(b.res.palette)
			var fl := _check_floating(b.vol, s_tbl, b.origin.x, b.origin.x + b.res.lot_size.x,
					b.origin.y - M12GrandSacredBuilder.GROUND_PAD_DEPTH, b.origin.y + b.res.lot_size.y,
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
		_check(ok, "S3 4-Way %-18s" % stype, "hashes=%d/4 float=%d out=%d%s" % [hashes.size(), fl_sum, out_sum, (" sample=" + str(fl_sample)) if fl_sum > 0 else ""])

	# 3. Custom smaller lot_size strict containment + dirty pre-filled volume clear!
	var small_out := 0
	for stype: StringName in [&"citadel", &"temple_citadel", &"aqueduct", &"arena"]:
		var plan := M12GrandSacredBuilder.plan_for({type = stype, seed = 909, lot_size = Vector3i(64, 80, 64)}, {biome = &"temperate_meadow"})
		var vol := VoxelVolume.new()
		vol.create(Vector3i(128, 128, 128))
		var orig := Vector3i(32, 16, 32)
		M12GrandSacredBuilder.build(plan, vol, orig)
		small_out += _check_containment(vol, orig, Vector3i(64, 80, 64)).outside
	_check(small_out == 0, "S3: Custom smaller lot_size (64x80x64) strict containment", "outside=%d" % small_out)

	var dirty_ok := true
	for stype: StringName in [&"citadel", &"aqueduct", &"library", &"holy_well", &"anatomy_theatre"]:
		var plan := M12GrandSacredBuilder.plan_for({type = stype, seed = 919}, {biome = &"temperate_meadow"})
		var box := _make_volume_for(plan)
		var p_tmp: VoxelPalette = M12GrandSacredBuilder.m12_profile(&"temperate_meadow").palette
		p_tmp.apply_to(box.vol)
		box.vol.fill_box(Vector3i(0, 0, 0), Vector3i(box.size.x - 1, box.origin.y + 22, box.size.z - 1), p_tmp.groups[&"dirt"][0])
		var res := M12GrandSacredBuilder.build(plan, box.vol, box.origin)
		var w := _audit_walkability(box.vol, res, res.palette)
		if not w.ok:
			dirty_ok = false
	_check(dirty_ok, "S3: dirty_volume_clear verified across 5 M12 structures", "ok=%s" % dirty_ok)

	# 4. Matte non-swaying cloth & copper groups (STYLE_RULES §3.4!)
	var cloth_bad := 0
	var entries: Array = pal.get("_entries")
	for gname: StringName in [&"rug", &"rpaint", &"dpaint", &"canvas", &"linen", &"rag", &"copper"]:
		for id: int in pal.groups.get(gname, []):
			if float(entries[id][1]) > 0.0 or bool(entries[id][2]):
				cloth_bad += 1
	_check(cloth_bad == 0, "S3: Matte non-swaying cloth & copper groups (STYLE §3.4)", "bad=%d" % cloth_bad)

	# Negative Controls S3a & S3b
	var vneg := VoxelVolume.new()
	vneg.create(Vector3i(64, 64, 64))
	pal.apply_to(vneg)
	vneg.fill_box(Vector3i(0, 0, 0), Vector3i(63, 15, 63), pal.groups[&"dirt"][0])
	M12GrandSacredOps.sky_altar_sundial(vneg, pal, Vector3i(32, 16, 32), {materials = prof.materials})
	vneg.set_voxel(32, 58, 32, pal.groups[&"stone"][0])
	var fneg := _check_floating(vneg, solid, 0, 64, 0, 64, 0, 64, 15)
	_check(fneg.floating == 1, "S3 NegControl: synthetic floating voxel caught", "floating=%d" % fneg.floating)

	var b_ct := _build_isolated(&"holy_well", 3099)
	b_ct.vol.set_voxel(b_ct.origin.x - 2, b_ct.origin.y + 4, b_ct.origin.z + 10, b_ct.res.palette.groups[&"stone"][0])
	var c_neg := _check_containment(b_ct.vol, b_ct.origin, b_ct.res.lot_size)
	_check(c_neg.outside == 1, "S3 NegControl: lot overflow voxel caught", "outside=%d" % c_neg.outside)


# ===================================================================== Gate S4: Gore Isolation (off vs low vs full)

func _diff_volumes_against_anchors(va: VoxelVolume, vb: VoxelVolume, anchors: Array) -> Dictionary:
	var sz := va.get_size()
	var da := va.get_data()
	var db := vb.get_data()
	var sx := sz.x
	var szz := sz.z
	var slab_sz := sx * szz
	var inside := 0
	var outside := 0
	for y in sz.y:
		var yb := y * szz
		if da.slice(yb * sx, yb * sx + slab_sz) == db.slice(yb * sx, yb * sx + slab_sz):
			continue
		for z in sz.z:
			var row := sx * (z + yb)
			if da.slice(row, row + sx) == db.slice(row, row + sx):
				continue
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
	return {inside = inside, outside = outside}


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
	for i in M12GrandSacredBuilder.DARK_TYPES.size():
		var stype := M12GrandSacredBuilder.DARK_TYPES[i]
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
				bo.origin.y - M12GrandSacredBuilder.GROUND_PAD_DEPTH, bo.origin.y + bo.res.lot_size.y,
				bo.origin.z, bo.origin.z + bo.res.lot_size.z, bo.origin.y - 1)
		var fl_f := _check_floating(bf.vol, solid_f, bf.origin.x, bf.origin.x + bf.res.lot_size.x,
				bf.origin.y - M12GrandSacredBuilder.GROUND_PAD_DEPTH, bf.origin.y + bf.res.lot_size.y,
				bf.origin.z, bf.origin.z + bf.res.lot_size.z, bf.origin.y - 1)
		var w_f := _audit_walkability(bf.vol, bf.res, bf.res.palette)

		var distinct_3: bool = bo.res.hash != bl.res.hash and bl.res.hash != bf.res.hash and bo.res.hash != bf.res.hash
		var zero_outside: bool = d_ol.outside == 0 and d_lf.outside == 0 and d_of.outside == 0
		var inside_pos: bool = d_ol.inside > 0 and d_lf.inside > 0 and d_of.inside > 0
		var palette_rules := off_stain == 0 and off_gore == 0 and low_gore == 0 and full_gore > 0
		var ok: bool = not anchors.is_empty() and distinct_3 and zero_outside and inside_pos and palette_rules and fl_o.floating == 0 and fl_f.floating == 0 and w_f.ok
		_digest_ctx.update(("gore|%s|%s|%s|%s\n" % [stype, bo.res.hash, bl.res.hash, bf.res.hash]).to_utf8_buffer())
		_check(ok, "S4 Gore %-18s" % stype, "anchors=%d in(ol/lf)=%d/%d out=%d gore(o/l/f)=%d/%d/%d float=%d/%d walk=%s" % [
			anchors.size(), d_ol.inside, d_lf.inside, d_ol.outside + d_lf.outside + d_of.outside,
			off_gore, low_gore, full_gore, fl_o.floating, fl_f.floating, w_f.ok])

	# All 14 non-dark structures: 0 diffs across off/full!
	var nondark_ok := true
	for stype: StringName in M12GrandSacredBuilder.ALL_TYPES:
		if stype in M12GrandSacredBuilder.DARK_TYPES:
			continue
		var bo := _build_isolated(stype, 4500, &"temperate_meadow", &"", {gore_level = &"off"})
		var bf := _build_isolated(stype, 4500, &"temperate_meadow", &"", {gore_level = &"full"})
		if not bo.res.dark_anchors.is_empty() or bo.res.hash != bf.res.hash:
			nondark_ok = false
	_check(nondark_ok, "S4: All 14 non-dark structures immutable under gore_level (off == full)", "ok=%s" % nondark_ok)

	# 4-way rotated gore isolation across all 4 dark types x 4 facings (16/16 cases!)
	var rot_gore_out := 0
	var rot_cases := 0
	for stype: StringName in M12GrandSacredBuilder.DARK_TYPES:
		for fac: Vector3i in [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]:
			rot_cases += 1
			var bo := _build_isolated(stype, 4600, &"temperate_meadow", &"", {facing = fac, gore_level = &"off"})
			var bf := _build_isolated(stype, 4600, &"temperate_meadow", &"", {facing = fac, gore_level = &"full"})
			var dr := _diff_volumes_against_anchors(bo.vol, bf.vol, bf.res.dark_anchors)
			if dr.outside > 0 or dr.inside == 0:
				rot_gore_out += maxi(1, dr.outside)
	_check(rot_gore_out == 0, "S4: 4-way rotated gore isolation across all 4 dark types x 4 facings", "cases=%d/16 out=%d" % [rot_cases, rot_gore_out])

	# Negative Control S4: Inject 1 leaked gore voxel OUTSIDE dark_anchors -> MUST FAIL isolation!
	var b_nc_o := _build_isolated(&"anatomy_theatre", 4999, &"temperate_meadow", &"", {gore_level = &"off"})
	var b_nc_f := _build_isolated(&"anatomy_theatre", 4999, &"temperate_meadow", &"", {gore_level = &"full"})
	b_nc_f.vol.set_voxel(b_nc_f.origin.x + 8, b_nc_f.origin.y - 1, b_nc_f.origin.z + 8, b_nc_f.res.palette.groups[&"gore"][0])
	var d_neg := _diff_volumes_against_anchors(b_nc_o.vol, b_nc_f.vol, b_nc_f.res.dark_anchors)
	_check(d_neg.outside == 1, "S4 NegControl: leaked gore voxel outside dark_anchors caught", "outside=%d" % d_neg.outside)


# ===================================================================== Gate S5: Live Physics Collision & RigActor Walkthrough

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
	var bot_y := float(origin.y - M12GrandSacredBuilder.GROUND_PAD_DEPTH - 8) * VOX

	for z in range(origin.z + 2, origin.z + lot.z - 2, 6):
		for x in range(origin.x + 2, origin.x + lot.x - 2, 6):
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
	var kill_y := float(origin.y - M12GrandSacredBuilder.GROUND_PAD_DEPTH - 1) * VOX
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

	# Doorway / Gatehouse / Aqueduct / Bridge / Stepped Sanctuary Walkthrough!
	var walk_arrived := false
	var start_z: int = clampi(int(res.door_world_pos.z) + 18, origin.z + 4, origin.z + lot.z - 5)
	var target_z: int = int(res.door_world_pos.z) - 8
	var max_frames := 120
	if res.anchors.has(&"gate_south") and res.anchors.has(&"gate_north"):
		start_z = (res.anchors[&"gate_south"] as Vector3i).z
		target_z = (res.anchors[&"gate_north"] as Vector3i).z
		max_frames = 220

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
	print("\n[Gate S5] Live Physics Collision, Slot Drops, Door/Gate/Aqueduct/Step Walkthrough & Stair Sweeps (18/18)")
	for i in M12GrandSacredBuilder.ALL_TYPES.size():
		var stype := M12GrandSacredBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 5000 + i * 7, &"temperate_meadow")
		var sw := await _physics_sweep_structure(b.vol, b.res, true)
		var ok: bool = sw.missing_cols == 0 and sw.falls == 0 and sw.drop_errors == 0 and sw.walk_arrived and sw.stair_fails == 0
		_check(ok, "S5 Phys %-18s" % stype, "cov=%d/%d drops=%d(err=%d) arrived=%s stairs=%d/%d(m=%d) falls=%d%s" % [
			sw.cols_tested - sw.missing_cols, sw.cols_tested, sw.drops_tested, sw.drop_errors, sw.walk_arrived,
			sw.stair_passes, sw.stair_passes + sw.stair_fails, sw.stair_mantles, sw.falls,
			(" " + str(sw.notes)) if not sw.notes.is_empty() else ""])

	# Negative Control S5: Omitting collision MUST fail coverage & drop sweep!
	var b_nc := _build_isolated(&"citadel", 5000, &"temperate_meadow")
	var sw_nc := await _physics_sweep_structure(b_nc.vol, b_nc.res, false)
	var neg_ok: bool = sw_nc.missing_cols > 0 and sw_nc.falls > 0
	_check(neg_ok, "S5 NegControl: omitting collision fails coverage & falls", "miss=%d falls=%d" % [sw_nc.missing_cols, sw_nc.falls])


# ===================================================================== Gate S6: Biomes, Palette Cap, Multi-Pack Coexistence & Lint

func _gate_s6_biomes_chronicle_and_lint() -> void:
	print("\n[Gate S6] Biome Differentiation (6 Biomes), Palette < 255, M4+M5+M7+M8+M12 Coexistence, Chronicle & Static Lint")
	var biome_hashes := {}
	var biome_mats := {}
	for biome: StringName in M4BiomeData.M4_BIOMES:
		var prof := M12GrandSacredBuilder.m12_profile(biome)
		var n_entries: int = (prof.palette.get("_entries") as Array).size()
		var bc := _build_isolated(&"temple_citadel", 6001, biome)
		var w := _audit_walkability(bc.vol, bc.res, bc.res.palette)
		var msig := "%s|%s|%s|%s|%s" % [prof.wall_mode, prof.roof_style, prof.materials.timber, prof.materials.plaster, prof.materials.roof]
		biome_hashes[bc.res.hash] = true
		biome_mats[msig] = true
		_digest_ctx.update(("bm|%s|%s|%d\n" % [biome, bc.res.hash, n_entries]).to_utf8_buffer())
		var ok: bool = n_entries <= 225 and bool(w.ok) and not (prof.biome_json as Dictionary).is_empty()
		_check(ok, "S6 Biome %-18s" % biome, "pal=%d/255 (<=225) walk=%s mat=%s" % [n_entries, w.ok, msig])

	_check(biome_hashes.size() == M4BiomeData.M4_BIOMES.size(), "S6: All 6/6 biomes produce pairwise distinct temple_citadel hashes", "unique=%d/6" % biome_hashes.size())
	_check(biome_mats.size() == M4BiomeData.M4_BIOMES.size(), "S6: All 6/6 biomes have distinct material signatures", "unique=%d/6" % biome_mats.size())

	# Multi-biome shared VoxelVolume safety across ALL 6/6 biomes in 2 orders (< 255, 0 dropped groups)!
	var shared_vol := VoxelVolume.new()
	shared_vol.create(Vector3i(780, 180, 140))
	var bc_id := -1
	var bc_col_before := Color.BLACK
	var missing_6 := 0
	for bi in M4BiomeData.M4_BIOMES.size():
		var bm := M4BiomeData.M4_BIOMES[bi]
		M12GrandSacredBuilder.build(M12GrandSacredBuilder.plan_for({type = &"holy_well", seed = 71 + bi}, {biome = bm}), shared_vol, Vector3i(4 + bi * 124, 16, 8))
		var act: VoxelPalette = shared_vol.get_meta(&"m4_palette")
		if bi == 0:
			bc_id = act.groups[&"buttercup"][0]
			bc_col_before = act.color_of(bc_id)
		var bprof := M12GrandSacredBuilder.m12_profile(bm)
		for gn: StringName in bprof.palette.groups:
			if gn == &"dwater":
				if bi > 0 and not act.groups.has(StringName("dwater_" + String(bm))):
					missing_6 += 1
			elif not act.groups.has(gn):
				missing_6 += 1
	var pal_after: VoxelPalette = shared_vol.get_meta(&"m4_palette")
	var shared_n: int = (pal_after.get("_entries") as Array).size()

	var shared_alt := VoxelVolume.new()
	shared_alt.create(Vector3i(780, 180, 140))
	var alt_order: Array[StringName] = [&"mixed_forest", &"lakeland", &"deepwood", &"pine_upland", &"underdeep", &"temperate_meadow"]
	for bi in alt_order.size():
		var bm: StringName = alt_order[bi]
		M12GrandSacredBuilder.build(M12GrandSacredBuilder.plan_for({type = &"holy_well", seed = 81 + bi}, {biome = bm}), shared_alt, Vector3i(4 + bi * 124, 16, 8))
		var act_a: VoxelPalette = shared_alt.get_meta(&"m4_palette")
		var bprof_a := M12GrandSacredBuilder.m12_profile(bm)
		for gn: StringName in bprof_a.palette.groups:
			if gn == &"dwater":
				if bi > 0 and not act_a.groups.has(StringName("dwater_" + String(bm))):
					missing_6 += 1
			elif not act_a.groups.has(gn):
				missing_6 += 1
	var alt_n: int = ((shared_alt.get_meta(&"m4_palette") as VoxelPalette).get("_entries") as Array).size()
	var multi_ok: bool = bc_col_before.is_equal_approx(pal_after.color_of(bc_id)) and shared_n < 255 and alt_n < 255 and missing_6 == 0
	_check(multi_ok, "S6: Multi-biome shared VoxelVolume (ALL 6/6 biomes, 2 orders) < 255 & preserves IDs", "canon=%d/255 alt=%d/255 missing=%d" % [shared_n, alt_n, missing_6])

	# M4 + M5 + M7 + M8Town + M8City + M12 coexistence on ONE shared VoxelVolume!
	var coex_vol := VoxelVolume.new()
	coex_vol.create(Vector3i(820, 192, 160))
	M4StructureBuilder.build(M4StructureBuilder.plan_for({type = &"granary", seed = 101}, {biome = &"temperate_meadow"}), coex_vol, Vector3i(8, 16, 8))
	var pal_m4: VoxelPalette = coex_vol.get_meta(&"m4_palette")
	var m4_bc_id: int = pal_m4.groups[&"buttercup"][0]
	var m4_bc_col: Color = pal_m4.color_of(m4_bc_id)
	M5StructureBuilder.build(M5StructureBuilder.plan_for({type = &"gallows", seed = 202, gore_level = &"full"}, {biome = &"temperate_meadow"}), coex_vol, Vector3i(126, 16, 8))
	M7StructureBuilder.build(M7StructureBuilder.plan_for({type = &"bakery", seed = 252}, {biome = &"temperate_meadow"}), coex_vol, Vector3i(240, 16, 8))
	M8TownStructureBuilder.build(M8TownStructureBuilder.plan_for({type = &"cistern", seed = 282}, {biome = &"temperate_meadow"}), coex_vol, Vector3i(370, 16, 8))
	M8CityStructureBuilder.build(M8CityStructureBuilder.plan_for({type = &"hermitage", seed = 303}, {biome = &"temperate_meadow"}), coex_vol, Vector3i(510, 16, 8))
	var m12_res := M12GrandSacredBuilder.build(M12GrandSacredBuilder.plan_for({type = &"citadel", seed = 404}, {biome = &"temperate_meadow"}), coex_vol, Vector3i(640, 16, 8))
	var pal_coex: VoxelPalette = coex_vol.get_meta(&"m4_palette")
	var coex_n: int = (pal_coex.get("_entries") as Array).size()
	var coex_ok: bool = m4_bc_col.is_equal_approx(pal_coex.color_of(m4_bc_id)) and pal_coex.groups.has(&"gore") and pal_coex.groups.has(&"copper") and pal_coex.groups.has(&"marble") and coex_n < 255 and not String(m12_res.hash).is_empty()
	_check(coex_ok, "S6: M4 + M5 + M7 + M8(Town+City) + M12 coexistence on shared VoxelVolume preserves IDs & stays < 255", "entries=%d/255" % coex_n)

	# Chronicle SiteDescriptor & Adversarial Edge Cases
	var p_chr := M12GrandSacredBuilder.plan_for({id = 17, type = &"citadel", plan_seed = 654321, lot = [0, 0, 12, 12], condition = 80},
			{biome = &"temperate_meadow", culture = 0, facing = Vector3i(1, 0, 0)})
	var p_cmap := M12GrandSacredBuilder.plan_for({type = &"citadel", seed = 77}, {biome = &"temperate_meadow", culture = 3, culture_map = {3: &"fjordfolk"}})
	var chr_ok: bool = p_chr.culture == &"hearthfolk" and p_chr.seed == 654321 and p_chr.facing == Vector3i(1, 0, 0) and p_cmap.culture == &"fjordfolk"
	_check(chr_ok, "S6: Chronicle SiteDescriptor int-culture & culture_map compat", "culture=%s mapped=%s" % [p_chr.culture, p_cmap.culture])

	var adv_ok := M12GrandSacredBuilder.build(p_chr, null, Vector3i.ZERO).is_empty() and M12GrandSacredOps.place(&"aqueduct_double_arch", null, pal_coex, Vector3i.ZERO).is_empty()
	var p_bad := M12GrandSacredBuilder.plan_for({type = &"bogus", seed = null, condition = "bad", gore_level = {}, lot_size = [0, 0]}, {biome = &"mars"})
	if p_bad.type != &"citadel" or p_bad.biome != &"temperate_meadow" or p_bad.gore_level != &"low":
		adv_ok = false
	_check(adv_ok, "S6: Adversarial edge cases (null volume, bad JSON fields, degenerate lot_size)", "ok=%s" % adv_ok)

	# Static Hygiene Lint across owned M12 scripts (including 0 to_dict/from_dict for save_audit!)
	var files: Array[String] = [
		ProjectSettings.globalize_path("res://world/structures/m12_grand_sacred_ops.gd"),
		ProjectSettings.globalize_path("res://world/structures/m12_grand_sacred_builder.gd"),
	]
	var rng_re := RegEx.new()
	rng_re.compile("\\b(randf|randi|randf_range|randi_range|randomize|randfn|RandomNumberGenerator|KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\\b")
	var dict_re := RegEx.new()
	dict_re.compile("\\bfunc\\s+(to_dict|from_dict)\\b")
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
				hits.append("%s:%d forbidden RNG/KEY/MOUSE" % [fp.get_file(), idx + 1])
			if dict_re.search(ln) != null:
				hits.append("%s:%d forbidden to_dict/from_dict" % [fp.get_file(), idx + 1])
			for pat: String in forbidden:
				if ln.find(pat) >= 0:
					hits.append("%s:%d matched '%s'" % [fp.get_file(), idx + 1, pat])
	_check(hits.is_empty(), "S6 Static Lint: 0 singletons, 0 raw KEY/MOUSE, 0 unseeded RNG, 0 var_to_bytes & 0 to_dict/from_dict", "0 hits" if hits.is_empty() else "; ".join(hits))
