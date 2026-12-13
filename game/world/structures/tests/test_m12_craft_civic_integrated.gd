extends SceneTree
## Integrated Headless Gate Suite + Negative Controls for M12 Pack A Structures
## (18 Craft, Commerce, Rural & Urban Civic types, 18 reusable M12CraftCivicOps, 6 canonical biomes).
##
## Run TWICE for bit-identical determinism proof (Windows PowerShell 5.1):
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/structures/tests/test_m12_craft_civic_integrated.gd
##
## Gates verified (each with positive + negative-control assertions):
##   G1. Data Contract & Determinism: exact 18 M12 Pack A types verified against data/structures/_index.json
##       and data/structures/types/{commerce,craft,rural,urban_civic}.json, 18/18 built, 18/18 pairwise
##       distinct hashes, same-seed identical, seed-flip distinct, build_type() & build(plan, world, pal)
##       API compat, aliases, wealth (poor/common/wealthy) & condition (<60).
##   G2. Walkability, H1/H4 (>=32), D1 Doorways (>=12x32), S1-S7 Stairs & 100% can_stand_exact Slots
##       across all 18 types (+ negative controls: low headroom <32, blocked slot, blocked stair).
##   G3. Geometry & Containment: 0 floating voxels across 18/18 M12CraftCivicOps (+Z/+X rot_diff) & all
##       18 types x 4 cardinal facings (72 builds, 4/4 distinct hashes), 0 lot overflow, custom lot
##       clipping, dirty_clear, matte cloth check (+ negative controls: floating voxel, lot overflow).
##   G4. Multi-Biome Variation (all 6 canonical biomes), Palette < 255, shared VoxelVolume coexistence
##       (6 biomes + M4 + M5 + M7 + M8 + M12 < 255), Chronicle SiteDescriptor & Static Lint
##       (+ negative control: duplicate biome caught!).
##   G5. Live RigActor Physics Collision & Walkthrough across ALL 18 types + 6 biome pairs: 0 missing
##       collision columns, 0 falls, 0 drop errors, doorway walkthrough arrival, 5-offset UP/DOWN stair
##       sweeps (0 air mantles) (+ negative control: omitting collision fails!).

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
	print("=== M12 PACK A CRAFT, COMMERCE, RURAL & URBAN CIVIC SUITE (18 TYPES, 18 OPS, G1-G5) ===")

	_gate_g1_contract_and_determinism()
	_gate_g2_walkability_and_slots()
	_gate_g3_ops_facings_and_containment()
	_gate_g4_biomes_coexistence_and_lint()
	await _gate_g5_live_physics_walkthrough()

	var elapsed := Time.get_ticks_msec() - t0
	var digest_hex := _digest_ctx.finish().hex_encode()
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("=== M12 PACK A STRUCTURES SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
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
	var plan := M12CraftCivicBuilder.plan_for(bdict, cdict)
	var box := _make_volume_for(plan)
	var res := M12CraftCivicBuilder.build(plan, box.vol, box.origin)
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
	var ys := maxi(y0, ground_y_max)
	if ys >= y1:
		return {solid_total = 0, grounded = 0, floating = 0, sample = []}
	var sx := x1 - x0
	var sy := y1 - ys
	var sz := z1 - z0
	var n := sx * sy * sz
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var solid_above := 0
	var stride_z := sx
	var stride_y := sx * sz

	for y in range(ys, y1):
		var vy := y * vsz_z
		var ly_off := (y - ys) * stride_y
		var grounded_layer := y <= ground_y_max
		for z in range(z0, z1):
			var row_v := vsx * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				var id := data[x + row_v]
				if id == 0 or solid[id] == 0:
					continue
				var idx := lz_off + (x - x0)
				is_s[idx] = 1
				if grounded_layer:
					visited[idx] = 1
				else:
					solid_above += 1

	var q := PackedInt32Array()
	q.resize(solid_above)
	var q_tail := 0
	if ys <= ground_y_max and sy > 1:
		for idx in stride_y:
			if is_s[idx] == 1:
				var up := idx + stride_y
				if is_s[up] == 1 and visited[up] == 0:
					visited[up] = 1
					q[q_tail] = up
					q_tail += 1

	var head := 0
	while head < q_tail:
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var ly := idx / stride_y
		var lz := rem / stride_z
		var lx := rem % stride_z
		if lx > 0:
			var ni := idx - 1
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if lx + 1 < sx:
			var ni := idx + 1
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if lz > 0:
			var ni := idx - stride_z
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if lz + 1 < sz:
			var ni := idx + stride_z
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if ly > 0:
			var ni := idx - stride_y
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if ly + 1 < sy:
			var ni := idx + stride_y
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1

	var floating := solid_above - q_tail
	var sample: Array = []
	if floating > 0:
		for idx in range(stride_y if ys <= ground_y_max else 0, n):
			if is_s[idx] == 1 and visited[idx] == 0:
				sample.append(Vector3i(x0 + ((idx % stride_y) % stride_z), ys + (idx / stride_y), z0 + ((idx % stride_y) / stride_z)))
				if sample.size() >= 8:
					break
	return {solid_total = solid_above, grounded = q_tail, floating = floating, sample = sample}


func _check_containment(vol: VoxelVolume, origin: Vector3i, lot: Vector3i) -> Dictionary:
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var sample: Array = []
	var y_lo := origin.y - M12CraftCivicBuilder.GROUND_PAD_DEPTH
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
	var cw := _CapsuleWalk.new(vol, solid, Vector3i(origin.x + 1, origin.y - 8, origin.z + 1), Vector3i(origin.x + lot.x - 1, max_y, origin.z + lot.z - 1), _offs)

	var dpos: Vector3i = res.door_world_pos
	var dfac: Vector3i = res.door_facing
	var approach := Vector3i(
		clampi(dpos.x + dfac.x * 18, origin.x + 5, origin.x + lot.x - 6),
		origin.y,
		clampi(dpos.z + dfac.z * 18, origin.z + 5, origin.z + lot.z - 6))
	var reach := cw.flood(approach)

	var violations: Array[String] = []
	var floor_stats := {}
	var min_headroom := 999

	# D1: Doorway clear opening width >= 12 & height >= 32 at door_world_pos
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


# ===================================================================== Gate G1: Data Contract & Determinism

func _gate_g1_contract_and_determinism() -> void:
	print("\n[Gate G1] Data Contract (18 M12 Pack A Types vs _index.json & types/*.json) & Determinism")
	var ddir := DataRoot.dir()
	var idx_json: Variant = JSON.parse_string(FileAccess.get_file_as_string(ddir.path_join("structures/_index.json")))
	var reg_map := {}
	if idx_json is Dictionary:
		for rec: Variant in idx_json.get("registry", []):
			if rec is Dictionary:
				reg_map[StringName(String(rec.id))] = rec

	# Also cross-check against each group JSON file!
	var types_map := {}
	for gf: String in ["commerce", "craft", "rural", "urban_civic"]:
		var tj: Variant = JSON.parse_string(FileAccess.get_file_as_string(ddir.path_join("structures/types/%s.json" % gf)))
		if tj is Dictionary:
			for rec: Variant in tj.get("types", []):
				if rec is Dictionary:
					types_map[StringName(String(rec.id))] = rec

	var contract_ok := M12CraftCivicBuilder.ALL_TYPES.size() == 18
	var mismatch: Array[String] = []
	for stype: StringName in M12CraftCivicBuilder.ALL_TYPES:
		if not reg_map.has(stype) or not types_map.has(stype):
			contract_ok = false
			mismatch.append("missing:%s" % stype)
			continue
		var rec: Dictionary = reg_map[stype]
		var trec: Dictionary = types_map[stype]
		if String(rec.rollout) != "M12" or String(trec.rollout) != "M12":
			contract_ok = false
			mismatch.append("rollout:%s=%s/%s" % [stype, rec.rollout, trec.rollout])
		var p := M12CraftCivicBuilder.plan_for({type = stype, seed = 101})
		if String(p.group) != String(rec.group) or String(p.role) != String(rec.role) or String(p.group) != String(trec.group):
			contract_ok = false
			mismatch.append("meta:%s(%s/%s vs %s/%s)" % [stype, p.group, p.role, rec.group, rec.role])
	_check(contract_ok, "G1: Exact 18/18 M12 Pack A types match _index.json & types/*.json rollout/group/role", "18/18 ok" if contract_ok else str(mismatch))

	var unique_hashes := {}
	for i in M12CraftCivicBuilder.ALL_TYPES.size():
		var stype := M12CraftCivicBuilder.ALL_TYPES[i]
		var s := 1000 + i * 29
		var a := _build_isolated(stype, s)
		var b := _build_isolated(stype, s)
		var c := _build_isolated(stype, s + 1)
		var same: bool = a.res.hash == b.res.hash
		var diff: bool = a.res.hash != c.res.hash
		unique_hashes[a.res.hash] = true
		_digest_ctx.update(("det|%s|%s\n" % [stype, a.res.hash]).to_utf8_buffer())
		_check(same and diff, "G1 Det %-16s" % stype, "same=%s flip_diff=%s hash=%s" % [same, diff, String(a.res.hash).substr(0, 12)])

	_check(unique_hashes.size() == 18, "G1: All 18/18 M12 Pack A types produce pairwise distinct hashes", "unique=%d/18" % unique_hashes.size())

	# Convenience API parity: build_type(type_id, spec, world, pal, seed) AND build(plan, world, pal)!
	var p_bt := M12CraftCivicBuilder.plan_for({type = &"covered_bazaar", seed = 777}, {biome = &"temperate_meadow"})
	var box_a := _make_volume_for(p_bt)
	var box_b := _make_volume_for(p_bt)
	var box_c := _make_volume_for(p_bt)
	var r_a := M12CraftCivicBuilder.build(p_bt, box_a.vol, box_a.origin)
	var r_b := M12CraftCivicBuilder.build_type(&"covered_bazaar", {biome = &"temperate_meadow"}, box_b.vol, null, 777, box_b.origin)
	var r_c := M12CraftCivicBuilder.build(p_bt, box_c.vol, M4BiomeData.profile(&"temperate_meadow").palette, box_c.origin)
	_check(r_a.hash == r_b.hash and r_a.hash == r_c.hash, "G1: build_type() & build(plan, world, pal) match plan_for()+build() bit-identically", String(r_a.hash).substr(0, 12))

	# Aliases, wealth & condition variation
	var alias_ok := true
	var canon_hash_cache := {}
	for ak: StringName in M12CraftCivicBuilder.TYPE_ALIASES:
		var canon: StringName = M12CraftCivicBuilder.TYPE_ALIASES[ak]
		var ba := _build_isolated(ak, 505)
		if not canon_hash_cache.has(canon):
			canon_hash_cache[canon] = _build_isolated(canon, 505).res.hash
		if ba.res.hash != canon_hash_cache[canon] or ba.res.type != canon:
			alias_ok = false
	_check(alias_ok, "G1: All %d type aliases resolve bit-identically" % M12CraftCivicBuilder.TYPE_ALIASES.size())

	var w_poor := _build_isolated(&"printing_house", 808, &"temperate_meadow", &"", {wealth = &"poor"})
	var w_comm := _build_isolated(&"printing_house", 808, &"temperate_meadow", &"", {wealth = &"common"})
	var w_rich := _build_isolated(&"printing_house", 808, &"temperate_meadow", &"", {wealth = &"wealthy"})
	var c_worn := _build_isolated(&"printing_house", 808, &"temperate_meadow", &"", {condition = 30})
	var wc_ok: bool = w_poor.res.hash != w_comm.res.hash and w_comm.res.hash != w_rich.res.hash and w_poor.res.hash != w_rich.res.hash and c_worn.res.hash != w_comm.res.hash
	_check(wc_ok, "G1: wealth (poor/common/wealthy) & condition (30 vs 100) vary builds", "4/4 distinct=%s" % wc_ok)


# ===================================================================== Gate G2: Walkability, H1/H4, D1, Stairs & Exact Slots

func _gate_g2_walkability_and_slots() -> void:
	print("\n[Gate G2] Walkability, H1/H4 >= 32, D1 Doorways, S1-S7 Stairs & 100% can_stand_exact Slots (18 Types)")
	for i in M12CraftCivicBuilder.ALL_TYPES.size():
		var stype := M12CraftCivicBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 2000 + i * 17, &"temperate_meadow")
		var res: Dictionary = b.res
		var w := _audit_walkability(b.vol, res, res.palette)
		var detail := "floors=%s stairs=%d slots=%d/%d head>=%d%s" % [
			str(w.floors), res.stair_links.size(), w.slots_ok, w.slots_total, w.min_headroom,
			(" ERRS=" + str(w.violations)) if not w.ok else ""]
		_check(w.ok, "G2 Walk %-16s" % stype, detail)

	# Negative Control G2a: Lowered ceiling (<32) MUST FAIL!
	var b_lh := _build_isolated(&"covered_bazaar", 2101)
	var lh_slot: Vector3i = b_lh.res.room_slots.hall[0].pos
	b_lh.vol.set_voxel(lh_slot.x, lh_slot.y + 27, lh_slot.z, b_lh.res.palette.groups[&"stone"][0])
	var w_lh := _audit_walkability(b_lh.vol, b_lh.res, b_lh.res.palette)
	_check(not w_lh.ok and w_lh.min_headroom == 27, "G2 NegControl: lowered ceiling (<32) caught", "min_headroom=%d" % w_lh.min_headroom)

	# Negative Control G2b: Blocked room slot MUST FAIL can_stand_exact!
	var b_bs := _build_isolated(&"goldsmith", 2102)
	var bs_pos: Vector3i = b_bs.res.room_slots.vault[0].pos
	b_bs.vol.fill_box(bs_pos, bs_pos + Vector3i(2, 10, 2), b_bs.res.palette.groups[&"stone"][0])
	var w_bs := _audit_walkability(b_bs.vol, b_bs.res, b_bs.res.palette)
	_check(not w_bs.ok, "G2 NegControl: blocked slot caught by can_stand_exact", str(w_bs.violations.slice(0, 2)))

	# Negative Control G2c: Blocked stair MUST FAIL!
	var b_st := _build_isolated(&"theatre", 2103)
	var sl0: Dictionary = b_st.res.stair_links[0]
	var sf: Vector3i = sl0.foot
	for y in range(sf.y, sf.y + 36):
		for z in range(sf.z - 8, sf.z + 9):
			for x in range(sf.x + 2, sf.x + 12):
				b_st.vol.set_voxel(x, y, z, b_st.res.palette.groups[&"stone"][0])
	var w_st := _audit_walkability(b_st.vol, b_st.res, b_st.res.palette)
	_check(not w_st.ok, "G2 NegControl: blocked theatre stair caught", str(w_st.violations.slice(0, 2)))


# ===================================================================== Gate G3: 18 Ops, 18x4 Cardinal Facings, Floaters & Containment

func _gate_g3_ops_facings_and_containment() -> void:
	print("\n[Gate G3] 18 M12CraftCivicOps + All 18 Types x 4 Cardinal Facings (72 Builds: 0 Floaters, 0 Overflow, Matte Cloth)")
	var prof := M4BiomeData.profile(&"temperate_meadow")
	var pal: VoxelPalette = prof.palette
	var solid := _solid_table(pal)

	# 1. All 18 standalone ops: 0 floaters in +Z & +X, distinct rotated hashes!
	for op_name: StringName in M12CraftCivicOps.OP_NAMES:
		var vol := VoxelVolume.new()
		vol.create(Vector3i(128, 96, 128))
		pal.apply_to(vol)
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(127, 15, 127), pal.groups[&"dirt"][0])
		var rz := M12CraftCivicOps.place(op_name, vol, pal, Vector3i(64, 16, 64), {facing = Vector3i(0, 0, 1), materials = prof.materials, seed = 42})
		var flz := _check_floating(vol, solid, 0, 128, 0, 96, 0, 128, 15)
		var hz := _hash_volume(vol)

		var volx := VoxelVolume.new()
		volx.create(Vector3i(128, 96, 128))
		pal.apply_to(volx)
		volx.fill_box(Vector3i(0, 0, 0), Vector3i(127, 15, 127), pal.groups[&"dirt"][0])
		var rx := M12CraftCivicOps.place(op_name, volx, pal, Vector3i(64, 16, 64), {facing = Vector3i(1, 0, 0), materials = prof.materials, seed = 42})
		var flx := _check_floating(volx, solid, 0, 128, 0, 96, 0, 128, 15)
		var hx := _hash_volume(volx)

		var ok: bool = rz.voxels > 20 and rx.voxels > 20 and flz.floating == 0 and flx.floating == 0 and hz != hx
		_digest_ctx.update(("op|%s|%s|%s\n" % [op_name, hz, hx]).to_utf8_buffer())
		_check(ok, "G3 Op  %-24s" % op_name, "vox=%d float(+Z)=%d float(+X)=%d rot_diff=%s%s" % [
			rz.voxels, flz.floating, flx.floating, hz != hx, (" sample=" + str(flz.sample)) if flz.floating > 0 else ""])

	# 2. All 18 structures x 4 cardinal facings (+Z, -Z, +X, -X = 72 builds): 0 floaters, 0 overflow, 4/4 distinct!
	var facings: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]
	for i in M12CraftCivicBuilder.ALL_TYPES.size():
		var stype := M12CraftCivicBuilder.ALL_TYPES[i]
		var hashes := {}
		var fl_sum := 0
		var out_sum := 0
		var fac_match := true
		var fl_sample: Array = []
		var out_sample: Array = []
		for fac: Vector3i in facings:
			var b := _build_isolated(stype, 3000 + i * 13, &"temperate_meadow", &"", {facing = fac})
			var s_tbl := _solid_table(b.res.palette)
			var fl := _check_floating(b.vol, s_tbl, b.origin.x, b.origin.x + b.res.lot_size.x,
					b.origin.y - M12CraftCivicBuilder.GROUND_PAD_DEPTH, b.origin.y + b.res.lot_size.y,
					b.origin.z, b.origin.z + b.res.lot_size.z, b.origin.y - 1)
			var cont := _check_containment(b.vol, b.origin, b.res.lot_size)
			fl_sum += fl.floating
			out_sum += cont.outside
			if fl.floating > 0 and fl_sample.is_empty():
				fl_sample = fl.sample
			if cont.outside > 0 and out_sample.is_empty():
				out_sample = cont.sample
			if b.res.door_facing != fac:
				fac_match = false
			hashes[b.res.hash] = true
			_digest_ctx.update(("s4|%s|%s|%s\n" % [stype, fac, b.res.hash]).to_utf8_buffer())
		var ok := fl_sum == 0 and out_sum == 0 and fac_match and hashes.size() == 4
		_check(ok, "G3 4-Way %-14s" % stype, "hashes=%d/4 float=%d out=%d%s%s" % [
			hashes.size(), fl_sum, out_sum,
			(" fl=" + str(fl_sample)) if fl_sum > 0 else "",
			(" out=" + str(out_sample)) if out_sum > 0 else ""])

	# 3. Custom smaller lot_size containment + dirty pre-filled volume clear!
	var small_out := 0
	for stype: StringName in [&"covered_bazaar", &"theatre", &"shipyard", &"glassworks"]:
		var plan := M12CraftCivicBuilder.plan_for({type = stype, seed = 909, lot_size = Vector3i(72, 96, 72)}, {biome = &"temperate_meadow"})
		var vol := VoxelVolume.new()
		vol.create(Vector3i(128, 128, 128))
		var orig := Vector3i(28, 16, 28)
		M12CraftCivicBuilder.build(plan, vol, orig)
		small_out += _check_containment(vol, orig, Vector3i(72, 96, 72)).outside
	_check(small_out == 0, "G3: Custom smaller lot_size (72x96x72) strict containment", "outside=%d" % small_out)

	var dirty_ok := true
	for stype: StringName in [&"covered_bazaar", &"printing_house", &"dyeworks", &"quarry", &"dovecote", &"theatre"]:
		var plan := M12CraftCivicBuilder.plan_for({type = stype, seed = 919}, {biome = &"temperate_meadow"})
		var box := _make_volume_for(plan)
		var p_tmp: VoxelPalette = M4BiomeData.profile(&"temperate_meadow").palette
		p_tmp.apply_to(box.vol)
		box.vol.fill_box(Vector3i(0, 0, 0), Vector3i(box.size.x - 1, box.origin.y + 22, box.size.z - 1), p_tmp.groups[&"dirt"][0])
		var res := M12CraftCivicBuilder.build(plan, box.vol, box.origin)
		var w := _audit_walkability(box.vol, res, res.palette)
		if not w.ok:
			dirty_ok = false
	_check(dirty_ok, "G3: dirty_volume_clear verified across 6 M12 structures", "ok=%s" % dirty_ok)

	# 4. Matte non-swaying cloth check (STYLE_RULES §3.4: cloth NEVER sways or glows!)
	var cloth_bad := 0
	for gname: StringName in [&"rug", &"rpaint", &"dpaint", &"canvas", &"linen", &"quilt"]:
		var entries: Array = pal.get("_entries")
		for id: int in pal.groups.get(gname, []):
			if float(entries[id][1]) > 0.0 or bool(entries[id][2]):
				cloth_bad += 1
	_check(cloth_bad == 0, "G3: Matte non-swaying cloth groups (STYLE §3.4)", "bad=%d" % cloth_bad)

	# Negative Control G3a: Synthetic floating voxel caught!
	var vneg := VoxelVolume.new()
	vneg.create(Vector3i(64, 64, 64))
	pal.apply_to(vneg)
	vneg.fill_box(Vector3i(0, 0, 0), Vector3i(63, 15, 63), pal.groups[&"dirt"][0])
	M12CraftCivicOps.printing_press(vneg, pal, Vector3i(32, 16, 32), {materials = prof.materials})
	vneg.set_voxel(32, 46, 32, pal.groups[&"stone"][0])
	var fneg := _check_floating(vneg, solid, 0, 64, 0, 64, 0, 64, 15)
	_check(fneg.floating == 1, "G3 NegControl: synthetic floating voxel caught", "floating=%d" % fneg.floating)

	# Negative Control G3b: Outside-lot voxel caught!
	var b_ct := _build_isolated(&"shanty", 3099)
	b_ct.vol.set_voxel(b_ct.origin.x - 2, b_ct.origin.y + 4, b_ct.origin.z + 10, b_ct.res.palette.groups[&"stone"][0])
	var c_neg := _check_containment(b_ct.vol, b_ct.origin, b_ct.res.lot_size)
	_check(c_neg.outside == 1, "G3 NegControl: lot overflow voxel caught", "outside=%d" % c_neg.outside)


# ===================================================================== Gate G4: Multi-Biome, Coexistence & Static Lint

func _check_biome_set_distinct(biome_list: Array[StringName], stype: StringName) -> Dictionary:
	var hashes := {}
	var mats := {}
	for bm: StringName in biome_list:
		var prof := M12CraftCivicBuilder.m12_profile(bm)
		var b := _build_isolated(stype, 6001, bm)
		hashes[b.res.hash] = true
		var msig := "%s|%s|%s|%s|%s|%s" % [prof.wall_mode, prof.roof_style, prof.masonry, prof.materials.timber, prof.materials.plaster, prof.materials.roof]
		mats[msig] = true
	return {ok = hashes.size() == biome_list.size(), unique_hashes = hashes.size(), unique_mats = mats.size()}


func _gate_g4_biomes_coexistence_and_lint() -> void:
	print("\n[Gate G4] 6-Biome Variation, Palette < 255, M4+M5+M7+M8+M12 Coexistence & Static Lint")
	var biome_hashes := {}
	var biome_mats := {}
	for biome: StringName in M4BiomeData.M4_BIOMES:
		var prof := M12CraftCivicBuilder.m12_profile(biome)
		var n_entries: int = (prof.palette.get("_entries") as Array).size()
		var bm := _build_isolated(&"printing_house", 6001, biome)
		var w := _audit_walkability(bm.vol, bm.res, bm.res.palette)
		var fl := _check_floating(bm.vol, _solid_table(bm.res.palette), bm.origin.x, bm.origin.x + bm.res.lot_size.x,
				bm.origin.y - M12CraftCivicBuilder.GROUND_PAD_DEPTH, bm.origin.y + bm.res.lot_size.y,
				bm.origin.z, bm.origin.z + bm.res.lot_size.z, bm.origin.y - 1)
		var msig := "%s|%s|%s|%s|%s" % [prof.wall_mode, prof.roof_style, prof.materials.timber, prof.materials.plaster, prof.materials.roof]
		biome_hashes[bm.res.hash] = true
		biome_mats[msig] = true
		_digest_ctx.update(("bm|%s|%s|%d\n" % [biome, bm.res.hash, n_entries]).to_utf8_buffer())
		var ok: bool = n_entries <= 225 and bool(w.ok) and fl.floating == 0
		_check(ok, "G4 Biome %-18s" % biome, "pal=%d/255 walk=%s float=%d mat=%s" % [n_entries, w.ok, fl.floating, msig])

	_check(biome_hashes.size() == 6 and biome_mats.size() == 6, "G4: All 6/6 canonical biomes distinct on printing_house", "hashes=%d/6 mats=%d/6" % [biome_hashes.size(), biome_mats.size()])

	# Negative Control G4: duplicate biome fails distinctness check!
	var dup_list: Array[StringName] = [&"temperate_meadow", &"temperate_meadow", &"pine_upland", &"lakeland", &"deepwood", &"underdeep"]
	var dup_res := _check_biome_set_distinct(dup_list, &"printing_house")
	_check(not dup_res.ok and dup_res.unique_hashes == 5, "G4 NegControl: duplicate biome fails 6-biome distinctness check", "unique=%d/6" % dup_res.unique_hashes)

	# Multi-biome shared VoxelVolume safety across ALL 6 canonical biomes (< 255, 0 clobbered IDs)!
	var shared_vol := VoxelVolume.new()
	shared_vol.create(Vector3i(720, 148, 128))
	var bc_id := -1
	var bc_col_before := Color.BLACK
	for bi in M4BiomeData.M4_BIOMES.size():
		var bm := M4BiomeData.M4_BIOMES[bi]
		M12CraftCivicBuilder.build(M12CraftCivicBuilder.plan_for({type = &"shanty", seed = 71 + bi}, {biome = bm}), shared_vol, Vector3i(4 + bi * 116, 16, 8))
		var act: VoxelPalette = shared_vol.get_meta(&"m4_palette")
		if bi == 0:
			bc_id = act.groups[&"buttercup"][0]
			bc_col_before = act.color_of(bc_id)
	var pal_after: VoxelPalette = shared_vol.get_meta(&"m4_palette")
	var shared_n: int = (pal_after.get("_entries") as Array).size()
	var max_id := shared_n - 1
	var multi_ok: bool = bc_col_before.is_equal_approx(pal_after.color_of(bc_id)) and max_id < 255
	_check(multi_ok, "G4: Multi-biome shared VoxelVolume (ALL 6/6 biomes) preserves palette IDs", "max_id=%d (<255) entries=%d/255" % [max_id, shared_n])

	# Full M12 + M4 + M5 + M7 + M8 coexistence on ONE shared VoxelVolume (< 255, 0 clobbering, ALL 5 packs & 5 biomes)!
	var coex_vol := VoxelVolume.new()
	coex_vol.create(Vector3i(680, 180, 144))
	var m12_coex := M12CraftCivicBuilder.build(M12CraftCivicBuilder.plan_for({type = &"dovecote", seed = 505}, {biome = &"deepwood"}), coex_vol, Vector3i(8, 16, 8))
	M4StructureBuilder.build(M4StructureBuilder.plan_for({type = &"granary", seed = 101}, {biome = &"temperate_meadow"}), coex_vol, Vector3i(132, 16, 8))
	M5StructureBuilder.build(M5StructureBuilder.plan_for({type = &"watchtower", seed = 202}, {biome = &"pine_upland"}), coex_vol, Vector3i(256, 16, 8))
	M7StructureBuilder.build(M7StructureBuilder.plan_for({type = &"bakery", seed = 303}, {biome = &"mixed_forest"}), coex_vol, Vector3i(380, 16, 8))
	M8TownStructureBuilder.build(M8TownStructureBuilder.plan_for({type = &"shepherd_hut", seed = 404}, {biome = &"lakeland"}), coex_vol, Vector3i(508, 16, 8))
	var pal_coex: VoxelPalette = coex_vol.get_meta(&"m4_palette")
	var coex_n: int = (pal_coex.get("_entries") as Array).size()
	_check(coex_n < 255 and not String(m12_coex.hash).is_empty(), "G4: M12 + M4 + M5 + M7 + M8 coexistence on shared VoxelVolume (<255)", "entries=%d/255" % coex_n)

	# Chronicle SiteDescriptor int-culture & adversarial resilience
	var p_chr := M12CraftCivicBuilder.plan_for({id = 11, type = &"goldsmith", plan_seed = 987654, lot = [0, 0, 8, 8], condition = 80},
			{biome = &"temperate_meadow", culture = 3, culture_map = {3: &"fjordfolk"}, facing = Vector3i(1, 0, 0)})
	var r_null := M12CraftCivicBuilder.build(p_chr, null, Vector3i.ZERO)
	var r_null_op := M12CraftCivicOps.place(&"printing_press", null, M4BiomeData.profile(&"temperate_meadow").palette, Vector3i.ZERO)
	var p_bad := M12CraftCivicBuilder.plan_for({type = &"bogus", seed = null, condition = "bad", lot_size = [0, 0]}, {biome = &"mars"})
	var chr_ok: bool = p_chr.culture == &"fjordfolk" and p_chr.seed == 987654 and r_null.is_empty() and r_null_op.is_empty() and p_bad.type == &"covered_bazaar"
	_check(chr_ok, "G4: Chronicle SiteDescriptor & adversarial null/bad-input resilience", "ok=%s" % chr_ok)

	# Static lint across ALL owned M12 Pack A scripts (0 raw keys, 0 singletons, 0 unseeded RNG, 0 var_to_bytes, 0 to_dict/from_dict)!
	var files: Array[String] = [
		ProjectSettings.globalize_path("res://world/structures/m12_craft_civic_ops.gd"),
		ProjectSettings.globalize_path("res://world/structures/m12_craft_civic_builder.gd"),
	]
	var rng_re := RegEx.new()
	rng_re.compile("\\b(randf|randi|randf_range|randi_range|randomize|randfn|RandomNumberGenerator)\\b")
	var key_re := RegEx.new()
	key_re.compile("\\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\\b")
	var ser_re := RegEx.new()
	ser_re.compile("\\bfunc\\s+(to_dict|from_dict)\\b")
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
			if key_re.search(ln) != null:
				hits.append("%s:%d raw key token" % [fp.get_file(), idx + 1])
			if ser_re.search(ln) != null:
				hits.append("%s:%d to_dict/from_dict" % [fp.get_file(), idx + 1])
			for pat: String in forbidden:
				if ln.find(pat) >= 0:
					hits.append("%s:%d matched '%s'" % [fp.get_file(), idx + 1, pat])
	_check(hits.is_empty(), "G4 Static Lint: 0 raw keys, 0 singletons, 0 unseeded RNG, 0 var_to_bytes & 0 to_dict/from_dict", "0 hits" if hits.is_empty() else "; ".join(hits))


# ===================================================================== Gate G5: Live RigActor Physics Walkthrough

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
	var bot_y := float(origin.y - M12CraftCivicBuilder.GROUND_PAD_DEPTH - 8) * VOX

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
	var kill_y := float(origin.y - M12CraftCivicBuilder.GROUND_PAD_DEPTH - 1) * VOX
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

	# Doorway walkthrough: approach outside -> walk straight through door_world_pos inside!
	var walk_arrived := false
	var start_z: int = clampi(int(res.door_world_pos.z) + 18, origin.z + 4, origin.z + lot.z - 5)
	var target_z: int = int(res.door_world_pos.z) - 8
	actor.global_position = Vector3((res.door_world_pos.x + 0.5) * VOX, (origin.y + 0.5) * VOX, float(start_z) * VOX)
	actor.velocity = Vector3.ZERO
	for _s in 6:
		actor.velocity.y -= 18.0 * (1.0 / 60.0)
		actor.move_and_slide()
		await physics_frame
	for f in 120:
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

	# Stair UP & DOWN 5-offset sweep [-3.5, -2.0, 0.0, +2.0, +3.5] (0 air mantles, 0 fails!)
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


func _gate_g5_live_physics_walkthrough() -> void:
	print("\n[Gate G5] Live RigActor Physics Collision, Slot Drops, Doorway Walkthrough & Stair Sweeps (18 Types + 6 Biomes)")
	for i in M12CraftCivicBuilder.ALL_TYPES.size():
		var stype := M12CraftCivicBuilder.ALL_TYPES[i]
		var b := _build_isolated(stype, 5000 + i * 7, &"temperate_meadow")
		var sw := await _physics_sweep_structure(b.vol, b.res, true, true)
		var ok: bool = sw.missing_cols == 0 and sw.falls == 0 and sw.drop_errors == 0 and sw.walk_arrived and sw.stair_fails == 0
		_check(ok, "G5 Phys %-16s" % stype, "cov=%d/%d drops=%d(err=%d) arrived=%s stairs=%d/%d(m=%d) falls=%d%s" % [
			sw.cols_tested - sw.missing_cols, sw.cols_tested, sw.drops_tested, sw.drop_errors, sw.walk_arrived,
			sw.stair_passes, sw.stair_passes + sw.stair_fails, sw.stair_mantles, sw.falls,
			(" " + str(sw.notes)) if not sw.notes.is_empty() else ""])

	var multi_phys_specs := [
		[&"temperate_meadow", &"covered_bazaar"],
		[&"mixed_forest",     &"dyeworks"],
		[&"pine_upland",      &"quarry"],
		[&"lakeland",         &"shipyard"],
		[&"deepwood",         &"dovecote"],
		[&"underdeep",        &"goldsmith"],
	]
	for spec: Array in multi_phys_specs:
		var b := _build_isolated(spec[1], 5200, spec[0])
		var sw := await _physics_sweep_structure(b.vol, b.res, true, false)
		var ok: bool = sw.missing_cols == 0 and sw.falls == 0 and sw.drop_errors == 0 and sw.walk_arrived
		_check(ok, "G5 BioPhys %s/%s" % [spec[0], spec[1]], "cov=%d/%d drops=%d arrived=%s falls=%d%s" % [
			sw.cols_tested - sw.missing_cols, sw.cols_tested, sw.drops_tested, sw.walk_arrived, sw.falls,
			(" " + str(sw.notes)) if not sw.notes.is_empty() else ""])

	# Negative Control G5: Omitting collision MUST fail coverage & drop sweep!
	var b_nc := _build_isolated(&"covered_bazaar", 5000, &"temperate_meadow")
	var sw_nc := await _physics_sweep_structure(b_nc.vol, b_nc.res, false, false)
	var neg_ok: bool = sw_nc.missing_cols > 0 and sw_nc.falls > 0
	_check(neg_ok, "G5 NegControl: omitting collision fails coverage & falls", "miss=%d falls=%d" % [sw_nc.missing_cols, sw_nc.falls])
