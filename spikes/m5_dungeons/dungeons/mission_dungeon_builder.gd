class_name MissionDungeonBuilder
extends RefCounted
## Spatial 3D Voxel Compiler for M5 Mission-Graph Dungeons (1/16 m Barony scale).
##
## Compiles a frozen `DungeonPlan` (produced by `MissionGraph.generate`) into a live `VoxelVolume`
## following STYLE_RULES R2.5 pass order:
##   Pass 1: Bedrock fill
##   Pass 2: Carve rooms & corridors
##   Pass 3: Builder Era dressing (walls, floors, ceilings — invariant to occupant_era!)
##   Pass 4: Builder Era architecture (stairs, ladder+rope shafts, framed doorways/gates, arches/ribs/frames/wainscot)
##   Pass 5: Hero Room Template architecture (sunken_sanctum | vault_rotunda with upper mezzanine + ladder)
##   Pass 6: Mission interactive props (key pedestals, dual puzzle switches + conduits, occupant-flavored traps)
##   Pass 7: Occupant Era overlay (barricades, campfires, cobwebs, moss/rubble, banners, cages, caches, lights)
##   Pass 8: Strict content.gore (off | low | full) pass strictly inside `dark_anchors` bounds!
##
## Determinism: zero randf()/randi(). Multiplayer: zero player singletons.

const S := 1.0 / 16.0


static func build(plan: DungeonPlan, world: Object = null, origin := Vector3i.ZERO) -> Dictionary:
	if plan == null or not (plan.rooms is Dictionary) or not plan.rooms.has(plan.entrance_room_id) or not plan.rooms.has(plan.hero_room_id) or plan.size.x <= 0 or plan.size.y <= 0 or plan.size.z <= 0:
		return {
			ok = false,
			error = "invalid_plan",
			origin = origin,
			entrance_pos = Vector3i.ZERO,
			hero_room_pos = Vector3i.ZERO,
			rooms = {},
			corridors = [],
			doors = [],
			stair_links = [],
			ladder_links = [],
			keys = [],
			puzzles = [],
			traps = [],
			loot_anchors = [],
			dark_anchors = [],
			water_pools = [],
			anchors = {},
			hash = 0,
			volume = null,
			pal = null,
			plan = plan,
		}
	var b := DungeonBuilder.new(plan)
	b.create_volume()
	var k := BedroomKit.new(b)
	var b_prof := MissionGraph.builder_profile(plan.builder_era)
	var o_prof := MissionGraph.occupant_profile(plan.occupant_era)

	# Pass 1: Solid bedrock fill.
	b.volume.fill_box(Vector3i.ZERO, plan.size - Vector3i.ONE, b.pal.groups[&"drock"][1])

	# Pass 2: Carve all rooms and corridors.
	var rkeys := plan.rooms.keys()
	rkeys.sort_custom(func(a: StringName, b_k: StringName) -> bool: return String(a) < String(b_k))
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		b.carve(r.lo, r.hi)
	for c: Dictionary in plan.corridors:
		b.carve(c.lo, c.hi)

	# Pass 3: Builder Era dressing (STRICTLY invariant to occupant_era so Gate D2 shell matches!).
	var base_moss: float = float(b_prof.moss_base)
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		b.dress(r, r.floor_style, r.ceiling_style, r.wall_style, base_moss)
	for c: Dictionary in plan.corridors:
		if not bool(c.is_stair) and not bool(c.is_ladder):
			var c_fl: StringName = b_prof.floor if not bool(c.is_loop) else &"flag"
			b.dress(c, c_fl, b_prof.ceiling, b_prof.wall, base_moss)

	# Pass 4: Compliant vertical stairs, physical ladder+rope shafts, framed doorways/gates, & Builder Era signatures.
	var built_stairs: Array = []
	for st: Dictionary in plan.stair_links:
		var res := b.build_stair_flight(
			st.corr_lo, st.corr_hi, int(st.y_lo), int(st.y_hi),
			int(st.axis), int(st.dir), int(st.going), MissionGraph.STAIR_RISE, b_prof.pillar_stone
		)
		var merged := st.duplicate()
		merged.lo = res.lo
		merged.hi = res.hi
		merged.foot = res.foot
		merged.top = res.top
		merged.width = res.width
		merged.risers = res.risers
		merged.rise = res.rise
		merged.min_headroom = res.min_headroom
		built_stairs.append(merged)

	var built_ladders: Array = []
	for ld: Dictionary in plan.ladder_links:
		if not bool(ld.get("is_mezzanine", false)):
			var l_res := _build_ladder_shaft(b, ld, b_prof)
			built_ladders.append(l_res)
		else:
			built_ladders.append(ld.duplicate(true))

	for d: Dictionary in plan.doors:
		_build_doorway(b, k, d, b_prof)

	# Builder Era room architecture (columns, vault ribs, mine frames, wainscot, wall sconces).
	for rid: StringName in rkeys:
		if rid == &"hero_vault":
			continue
		var r: Dictionary = plan.rooms[rid]
		_apply_builder_era_room(b, k, plan, r, b_prof)

	# Pass 5: Hero Room Template architecture (sunken_sanctum vs vault_rotunda).
	var water_pools: Array = []
	var hr: Dictionary = plan.rooms[&"hero_vault"]
	var hero_pos: Vector3i = plan.hero_room_pos
	if plan.hero_template == &"sunken_sanctum":
		hero_pos = _build_hero_sunken_sanctum(b, k, plan, hr, b_prof, water_pools)
	else:
		hero_pos = _build_hero_vault_rotunda(b, k, plan, hr, b_prof, built_ladders)

	# Keep entrance_pos standing capsule verified clear.
	var ent_pos := _ensure_clear_standing_pos(b, plan.entrance_pos, plan.rooms[&"entrance"])

	# Pass 6: Mission interactive props (Key pedestals, Dual puzzle switches + conduits, Traps).
	_build_keys(b, plan)
	_build_puzzles(b, plan)
	_build_traps(b, plan)

	# Pass 7: Layer 2 — Occupant Era overlay (visibly transforms the SAME builder shell!).
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		_apply_occupant_era_room(b, k, plan, r, b_prof, o_prof, ent_pos, hero_pos)

	# Re-verify hero_pos & ent_pos after occupant overlay.
	hero_pos = _ensure_clear_standing_pos(b, hero_pos, hr)
	ent_pos = _ensure_clear_standing_pos(b, ent_pos, plan.rooms[&"entrance"])

	# Pass 8: Strict content.gore pass — writes ONLY inside `plan.dark_anchors` bounding boxes!
	for da: Dictionary in plan.dark_anchors:
		_apply_dark_anchor(b, plan, da, plan.gore_level)

	# Optional stamp into C++ VoxelWorld (handles empty VoxelWorld & aligned/unaligned origins cleanly).
	if world != null:
		if world.has_method(&"write_back_volume") and world.has_method(&"import_volume"):
			var id_map := PackedInt32Array()
			id_map.resize(256)
			for i in 256:
				id_map[i] = i
			if (origin.x % 64 == 0) and (origin.y % 64 == 0) and (origin.z % 64 == 0):
				world.call(&"import_volume", b.volume, origin, id_map)
			else:
				var stats: Dictionary = world.call(&"get_stats")
				if int(stats.get("sections", 0)) == 0:
					var sec_lo := Vector3i(floori(float(origin.x) / 64.0) * 64, floori(float(origin.y) / 64.0) * 64, floori(float(origin.z) / 64.0) * 64)
					var end_p := origin + plan.size - Vector3i.ONE
					var sec_hi := Vector3i((floori(float(end_p.x) / 64.0) + 1) * 64, (floori(float(end_p.y) / 64.0) + 1) * 64, (floori(float(end_p.z) / 64.0) + 1) * 64)
					var blank := VoxelVolume.new()
					blank.create(Vector3i(64, 64, 64))
					world.call(&"import_volume", blank, sec_lo, id_map)
					var far_sec := sec_hi - Vector3i(64, 64, 64)
					if far_sec != sec_lo:
						world.call(&"import_volume", blank, far_sec, id_map)
				world.call(&"write_back_volume", b.volume, origin, id_map)

	var vhash := _hash_volume(b.volume)
	var out_rooms := _offset_rooms(plan.rooms, origin)
	var out_corridors := _offset_corridors(plan.corridors, origin)
	var out_doors := _offset_doors(plan.doors, origin)
	var out_stairs := _offset_stairs(built_stairs, origin)
	var out_ladders := _offset_ladders(built_ladders, origin)
	var out_keys := _offset_pos_list(plan.keys, origin)
	var out_puzzles := _offset_puzzles(plan.puzzles, origin)
	var out_traps := _offset_traps(plan.traps, origin)
	var out_loot := _offset_pos_list(plan.loot_anchors, origin)
	var out_dark := _offset_dark(plan.dark_anchors, origin)
	var out_water := _offset_water(water_pools, origin)
	var out_anchors := _offset_anchors(b.anchors, origin)

	return {
		origin = origin,
		entrance_pos = ent_pos + origin,
		hero_room_pos = hero_pos + origin,
		rooms = out_rooms,
		corridors = out_corridors,
		doors = out_doors,
		stair_links = out_stairs,
		ladder_links = out_ladders,
		keys = out_keys,
		puzzles = out_puzzles,
		traps = out_traps,
		loot_anchors = out_loot,
		dark_anchors = out_dark,
		water_pools = out_water,
		anchors = out_anchors,
		hash = vhash,
		volume = b.volume,
		pal = b.pal,
		plan = plan,
	}


# ---------- voxel hashing & shell similarity helper ----------

static func _hash_volume(vol: VoxelVolume) -> int:
	if vol == null:
		return 0
	var data := vol.get_data()
	var sz := vol.get_size()
	var h: int = 1469598103934665603
	h = hash([h, sz.x, sz.y, sz.z])
	var stride := 65536
	var n := data.size()
	var off := 0
	while off < n:
		var end := mini(n, off + stride)
		h = hash([h, data.slice(off, end)])
		off = end
	return h


## Computes shared Builder Era masonry shell overlap between two volumes built on the same (seed, builder_era, hero_template).
static func measure_shell_overlap(built_a: Dictionary, built_b: Dictionary) -> Dictionary:
	if not (built_a.get("volume") is VoxelVolume) or not (built_b.get("volume") is VoxelVolume) or not (built_a.get("rooms") is Dictionary):
		return {shell_total = 0, shell_same = 0, shell_match_pct = 0.0, total_diffs = 0, interior_diffs = 0}
	var va: VoxelVolume = built_a.volume
	var vb: VoxelVolume = built_b.volume
	if va.get_size() != vb.get_size():
		return {shell_total = 0, shell_same = 0, shell_match_pct = 0.0, total_diffs = 0, interior_diffs = 0}
	var da := va.get_data()
	var db := vb.get_data()
	var sz := va.get_size()
	var sx := sz.x
	var szz := sz.z
	var shell_total := 0
	var shell_same := 0
	var interior_diffs := 0
	var total_diffs := 0

	# Check outer perimeter wall/floor/ceiling shell of every room (the Builder Era structural envelope).
	var rooms: Dictionary = built_a.rooms
	for rid: StringName in rooms:
		var r: Dictionary = rooms[rid]
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		# Floor plane (y = lo.y - 1) & ceiling plane (y = hi.y)
		for z in range(lo.z, hi.z, 2):
			for x in range(lo.x, hi.x, 2):
				for y_check: int in [lo.y - 1, hi.y]:
					if y_check >= 0 and y_check < sz.y:
						var idx := x + sx * (z + szz * y_check)
						shell_total += 1
						if da[idx] == db[idx]:
							shell_same += 1
		# Wall planes (outer 1-vox masonry envelope)
		for y in range(lo.y, hi.y, 2):
			for z in range(lo.z, hi.z, 2):
				for x_check: int in [lo.x - 1, hi.x]:
					if x_check >= 0 and x_check < sx:
						var idx := x_check + sx * (z + szz * y)
						shell_total += 1
						if da[idx] == db[idx]:
							shell_same += 1
			for x in range(lo.x, hi.x, 2):
				for z_check: int in [lo.z - 1, hi.z]:
					if z_check >= 0 and z_check < szz:
						var idx := x + sx * (z_check + szz * y)
						shell_total += 1
						if da[idx] == db[idx]:
							shell_same += 1

	# Fast slice-skipped interior diff scan (skips identical 4096-byte chunks in C++ memcmp!).
	var total_bytes := da.size()
	var chunk_sz := 4096
	var off := 0
	while off < total_bytes:
		var end := mini(total_bytes, off + chunk_sz)
		if da.slice(off, end) != db.slice(off, end):
			for i in range(off, end):
				if da[i] != db[i]:
					total_diffs += 1
					var x := i % sx
					var rem := i / sx
					var z := rem % szz
					var y := rem / szz
					if y >= 22 and y <= 102 and x >= 20 and x < sx - 20 and z >= 20 and z < szz - 20:
						interior_diffs += 1
		off = end

	return {
		shell_total = shell_total,
		shell_same = shell_same,
		shell_match_pct = (float(shell_same) * 100.0 / float(maxi(1, shell_total))),
		total_diffs = total_diffs,
		interior_diffs = interior_diffs,
	}


# ---------- VoxelLiquid water mesh helper for sunken_sanctum ----------

static func is_sanctum_dry(x: int, z: int, pool: Dictionary) -> bool:
	var cx: int = int(pool.cx)
	var cz: int = int(pool.cz)
	var dais_half: int = int(pool.get("dais_half", 14))
	var bridge_half: int = int(pool.get("bridge_half", 9))
	var along_x: bool = bool(pool.get("along_x", true))
	if absi(x - cx) <= dais_half and absi(z - cz) <= dais_half:
		return true
	if along_x:
		if absi(z - cz) <= bridge_half:
			return true
	else:
		if absi(x - cx) <= bridge_half:
			return true
	for ex_v in pool.get("exits", []):
		var ex: Vector3i = ex_v
		if absi(x - ex.x) <= 13 and absi(z - ex.z) <= 13:
			return true
		if along_x:
			if absi(x - ex.x) <= 9 and mini(ex.z, cz) <= z and z <= maxi(ex.z, cz):
				return true
		else:
			if absi(z - ex.z) <= 9 and mini(ex.x, cx) <= x and x <= maxi(ex.x, cx):
				return true
	return false


static func build_water_mesh(built: Dictionary, scale := S) -> ArrayMesh:
	var pools: Array = built.get("water_pools", [])
	if pools.is_empty() or not (built.get("volume") is VoxelVolume):
		return null
	var vol: VoxelVolume = built.volume
	var sz := vol.get_size()
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var levels := PackedFloat32Array()
	levels.resize(sz.x * sz.z)
	levels.fill(0.0)
	for p: Dictionary in pools:
		var plo: Vector3i = p.lo - origin
		var phi: Vector3i = p.hi - origin
		var sy: float = float(int(p.surface_y) - origin.y) + 0.8
		var local_pool := p.duplicate(true)
		local_pool.cx = int(p.cx) - origin.x
		local_pool.cz = int(p.cz) - origin.z
		var local_exits: Array = []
		for ex_v in p.get("exits", []):
			local_exits.append((ex_v as Vector3i) - origin)
		local_pool.exits = local_exits
		for z in range(maxi(0, plo.z), mini(sz.z, phi.z)):
			for x in range(maxi(0, plo.x), mini(sz.x, phi.x)):
				if not is_sanctum_dry(x, z, local_pool):
					levels[z * sz.x + x] = sy
	return VoxelLiquid.build_mesh(levels, Vector2i(sz.x, sz.z), scale, Vector3(origin), 8)


# ---------- Pass 4 helpers: physical ladder+rope shafts & doorways/gates ----------

static func _build_ladder_shaft(b: DungeonBuilder, ld: Dictionary, b_prof: Dictionary) -> Dictionary:
	var clo: Vector3i = ld.corr_lo
	var chi: Vector3i = ld.corr_hi
	var y_lo: int = int(ld.y_lo)
	var y_hi: int = int(ld.y_hi)
	var axis: int = int(ld.axis)
	var dir_to_hi: int = int(ld.dir)
	var ceil_y: int = maxi(chi.y, y_hi + 44)
	var box_lo := Vector3i(clo.x, y_lo, clo.z)
	var box_hi := Vector3i(chi.x, ceil_y, chi.z)

	# Carve full shaft air volume with generous headroom over both landings & solid sub-floor.
	b.carve(box_lo, box_hi)
	b.box(Vector3i(box_lo.x, y_lo - 4, box_lo.z), Vector3i(box_hi.x, y_lo, box_hi.z), b_prof.pillar_stone)
	b.dress({lo = box_lo, hi = box_hi}, &"flag", &"rock", &"cobble_flush", float(b_prof.moss_base))

	var span_lo := clo.x if axis == 0 else clo.z
	var span_hi := chi.x if axis == 0 else chi.z
	var mid_s := (span_lo + span_hi) / 2

	# Solid sheer stone ledge on the upper half of the shaft (flush with upper room at y_hi!).
	if axis == 0:
		var sx0 := mid_s if dir_to_hi > 0 else span_lo
		var sx1 := span_hi if dir_to_hi > 0 else mid_s
		b.box(Vector3i(sx0, y_lo, clo.z), Vector3i(sx1, y_hi, chi.z), b_prof.pillar_stone)
		for x in range(sx0, sx1):
			for z in range(clo.z, chi.z):
				b.put(x, y_hi - 1, z, &"dflag", int(VoxelVolume.hash3(x / 4, y_hi, z / 4) * 3.99))
	else:
		var sz0 := mid_s if dir_to_hi > 0 else span_lo
		var sz1 := span_hi if dir_to_hi > 0 else mid_s
		b.box(Vector3i(clo.x, y_lo, sz0), Vector3i(chi.x, y_hi, sz1), b_prof.pillar_stone)
		for z in range(sz0, sz1):
			for x in range(clo.x, chi.x):
				b.put(x, y_hi - 1, z, &"dflag", int(VoxelVolume.hash3(x / 4, y_hi, z / 4) * 3.99))

	# Build real grounded voxel timber ladder bolted against the sheer vertical cliff face!
	var rail_base: Vector3i = ld.rail_pos
	var facing: Vector3i = ld.facing
	var cliff_face := rail_base + facing  # First air column directly in front of the cliff face
	_place_voxel_ladder(b, cliff_face, facing, y_lo, y_hi, 8)

	# Adjacent grounded climbing rope anchored to a wall-bolted iron piton & timber peg at y_hi + 3,
	# hanging continuously down to a coiled rope pile on the lower floor (0 floating voxels!).
	if bool(ld.get("has_rope", true)):
		var side := Vector3i(absi(facing.z), 0, absi(facing.x))
		var rope_base := cliff_face + side * 7
		# Anchor bracket into the cliff/upper landing edge.
		var anchor_p := Vector3i(rope_base.x - facing.x, y_hi, rope_base.z - facing.z)
		for dy in range(0, 4):
			b.put(anchor_p.x, y_hi + dy, anchor_p.z, &"iron", 0)
		b.put(anchor_p.x, y_hi + 3, anchor_p.z, &"brass", 2)
		b.put(rope_base.x, y_hi + 3, rope_base.z, &"iron", 1)
		for y in range(y_lo, y_hi + 3):
			b.put(rope_base.x, y, rope_base.z, &"rope", y % 2)
		# Small coiled rope ring on the lower floor around the bottom of the rope.
		for off: Vector3i in [side, -side, facing]:
			var cp := Vector3i(rope_base.x + off.x, y_lo, rope_base.z + off.z)
			if not b.solid(cp.x, cp.y, cp.z) and b.solid(cp.x, cp.y - 1, cp.z):
				b.put(cp.x, cp.y, cp.z, &"rope", 0)

	# Wall torch lighting the ladder shaft cleanly (grounded on side wall).
	var torch_y := y_hi + 26
	if axis == 0:
		var tz := clo.z
		if b.solid(mid_s, torch_y - 6, tz - 1):
			b.torch(Vector3i(mid_s, torch_y, tz), Vector3i(0, 0, 1))
	else:
		var tx := clo.x
		if b.solid(tx - 1, torch_y - 6, mid_s):
			b.torch(Vector3i(tx, torch_y, mid_s), Vector3i(1, 0, 0))

	var res := ld.duplicate(true)
	res.ceiling_y = ceil_y
	return res


## Builds a grounded physical voxel ladder: 2 timber rails spaced `span` apart + horizontal rungs every 4 vox
## + iron mounting brackets into the backing wall behind `base_pos`. Zero floating voxels!
static func _place_voxel_ladder(b: DungeonBuilder, base_pos: Vector3i, facing: Vector3i, y_lo: int, y_hi: int, span := 8) -> void:
	var side := Vector3i(absi(facing.z), 0, absi(facing.x))
	var half := span / 2
	for s_off: int in [-half, half]:
		var rp := base_pos + side * s_off
		for y in range(y_lo, y_hi + 3):
			b.put(rp.x, y, rp.z, &"dtimber", 2 if y < y_hi else 3)
			# Solid iron mount into backing ledge at bottom, mid, and top.
			if y == y_lo + 2 or y == (y_lo + y_hi) / 2 or y == y_hi - 2:
				var back := Vector3i(rp.x - facing.x, y, rp.z - facing.z)
				b.put(back.x, back.y, back.z, &"iron", 0)
	# Horizontal rungs every 4 voxels from y_lo + 3 up to y_hi - 1.
	for y in range(y_lo + 3, y_hi, 4):
		for s in range(-half + 1, half):
			var rp := base_pos + side * s
			b.put(rp.x, y, rp.z, &"dplank", 2 if (s == 0 or s == -1) else 1)
			if absi(s) == half - 1:
				b.put(rp.x, y, rp.z, &"iron", 1)


static func _build_doorway(b: DungeonBuilder, k: DungeonKit, d: Dictionary, b_prof: Dictionary) -> void:
	var base: Vector3i = d.base
	var n: Vector3i = d.n
	var w: int = int(d.w)
	var h: int = int(d.h)
	var depth: int = int(d.depth)
	var side := Vector3i(absi(n.z), 0, absi(n.x))
	var stone_grp: StringName = b_prof.pillar_stone
	for s in range(-w / 2 - 4, w - w / 2 + 4):
		for y in range(0, h + 6):
			var inside_open := s >= -w / 2 and s < w - w / 2 and y < h
			if inside_open:
				continue
			for dep in depth:
				var p := base + side * s - n * dep + Vector3i(0, y, 0)
				if b.inside(p.x, p.y, p.z):
					b.put(p.x, p.y, p.z, stone_grp, 1 + posmod(s + y, 3))
	k.door(base, n, w, h, depth, 0, d.style, bool(d.locked), bool(d.open))

	# Distinct gate visual trim on the surround (strictly outside the clear 20x40 opening!).
	var gkind: StringName = d.get("gate_kind", &"open_door")
	if gkind == &"locked_gate":
		# Gilded brass/gold lock escutcheon pillars on both jambs + keystone above lintel!
		for j_side: int in [-w / 2 - 2, w - w / 2 + 1]:
			for y in range(4, 24):
				var jp := base + side * j_side + n + Vector3i(0, y, 0)
				b.put(jp.x, jp.y, jp.z, &"iron", 0)
			var lock_p := base + side * j_side + n + Vector3i(0, 14, 0)
			b.put(lock_p.x, lock_p.y, lock_p.z, &"gold", 2)
			b.put(lock_p.x, lock_p.y + 1, lock_p.z, &"gold", 3)
		for ks in range(-2, 3):
			var kp := base + side * ks + n + Vector3i(0, h + 1, 0)
			b.put(kp.x, kp.y, kp.z, &"gold", 2 if absi(ks) <= 1 else 1)
	elif gkind == &"puzzle_gate":
		# Glowing twin alchemical coldlamp rune-pylons flanking the puzzle gate jambs!
		for j_side: int in [-w / 2 - 2, w - w / 2 + 1]:
			for y in range(0, 28):
				var jp := base + side * j_side + n + Vector3i(0, y, 0)
				b.put(jp.x, jp.y, jp.z, &"cstone", 1)
			var rune_p := base + side * j_side + n + Vector3i(0, 22, 0)
			b.put(rune_p.x, rune_p.y, rune_p.z, &"coldlamp", 0)
			b.put(rune_p.x, rune_p.y + 1, rune_p.z, &"coldlamp", 0)
			b.anchors.cold.append(Vector3(rune_p) + Vector3(0.5, 1.0, 0.5))

	var torch_pos := base + n + side * (w / 2 + 2) + Vector3i(0, 30, 0)
	if not b.solid(torch_pos.x, torch_pos.y, torch_pos.z) and b.solid(torch_pos.x - n.x, torch_pos.y - 6, torch_pos.z - n.z):
		b.torch(torch_pos, n)


# ---------- Pass 4: Builder Era room architectural signatures ----------

static func _apply_builder_era_room(b: DungeonBuilder, k: BedroomKit, plan: DungeonPlan, r: Dictionary, b_prof: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = int(r.floor_y)
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2
	var role: StringName = r.role
	var b_era: StringName = plan.builder_era

	if role == &"secret_alcove":
		var d: Vector2i = r.get("dir", Vector2i(1, 0))
		var bx := hi.x - 7 if d.x > 0 else (lo.x + 7 if d.x < 0 else cx)
		var bz := hi.z - 7 if d.y > 0 else (lo.z + 7 if d.y < 0 else cz)
		k.candelabra(Vector3i(bx, fy, bz))
		return

	# Architectural ceiling & wall rhythm driven strictly by Builder Era!
	match b_era:
		&"imperial_vault":
			# Vaulted stone ribs + central brass mosaic floor medallion + warm bronze torches.
			if hi.y - fy >= 46:
				for x in range(lo.x + 14, hi.x - 10, 24):
					b.box(Vector3i(x, hi.y - 5, lo.z), Vector3i(x + 4, hi.y, hi.z), &"cstone")
					# Subtle haunch corbels strictly above headroom (hi.y - 9 >= fy + 39).
					b.box(Vector3i(x, hi.y - 9, lo.z), Vector3i(x + 4, hi.y - 5, lo.z + 3), &"cstone")
					b.box(Vector3i(x, hi.y - 9, hi.z - 3), Vector3i(x + 4, hi.y - 5, hi.z), &"cstone")
			_floor_mosaic_inlay(b, cx, fy, cz, 9, &"gold", &"cstone")
			if b.solid(cx, hi.y, cz) and hi.y - fy >= 46:
				k.lantern(Vector3i(cx, hi.y - 1, cz), 3)
		&"clan_crypt":
			# Heavy dark vault ribs + bone niches recessed on high walls + cold hanging lantern.
			if hi.y - fy >= 46:
				for x in range(lo.x + 14, hi.x - 10, 24):
					b.box(Vector3i(x, hi.y - 5, lo.z), Vector3i(x + 4, hi.y, hi.z), &"dcobble")
			_floor_mosaic_inlay(b, cx, fy, cz, 8, &"iron", &"cstone")
			if b.solid(cx, hi.y, cz) and hi.y - fy >= 46:
				k.cold_lantern(Vector3i(cx, hi.y - 1, cz), 3)
		&"forgefolk_mine":
			# Heavy 32-bay timber shoring beams & posts + flush iron ore-rail inlay along floor!
			if hi.y - fy >= 46:
				k.beams(lo, hi, 22, 12)
				# Wall timber posts anchored floor-to-ceiling in corners (clear of exits).
				for cp: Vector2i in [Vector2i(lo.x, lo.z), Vector2i(hi.x - 3, lo.z), Vector2i(lo.x, hi.z - 3), Vector2i(hi.x - 3, hi.z - 3)]:
					b.box(Vector3i(cp.x, fy, cp.y), Vector3i(cp.x + 3, hi.y, cp.y + 3), &"dtimber")
			# Flush iron mine-cart track inlay along X in floor plane (y = fy - 1).
			for x in range(lo.x + 6, hi.x - 6):
				if b.solid(x, fy - 1, cz - 3) and not b.solid(x, fy, cz - 3):
					b.put(x, fy - 1, cz - 3, &"iron", 1)
				if b.solid(x, fy - 1, cz + 3) and not b.solid(x, fy, cz + 3):
					b.put(x, fy - 1, cz + 3, &"iron", 1)
				if posmod(x, 6) == 0:
					for dz in range(-4, 5):
						if b.solid(x, fy - 1, cz + dz) and not b.solid(x, fy, cz + dz):
							b.put(x, fy - 1, cz + dz, &"dtimber", 0)
			if b.solid(cx, hi.y, cz) and hi.y - fy >= 46:
				k.lantern(Vector3i(cx, hi.y - 1, cz), 3)
		&"hearthfolk_cellar":
			# Warm wainscoting dado + half-timber plaster upper bands + heavy timber ceiling beams.
			k.wainscot(lo, hi, fy + 16)
			_half_timber_upper(b, lo, hi, fy + 18)
			if hi.y - fy >= 46:
				k.beams(lo, hi, 20, 10)
			_floor_rug_inlay(b, cx, fy, cz, 9, 7)
			if b.solid(cx, hi.y, cz) and hi.y - fy >= 46:
				k.lantern(Vector3i(cx, hi.y - 1, cz), 3)

	# Grounded wall torches on safe wall columns (verify backing solid before placing!).
	if b.solid(lo.x - 1, fy + 24, lo.z + 8) and not b.solid(lo.x, fy + 30, lo.z + 8):
		b.torch(Vector3i(lo.x, fy + 30, lo.z + 8), Vector3i(1, 0, 0))
	if b.solid(hi.x, fy + 24, hi.z - 9) and not b.solid(hi.x - 1, fy + 30, hi.z - 9):
		b.torch(Vector3i(hi.x - 1, fy + 30, hi.z - 9), Vector3i(-1, 0, 0))


static func _half_timber_upper(b: DungeonBuilder, lo: Vector3i, hi: Vector3i, y0: int) -> void:
	var y1 := mini(hi.y - 2, y0 + 22)
	for y in range(y0, y1):
		for z in range(lo.z, hi.z):
			_ht_cell(b, Vector3i(lo.x - 1, y, z), Vector3i(1, 0, 0), z, y - y0)
			_ht_cell(b, Vector3i(hi.x, y, z), Vector3i(-1, 0, 0), z, y - y0)
		for x in range(lo.x, hi.x):
			_ht_cell(b, Vector3i(x, y, lo.z - 1), Vector3i(0, 0, 1), x, y - y0)
			_ht_cell(b, Vector3i(x, y, hi.z), Vector3i(0, 0, -1), x, y - y0)


static func _ht_cell(b: DungeonBuilder, p: Vector3i, inward: Vector3i, u: int, dy: int) -> void:
	var front := p + inward
	if not b.solid(p.x, p.y, p.z) or b.solid(front.x, front.y, front.z):
		return
	if dy == 0 or dy == 21 or posmod(u, 18) < 2:
		b.put(p.x, p.y, p.z, &"dtimber", 1)
	else:
		# Occasional story-wear fallen plaster revealing stone underneath (STYLE_RULES D15).
		var wear := VoxelVolume.value_noise(u / 7.0, p.y / 7.0, 41)
		if wear > 0.80:
			b.put(p.x, p.y, p.z, &"dcobble", 2)
		else:
			b.put(p.x, p.y, p.z, &"dplaster", clampi(int(wear * 3.5), 0, 3))


# ---------- Pass 5: Hero Room Templates (2 Distinct M5 Showpieces) ----------

## Hero Template 1: SUNKEN SANCTUM
## Split-level vaulted chamber with wide sunken VoxelLiquid ritual basins flanking a dry stone
## cross-causeway and raised stepped central ritual dais, 4 grand basin-grounded stone pillars,
## vaulted stone ribs, golden relic chest & candelabra + braziers vs cool coldlamps & daylight shaft!
static func _build_hero_sunken_sanctum(
	b: DungeonBuilder,
	k: BedroomKit,
	plan: DungeonPlan,
	r: Dictionary,
	b_prof: Dictionary,
	water_pools: Array
) -> Vector3i:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = int(r.floor_y)
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2
	var along_x: bool = int(r.hero_axis) == 0
	var stone_grp: StringName = b_prof.pillar_stone

	# 1. Vaulted ceiling stone ribs (stay strictly >= fy + 52 and clear of the leaning daylight shaft!).
	var shaft_pt := Vector2i(cx + (18 if along_x else 0), cz + (0 if along_x else 18))
	var rib_step := 28
	if along_x:
		for x in range(lo.x + 14, hi.x - 10, rib_step):
			if absi((x + 2) - shaft_pt.x) < 16:
				continue
			b.box(Vector3i(x, hi.y - 6, lo.z), Vector3i(x + 5, hi.y, hi.z), stone_grp)
			b.box(Vector3i(x, hi.y - 12, lo.z), Vector3i(x + 5, hi.y - 6, lo.z + 5), stone_grp)
			b.box(Vector3i(x, hi.y - 12, hi.z - 5), Vector3i(x + 5, hi.y - 6, hi.z), stone_grp)
	else:
		for z in range(lo.z + 14, hi.z - 10, rib_step):
			if absi((z + 2) - shaft_pt.y) < 16:
				continue
			b.box(Vector3i(lo.x, hi.y - 6, z), Vector3i(hi.x, hi.y, z + 5), stone_grp)
			b.box(Vector3i(lo.x, hi.y - 12, z), Vector3i(lo.x + 5, hi.y - 6, z + 5), stone_grp)
			b.box(Vector3i(hi.x - 5, hi.y - 12, z), Vector3i(hi.x, hi.y - 6, z + 5), stone_grp)

	# 2. Carve wide sunken ritual water basins around the dry cross-causeway & central dais!
	var pool_lo := Vector3i(lo.x + 14, fy - 12, lo.z + 3) if along_x else Vector3i(lo.x + 3, fy - 12, lo.z + 14)
	var pool_hi := Vector3i(hi.x - 14, fy, hi.z - 3) if along_x else Vector3i(hi.x - 3, fy, hi.z - 14)
	var pool_rec := {
		room = &"hero_vault",
		lo = pool_lo,
		hi = pool_hi,
		surface_y = fy - 3,
		cx = cx,
		cz = cz,
		dais_half = 19,
		bridge_half = 10,
		along_x = along_x,
		exits = (r.exits as Array).duplicate(),
	}
	water_pools.append(pool_rec)

	for z in range(pool_lo.z, pool_hi.z):
		for x in range(pool_lo.x, pool_hi.x):
			if is_sanctum_dry(x, z, pool_rec):
				continue
			b.carve(Vector3i(x, pool_lo.y, z), Vector3i(x + 1, fy, z + 1))
			b.put(x, pool_lo.y - 1, z, &"silt")
			b.put(x, pool_lo.y - 2, z, &"drock", 1)
			b.anchors.water.append(Vector3i(x, fy - 3, z))

	# Curb edging around the dry causeway/dais overlooking the water.
	for z in range(pool_lo.z, pool_hi.z):
		for x in range(pool_lo.x, pool_hi.x):
			if not is_sanctum_dry(x, z, pool_rec):
				continue
			var adj_w := (
				not is_sanctum_dry(x + 1, z, pool_rec) or not is_sanctum_dry(x - 1, z, pool_rec)
				or not is_sanctum_dry(x, z + 1, pool_rec) or not is_sanctum_dry(x, z - 1, pool_rec)
			)
			if adj_w:
				b.put(x, fy - 1, z, &"cstone", 3)

	# 3. Raised 1-step (rise = 4, compliant G1!) central ritual dais with wide 11..12 vox clear pass aisles
	#    on BOTH sides of the sanctum chest (candelabras inline along the LONG axis, braziers on outer dry landings!).
	var dh := 16
	b.box(Vector3i(cx - dh, fy, cz - dh), Vector3i(cx + dh + 1, fy + 4, cz + dh + 1), &"cstone")
	_floor_mosaic_inlay(b, cx, fy + 4, cz, 13, &"gold", &"cstone")
	if along_x:
		_open_treasure_chest(b, k, Vector3i(cx - 7, fy + 4, cz - 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
		k.candelabra(Vector3i(cx - 12, fy + 4, cz))
		k.candelabra(Vector3i(cx + 12, fy + 4, cz))
		# Warm twin braziers on the dry corner landings flanking the water basins (clear of exits & dark_anchors).
		for bp: Vector3i in [Vector3i(lo.x + 8, fy, lo.z + 10), Vector3i(hi.x - 9, fy, hi.z - 10)]:
			if _clear_of_dark(plan, bp - Vector3i(6, 0, 6), bp + Vector3i(6, 16, 6)) and MissionGraph._clear_of_exits(r, bp - Vector3i(6, 0, 6), bp + Vector3i(6, 16, 6), 8):
				b.brazier(bp.x, bp.z, fy)
	else:
		_open_treasure_chest(b, k, Vector3i(cx - 4, fy + 4, cz - 7), Vector3i(0, 0, 1), Vector3i(1, 0, 0))
		k.candelabra(Vector3i(cx, fy + 4, cz - 12))
		k.candelabra(Vector3i(cx, fy + 4, cz + 12))
		for bp: Vector3i in [Vector3i(lo.x + 10, fy, lo.z + 8), Vector3i(hi.x - 10, fy, hi.z - 9)]:
			if _clear_of_dark(plan, bp - Vector3i(6, 0, 6), bp + Vector3i(6, 16, 6)) and MissionGraph._clear_of_exits(r, bp - Vector3i(6, 0, 6), bp + Vector3i(6, 16, 6), 8):
				b.brazier(bp.x, bp.z, fy)

	# 4. 4 grand chamfered stone pillars grounded solidly down into the basin bed (y = pool_lo.y .. hi.y).
	var p_offs: Array = (
		[Vector2i(-36, -18), Vector2i(-36, 18), Vector2i(36, -18), Vector2i(36, 18)]
		if along_x else
		[Vector2i(-18, -36), Vector2i(18, -36), Vector2i(-18, 36), Vector2i(18, 36)]
	)
	for po: Vector2i in p_offs:
		var pc := Vector2i(cx + po.x, cz + po.y)
		if pc.x - 6 > lo.x and pc.x + 6 < hi.x and pc.y - 6 > lo.z and pc.y + 6 < hi.z:
			b.pillar(pc, pool_lo.y, hi.y, 4, stone_grp, false)

	# 5. Dramatic warm vs cool lighting contrast (cold lanterns in outer vaulted bays + cyan fungus + daylight shaft).
	var cold_offs: Array = [Vector2i(-48, 0), Vector2i(48, 0)] if along_x else [Vector2i(0, -48), Vector2i(0, 48)]
	for co: Vector2i in cold_offs:
		var lp := Vector3i(cx + co.x, hi.y - 1, cz + co.y)
		if b.solid(lp.x, hi.y, lp.z):
			k.cold_lantern(lp, 6)

	# Glowing cyan cave fungus along the damp outer end landings (strictly clear of exits & dark_anchors).
	var fg_cands: Array[Vector3i] = [
		Vector3i(lo.x + 7, fy, lo.z + 7),
		Vector3i(hi.x - 8, fy, hi.z - 8),
	]
	for fp: Vector3i in fg_cands:
		if _clear_of_dark(plan, fp - Vector3i(5, 0, 5), fp + Vector3i(5, 10, 5)) and MissionGraph._clear_of_exits(r, fp - Vector3i(5, 0, 5), fp + Vector3i(5, 10, 5), 8):
			b.fungus(fp.x, fp.z, fy, 4)

	# Leaning daylight shaft over the sanctum dais (STYLE_RULES L2).
	b.daylight_shaft(Vector2i(cx + (18 if along_x else 0), cz + (0 if along_x else 18)), fy, hi.y, Vector3(10.0, 5.0, 9.0))

	# Dry approach standing position for explorer figure & MissionLint hero target.
	var want_hp := Vector3i(cx - 22, fy, cz) if along_x else Vector3i(cx, fy, cz - 22)
	return _ensure_clear_standing_pos(b, want_hp, r)


## Hero Template 2: VAULT ROTUNDA
## Grand pillared treasury hall with octagonal gold-inlaid rotunda mosaic, 6 colonnade pillars,
## iron-barred treasury strongboxes gleaming with gold/chests, central iron-chained chandelier +
## twin warm braziers, AND an upper mezzanine overlook reachable via a real 34-vox voxel ladder!
static func _build_hero_vault_rotunda(
	b: DungeonBuilder,
	k: BedroomKit,
	plan: DungeonPlan,
	r: Dictionary,
	b_prof: Dictionary,
	built_ladders: Array
) -> Vector3i:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = int(r.floor_y)
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2
	var along_x: bool = int(r.hero_axis) == 0
	var stone_grp: StringName = b_prof.pillar_stone
	var m_end: int = int(r.get("mezz_end", 1))
	var mezz_y: int = int(r.get("mezz_y", fy + 34))

	# 1. Grand octagonal gold-and-stone rotunda mosaic floor (100% flush walkable!).
	_floor_mosaic_inlay(b, cx, fy, cz, 19, &"gold", &"cstone")
	for dz in range(-22, 23):
		for dx in range(-22, 23):
			var oct_d := maxi(maxi(absi(dx), absi(dz)), int((absi(dx) + absi(dz)) * 0.72))
			if oct_d == 20 or oct_d == 21:
				if b.solid(cx + dx, fy - 1, cz + dz) and not b.solid(cx + dx, fy, cz + dz):
					b.put(cx + dx, fy - 1, cz + dz, &"brass" if oct_d == 20 else &"cstone", 2)

	# 2. Vaulted ceiling cross-beams / ribs (stay strictly >= hi.y - 6 = fy + 68).
	if along_x:
		for x in range(lo.x + 16, hi.x - 12, 28):
			b.box(Vector3i(x, hi.y - 6, lo.z), Vector3i(x + 5, hi.y, hi.z), &"dtimber" if b_prof.ceiling == &"plank" else stone_grp)
	else:
		for z in range(lo.z + 16, hi.z - 12, 28):
			b.box(Vector3i(lo.x, hi.y - 6, z), Vector3i(hi.x, hi.y, z + 5), &"dtimber" if b_prof.ceiling == &"plank" else stone_grp)

	# 3. Ring of 6 tall colonnade pillars framing the rotunda (wide >= 12-vox circulation aisles on BOTH sides of dais!).
	var p_coords: Array[Vector2i] = []
	if along_x:
		var shifts := [-42, -16, 16] if m_end > 0 else [-16, 16, 42]
		for sx: int in shifts:
			p_coords.append(Vector2i(cx + sx, cz - 24))
			p_coords.append(Vector2i(cx + sx, cz + 24))
	else:
		var shifts := [-42, -16, 16] if m_end > 0 else [-16, 16, 42]
		for sz: int in shifts:
			p_coords.append(Vector2i(cx - 24, cz + sz))
			p_coords.append(Vector2i(cx + 24, cz + sz))
	for pc: Vector2i in p_coords:
		if pc.x - 4 > lo.x and pc.x + 4 < hi.x and pc.y - 4 > lo.z and pc.y + 4 < hi.z:
			if MissionGraph._clear_of_exits(r, Vector3i(pc.x - 4, fy, pc.y - 4), Vector3i(pc.x + 4, hi.y, pc.y + 4), 8):
				b.pillar(pc, fy, hi.y, 3, stone_grp, false)

	# 4. Central 1-step gilded treasury dais + grounded open gold strongbox + twin braziers along the LONG axis
	#    so BOTH perpendicular aisles between dais and colonnade stay >= 12 vox wide regardless of orientation!
	if along_x:
		b.box(Vector3i(cx - 9, fy, cz - 8), Vector3i(cx + 10, fy + 4, cz + 9), &"cstone")
		_floor_mosaic_inlay(b, cx, fy + 4, cz, 6, &"gold", &"cstone")
		_open_treasure_chest(b, k, Vector3i(cx - 7, fy + 4, cz - 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
		b.brazier(cx - 14, cz, fy)
		b.brazier(cx + 14, cz, fy)
	else:
		b.box(Vector3i(cx - 8, fy, cz - 9), Vector3i(cx + 9, fy + 4, cz + 10), &"cstone")
		_floor_mosaic_inlay(b, cx, fy + 4, cz, 6, &"gold", &"cstone")
		_open_treasure_chest(b, k, Vector3i(cx - 4, fy + 4, cz - 7), Vector3i(0, 0, 1), Vector3i(1, 0, 0))
		b.brazier(cx, cz - 14, fy)
		b.brazier(cx, cz + 14, fy)

	# 5. Iron-barred Treasury Strongboxes along safe wall bays (gleaming gold coins inside bars!).
	var cage_cands: Array = []
	if along_x:
		var far_x := (lo.x + 12) if m_end > 0 else (hi.x - 24)
		cage_cands.append([Vector3i(far_x, fy, lo.z + 1), Vector3i(far_x + 16, fy + 22, lo.z + 10), Vector3i(0, 0, 1)])
		cage_cands.append([Vector3i(far_x, fy, hi.z - 10), Vector3i(far_x + 16, fy + 22, hi.z - 1), Vector3i(0, 0, -1)])
	else:
		var far_z := (lo.z + 12) if m_end > 0 else (hi.z - 24)
		cage_cands.append([Vector3i(lo.x + 1, fy, far_z), Vector3i(lo.x + 10, fy + 22, far_z + 16), Vector3i(1, 0, 0)])
		cage_cands.append([Vector3i(hi.x - 10, fy, far_z), Vector3i(hi.x - 1, fy + 22, far_z + 16), Vector3i(-1, 0, 0)])
	for cc: Array in cage_cands:
		var clo_c: Vector3i = cc[0]
		var chi_c: Vector3i = cc[1]
		if MissionGraph._clear_of_exits(r, clo_c, chi_c, 10) and _clear_of_dark(plan, clo_c, chi_c):
			_build_iron_strongbox_cage(b, clo_c, chi_c, cc[2])

	# 6. Grand central iron-chained chandelier hanging solidly from ceiling vault (bottom >= fy + 44, 0 floaters!).
	_build_grand_chandelier(b, Vector3i(cx, hi.y - 1, cz), 14)

	# 7. Upper Mezzanine Overlook at `mezz_end` (deck at `mezz_y = fy + 34`, headroom = 34 under & 40 over!).
	var m_lo: Vector3i = r.mezz_lo
	var m_hi: Vector3i = r.mezz_hi
	# Solid timber+stone deck slab (2 vox thick: mezz_y - 2 .. mezz_y, leaving 32+2=34 clear underneath? Wait:
	# floor is fy, clear air is [fy .. mezz_y - 2) -> height = (mezz_y - 2) - fy!
	# Let's place slab at [mezz_y - 2 .. mezz_y) with mezz_y = fy + 34 -> clear air underneath = 32 EXACT!
	# Better yet: make slab 2 vox at [mezz_y - 1 .. mezz_y) or raise mezz_y to fy + 36? Wait:
	# If slab is 2 vox at [mezz_y - 2 .. mezz_y), then floor underneath has headroom = mezz_y - 2 - fy = 32 >= H1!
	# Let's make slab 1 vox stone-reinforced plank? No, 2 vox at [mezz_y - 2 .. mezz_y) gives headroom = 32 exact;
	# even safer: leave 1-vox beam framing along edges and put slab at [mezz_y - 2 .. mezz_y), headroom = 32!
	# Let's verify: fy = 24, mezz_y = 58, slab occupies y = 56 and y = 57; air below is y = 24..55 -> count = 32!
	# And top surface is y = 58, ceiling is y = 98 -> headroom on mezzanine = 40!
	b.box(Vector3i(m_lo.x, mezz_y - 2, m_lo.z), Vector3i(m_hi.x, mezz_y, m_hi.z), &"dplank")
	# Heavy floor-to-mezzanine timber support posts at the two front balcony corners (grounded to floor fy!).
	var post_pts: Array[Vector2i] = []
	if along_x:
		var px := m_lo.x if m_end > 0 else (m_hi.x - 3)
		post_pts = [Vector2i(px, m_lo.z), Vector2i(px, m_hi.z - 3)]
	else:
		var pz := m_lo.z if m_end > 0 else (m_hi.z - 3)
		post_pts = [Vector2i(m_lo.x, pz), Vector2i(m_hi.x - 3, pz)]
	for pp: Vector2i in post_pts:
		b.box(Vector3i(pp.x, fy, pp.y), Vector3i(pp.x + 3, mezz_y, pp.y + 3), &"dtimber")

	# Balcony balustrade parapet along front edge with a 12-vox clear opening at the ladder arrival!
	var mezz_ladder: Dictionary = {}
	for ld: Dictionary in built_ladders:
		if bool(ld.get("is_mezzanine", false)):
			mezz_ladder = ld
			break
	var l_rail: Vector3i = mezz_ladder.get("rail_pos", Vector3i(m_lo.x, fy, cz))
	var l_facing: Vector3i = mezz_ladder.get("facing", Vector3i(-1, 0, 0))

	if along_x:
		var bx := m_lo.x if m_end > 0 else (m_hi.x - 1)
		for z in range(m_lo.z, m_hi.z):
			if absi(z - l_rail.z) <= 6:
				continue
			b.put(bx, mezz_y + 6, z, &"dtimber", 2)
			if posmod(z, 6) == 0:
				for dy in range(0, 6):
					b.put(bx, mezz_y + dy, z, &"dtimber", 1)
	else:
		var bz := m_lo.z if m_end > 0 else (m_hi.z - 1)
		for x in range(m_lo.x, m_hi.x):
			if absi(x - l_rail.x) <= 6:
				continue
			b.put(x, mezz_y + 6, bz, &"dtimber", 2)
			if posmod(x, 6) == 0:
				for dy in range(0, 6):
					b.put(x, mezz_y + dy, bz, &"dtimber", 1)

	# Build the 34-vox climbable timber ladder up to the mezzanine overlook!
	_place_voxel_ladder(b, l_rail + l_facing, l_facing, fy, mezz_y, 8)
	# Connect ladder rails directly to the mezzanine front deck beam so zero gaps exist.
	var side_l := Vector3i(absi(l_facing.z), 0, absi(l_facing.x))
	for s_off: int in [-4, 4]:
		var bp := l_rail + side_l * s_off
		for dy in range(-2, 1):
			b.put(bp.x, mezz_y + dy, bp.z, &"iron", 0)

	# Bonus treasury chest + warm candelabra on the upper mezzanine overlook!
	var mcx := (m_lo.x + m_hi.x) / 2
	var mcz := (m_lo.z + m_hi.z) / 2
	if along_x:
		var chest_x := m_hi.x - 16 if m_end > 0 else m_lo.x + 2
		_open_treasure_chest(b, k, Vector3i(chest_x, mezz_y, m_lo.z + 6))
		k.candelabra(Vector3i(mcx, mezz_y, m_hi.z - 8))
	else:
		var chest_z := m_hi.z - 16 if m_end > 0 else m_lo.z + 2
		_open_treasure_chest(b, k, Vector3i(m_lo.x + 6, mezz_y, chest_z))
		k.candelabra(Vector3i(m_hi.x - 8, mezz_y, mcz))

	var want_hp := Vector3i(cx - (22 * m_end), fy, cz) if along_x else Vector3i(cx, fy, cz - (22 * m_end))
	return _ensure_clear_standing_pos(b, want_hp, r)


## Places BedroomKit.chest(..., open_loot=true) oriented along (a, d) and fills interior layers k=6..7
## with solid gold bullion so the gleaming top coins/potion/bone rest directly on the gold heap (0 floaters!).
static func _open_treasure_chest(b: DungeonBuilder, k: BedroomKit, o: Vector3i, a := Vector3i(1, 0, 0), d := Vector3i(0, 0, 1)) -> void:
	k.chest(o, a, d, true)
	for i in range(1, 13):
		for j in range(1, 8):
			for ky in range(6, 8):
				var p := o + a * i + d * j + Vector3i(0, ky, 0)
				b.put(p.x, p.y, p.z, &"gold", 1 + (i + j + ky) % 3)


static func _build_iron_strongbox_cage(b: DungeonBuilder, lo: Vector3i, hi: Vector3i, facing: Vector3i) -> void:
	# Grounded iron-barred treasury strongbox niche containing visible gold mounds & strongbox!
	# Top cap beam and base sill frame.
	b.box(Vector3i(lo.x, lo.y, lo.z), Vector3i(hi.x, lo.y + 2, hi.z), &"cstone")
	b.box(Vector3i(lo.x, hi.y - 2, lo.z), Vector3i(hi.x, hi.y, hi.z), &"iron")
	# Vertical iron bars on exposed faces.
	for x in range(lo.x, hi.x):
		for z in range(lo.z, hi.z):
			var on_edge := (x == lo.x or x == hi.x - 1 or z == lo.z or z == hi.z - 1)
			if not on_edge:
				continue
			var is_corner := (x == lo.x or x == hi.x - 1) and (z == lo.z or z == hi.z - 1)
			var is_bar := is_corner or (posmod(x + z, 3) == 0)
			if is_bar:
				for y in range(lo.y + 2, hi.y - 2):
					b.put(x, y, z, &"iron", 0 if is_corner else 1)
	# Horizontal crossbar at mid-height.
	var mid_y := (lo.y + hi.y) / 2
	for x in range(lo.x, hi.x):
		b.put(x, mid_y, lo.z, &"iron", 0)
		b.put(x, mid_y, hi.z - 1, &"iron", 0)
	for z in range(lo.z, hi.z):
		b.put(lo.x, mid_y, z, &"iron", 0)
		b.put(hi.x - 1, mid_y, z, &"iron", 0)
	# Gleaming gold bullion & coin heap stacked inside the barred strongbox!
	var gcx := (lo.x + hi.x) / 2
	var gcz := (lo.z + hi.z) / 2
	for dy in range(2, 7):
		var rad := 4 - (dy - 2)
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var gx := gcx + dx
				var gz := gcz + dz
				if gx > lo.x and gx < hi.x - 1 and gz > lo.z and gz < hi.z - 1:
					b.put(gx, lo.y + dy, gz, &"gold", clampi(1 + (dy + dx + dz) % 3, 1, 3))
	# Decorative lock emblem facing outward.
	var lx := gcx + (facing.x * ((hi.x - lo.x) / 2))
	var lz := gcz + (facing.z * ((hi.z - lo.z) / 2))
	if b.inside(lx, mid_y, lz):
		b.put(lx, mid_y, lz, &"gold", 3)


static func _build_grand_chandelier(b: DungeonBuilder, top: Vector3i, chain_len: int) -> void:
	# Bridge up to solid ceiling (zero floating!).
	var y_up := top.y + 1
	var guard := 0
	while y_up < b.ny and guard < 8 and not b.solid(top.x, y_up, top.z):
		b.put(top.x, y_up, top.z, &"iron", 0)
		y_up += 1
		guard += 1
	for k in chain_len:
		b.put(top.x, top.y - k, top.z, &"iron", k % 2)
	var ring_y := top.y - chain_len
	# Central iron hub + 4 spoked arms + circular iron ring (radius 9) with 4 glowing lamp sconces!
	b.box(Vector3i(top.x - 1, ring_y - 1, top.z - 1), Vector3i(top.x + 2, ring_y + 2, top.z + 2), &"iron")
	for s in range(-9, 10):
		b.put(top.x + s, ring_y, top.z, &"iron", 1)
		b.put(top.x, ring_y, top.z + s, &"iron", 1)
	for dz in range(-9, 10):
		for dx in range(-9, 10):
			var d := Vector2(dx, dz).length()
			if d >= 7.6 and d <= 9.3:
				b.put(top.x + dx, ring_y, top.z + dz, &"iron", 0)
				if d >= 8.2 and d <= 8.8:
					b.put(top.x + dx, ring_y + 1, top.z + dz, &"brass", 2)
	for arm: Vector2i in [Vector2i(8, 0), Vector2i(-8, 0), Vector2i(0, 8), Vector2i(0, -8)]:
		var sx := top.x + arm.x
		var sz := top.z + arm.y
		b.put(sx, ring_y + 1, sz, &"brass", 2)
		b.put(sx, ring_y + 2, sz, &"wax", 1)
		b.put(sx, ring_y + 3, sz, &"ember", 2)
		b.anchors.lamps.append(Vector3(sx + 0.5, ring_y + 4.0, sz + 0.5))


# ---------- Pass 6: Mission Interactive Props (Keys, Puzzle Switches, Traps) ----------

static func _build_keys(b: DungeonBuilder, plan: DungeonPlan) -> void:
	for ky: Dictionary in plan.keys:
		var p: Vector3i = ky.pos
		# Grounded stone & brass key pedestal (3x3, height 8) + gleaming gold key silhouette on top!
		b.box(Vector3i(p.x - 2, p.y, p.z - 2), Vector3i(p.x + 3, p.y + 2, p.z + 3), &"cstone")
		b.box(Vector3i(p.x - 1, p.y + 2, p.z - 1), Vector3i(p.x + 2, p.y + 7, p.z + 2), &"cstone")
		b.box(Vector3i(p.x - 2, p.y + 7, p.z - 2), Vector3i(p.x + 3, p.y + 8, p.z + 3), &"brass")
		# Golden Vault Key resting visibly atop the pedestal (bow + shaft + teeth + ember gleam).
		b.put(p.x - 1, p.y + 8, p.z, &"gold", 3)
		b.put(p.x, p.y + 8, p.z, &"gold", 3)
		b.put(p.x + 1, p.y + 8, p.z, &"gold", 2)
		b.put(p.x + 1, p.y + 8, p.z + 1, &"gold", 2)
		b.put(p.x - 1, p.y + 9, p.z, &"gold", 3)
		b.put(p.x, p.y + 9, p.z, &"ember", 2)
		b.anchors.candles.append(Vector3(p.x + 0.5, p.y + 10.5, p.z + 0.5))


static func _build_puzzles(b: DungeonBuilder, plan: DungeonPlan) -> void:
	for pz: Dictionary in plan.puzzles:
		var sws: Array = pz.get("switches", [])
		var pr: Dictionary = plan.rooms[pz.room]
		var rcx: int = (int(pr.lo.x) + int(pr.hi.x)) / 2
		var rcz: int = (int(pr.lo.z) + int(pr.hi.z)) / 2
		var fy: int = int(pr.floor_y)
		for sw: Dictionary in sws:
			var p: Vector3i = sw.pos
			if sw.kind == &"wall_lever":
				# Stone lever plinth (3x3x7) + angled iron lever shaft + brass handle!
				b.box(Vector3i(p.x - 1, p.y, p.z - 1), Vector3i(p.x + 2, p.y + 6, p.z + 2), &"cstone")
				b.box(Vector3i(p.x - 1, p.y + 6, p.z - 1), Vector3i(p.x + 2, p.y + 7, p.z + 2), &"iron")
				for k in 5:
					b.put(p.x, p.y + 7 + k, p.z + (1 if k >= 3 else 0), &"iron", 1)
				b.put(p.x, p.y + 12, p.z + 1, &"gold", 3)
				b.put(p.x, p.y + 5, p.z + 1, &"coldlamp", 0)
			else:
				# Weighted stone pressure switch (flush brass-bordered slab + glowing indicator rune).
				for dz in range(-2, 3):
					for dx in range(-2, 3):
						var border := absi(dx) == 2 or absi(dz) == 2
						b.put(p.x + dx, p.y - 1, p.z + dz, &"brass" if border else &"cstone", 2 if border else 3)
				b.put(p.x, p.y - 1, p.z, &"coldlamp", 0)
				# Small counterweight pedestal right on the corner edge.
				b.box(Vector3i(p.x - 2, p.y, p.z - 2), Vector3i(p.x, p.y + 4, p.z), &"iron")
				b.put(p.x - 1, p.y + 4, p.z - 1, &"gold", 2)
			# Flush brass floor conduit line visually linking switch to the room center!
			_draw_floor_conduit(b, p.x, p.z, rcx, rcz, fy)


static func _draw_floor_conduit(b: DungeonBuilder, x0: int, z0: int, x1: int, z1: int, fy: int) -> void:
	var x := x0
	var z := z0
	var guard := 0
	while (x != x1 or z != z1) and guard < 120:
		guard += 1
		if b.solid(x, fy - 1, z) and not b.solid(x, fy, z):
			b.put(x, fy - 1, z, &"brass", 1)
		if x != x1:
			x += signi(x1 - x)
		elif z != z1:
			z += signi(z1 - z)


static func _build_traps(b: DungeonBuilder, plan: DungeonPlan) -> void:
	for tr: Dictionary in plan.traps:
		var p: Vector3i = tr.pos
		var fy: int = p.y
		var kind: StringName = tr.kind
		# All traps have clear ground-level visual tells while keeping capsule bypass & headroom 100% open!
		match kind:
			&"tripwire_dart":
				# Flush rust warning strip across 5x1 + twin low timber-and-iron anchor stakes at edges.
				for dx in range(-3, 4):
					if b.solid(p.x + dx, fy - 1, p.z):
						b.put(p.x + dx, fy - 1, p.z, &"rust", 1)
				for sx: int in [-3, 3]:
					for dy in range(0, 4):
						b.put(p.x + sx, fy + dy, p.z, &"dtimber", 1)
					b.put(p.x + sx, fy + 4, p.z, &"iron", 1)
			&"spore_vent":
				# Flush iron floor vent grate rimmed with glowing cyan spore pods!
				for dz in range(-2, 3):
					for dx in range(-2, 3):
						var is_bar := posmod(dx, 2) == 0 or absi(dz) == 2
						b.put(p.x + dx, fy - 1, p.z + dz, &"iron" if is_bar else &"dmortar", 0)
				for off: Vector2i in [Vector2i(-2, -2), Vector2i(2, 2)]:
					b.put(p.x + off.x, fy, p.z + off.y, &"fstem", 1)
					b.put(p.x + off.x, fy + 1, p.z + off.y, &"fungus", 2)
			&"scorch_plate":
				# Charred black/iron pressure plate with glowing ember corner vents!
				for dz in range(-2, 3):
					for dx in range(-2, 3):
						var edge := absi(dx) == 2 or absi(dz) == 2
						b.put(p.x + dx, fy - 1, p.z + dz, &"iron" if edge else &"drock", 0)
				for off: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
					b.put(p.x + off.x, fy - 1, p.z + off.y, &"ember", 1)
			&"spike_plate":
				# Iron grate with 4 low corner spike tips (height 2 — unmistakable tell without blocking capsule!).
				for dz in range(-2, 3):
					for dx in range(-2, 3):
						var is_bar := posmod(dx + dz, 2) == 0 or absi(dx) == 2 or absi(dz) == 2
						b.put(p.x + dx, fy - 1, p.z + dz, &"iron" if is_bar else &"dark", 0)
				for off: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
					b.put(p.x + off.x, fy, p.z + off.y, &"iron", 1)
			&"sluice_vent":
				# Wet dark drain grate + brass sluice valve post at the corner.
				for dz in range(-2, 3):
					for dx in range(-2, 3):
						b.put(p.x + dx, fy - 1, p.z + dz, &"dwater" if (absi(dx) <= 1 and absi(dz) <= 1) else &"seep", 1)
				for dy in range(0, 5):
					b.put(p.x - 3, fy + dy, p.z - 3, &"iron", 0)
				b.put(p.x - 3, fy + 5, p.z - 3, &"brass", 2)


# ---------- Pass 7: Layer 2 Occupant Era Overlay ----------

static func _apply_occupant_era_room(
	b: DungeonBuilder,
	k: BedroomKit,
	plan: DungeonPlan,
	r: Dictionary,
	b_prof: Dictionary,
	o_prof: Dictionary,
	ent_pos: Vector3i,
	hero_pos: Vector3i
) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = int(r.floor_y)
	var role: StringName = r.role
	var o_era: StringName = plan.occupant_era

	if role == &"secret_alcove":
		var cx_a := (lo.x + hi.x) / 2
		var cz_a := (lo.z + hi.z) / 2
		if o_era == &"spider_nest" or o_era == &"flooded_ruin":
			b.fungus(lo.x + 5, lo.z + 5, fy, 4)
		elif o_era == &"cult_sanctum":
			k.candle(Vector3i(cx_a, fy, cz_a), 4)
		else:
			k.crate(Vector3i(lo.x + 3, fy, lo.z + 3), Vector3i(6, 6, 6))
		return

	# Helper checking that a candidate prop box avoids exits, dark_anchors, keys, switches, traps,
	# entrance/hero_pos, and mezzanine!
	var can_place := func(blo: Vector3i, bhi: Vector3i) -> bool:
		if blo.x <= lo.x + 1 or bhi.x >= hi.x - 1 or blo.z <= lo.z + 1 or bhi.z >= hi.z - 1:
			return false
		if not MissionGraph._clear_of_exits(r, blo, bhi, 10):
			return false
		if not _clear_of_dark(plan, blo, bhi):
			return false
		if not _clear_of_mission_props(plan, blo, bhi, ent_pos, hero_pos):
			return false
		if role == &"hero_vault":
			if plan.hero_template == &"sunken_sanctum":
				# Stay strictly on dry perimeter/end corners, never floating over water basins!
				for x in range(blo.x, bhi.x):
					for z in range(blo.z, bhi.z):
						if not b.solid(x, fy - 1, z):
							return false
			elif bool(r.get("has_mezzanine", false)):
				var mlo: Vector3i = r.mezz_lo
				var mhi: Vector3i = r.mezz_hi
				if not (bhi.x + 6 <= mlo.x or mhi.x + 6 <= blo.x or bhi.z + 6 <= mlo.z or mhi.z + 6 <= blo.z):
					return false
		# Also avoid overlapping anything solid already placed at floor level.
		for z in range(blo.z, bhi.z):
			for x in range(blo.x, bhi.x):
				if not b.solid(x, fy - 1, z) or b.solid(x, fy, z):
					return false
		return true

	# Corner candidate pads inside this room.
	var c0 := Vector3i(lo.x + 3, fy, lo.z + 3)
	var c1 := Vector3i(hi.x - 15, fy, lo.z + 3)
	var c2 := Vector3i(lo.x + 3, fy, hi.z - 15)
	var c3 := Vector3i(hi.x - 15, fy, hi.z - 15)

	match o_era:
		&"goblin_warren":
			# Crude timber corner barricade + smoky goblin campfire + stolen crates/sacks/bone totems!
			if can_place.call(c0, c0 + Vector3i(12, 12, 12)):
				_build_goblin_barricade(b, c0, 10)
			if can_place.call(c1, c1 + Vector3i(12, 12, 12)):
				_build_floor_campfire(b, c1 + Vector3i(6, 0, 6))
			if can_place.call(c2, c2 + Vector3i(12, 11, 12)):
				k.crate(c2 + Vector3i(1, 0, 1), Vector3i(8, 8, 8))
				k.sack(c2 + Vector3i(10, 0, 4), 2)
			if can_place.call(c3, c3 + Vector3i(12, 12, 12)):
				k.barrel(c3 + Vector3i(5, 0, 5), 3, 9)
				k.boots(c3 + Vector3i(1, 0, 9), Vector3i(1, 0, 0), Vector3i(0, 0, 1), true)
		&"spider_nest":
			# Thick corner cobwebs + silk-wrapped linen cocoons + glowing cyan cave fungus + moss creep!
			_place_corner_cobwebs(b, k, lo, hi)
			if can_place.call(c0, c0 + Vector3i(11, 10, 11)):
				_build_silk_cocoon(b, c0 + Vector3i(5, 0, 5))
			if can_place.call(c1, c1 + Vector3i(12, 10, 12)):
				b.fungus(c1.x + 6, c1.z + 6, fy, 5)
			if can_place.call(c2, c2 + Vector3i(12, 10, 12)):
				b.fungus(c2.x + 6, c2.z + 6, fy, 4)
			if can_place.call(c3, c3 + Vector3i(11, 10, 11)):
				_build_silk_cocoon(b, c3 + Vector3i(5, 0, 5))
			_spread_floor_moss(b, lo, hi, fy, 0.24, plan.seed + 101)
			if r.ceiling_style != &"plank":
				b.drape_life(lo, hi, 0.032, &"hmoss", 12, plan.seed + 201)
		&"cult_sanctum":
			# Crimson damask banners on solid walls + ritual candle rings + skull lecterns + grounded iron cage!
			var wm := _find_solid_wall_span(b, r, fy + 16, 12, 16)
			if not wm.is_empty():
				k.tapestry(wm.o, wm.a, wm.d, 12, 16)
			if can_place.call(c0, c0 + Vector3i(11, 14, 11)):
				_build_cult_candle_ring(b, k, c0 + Vector3i(5, 0, 5))
			if can_place.call(c1, c1 + Vector3i(11, 18, 11)):
				k.crate(c1 + Vector3i(2, 0, 2), Vector3i(7, 8, 7))
				k.item(&"skull_candle", c1 + Vector3i(3, 8, 3), Vector3i(1, 0, 0), Vector3i(0, 0, 1), plan.seed + 11)
			if can_place.call(c2, c2 + Vector3i(11, 18, 11)):
				_build_cult_iron_cage(b, c2 + Vector3i(1, 0, 1))
			if can_place.call(c3, c3 + Vector3i(10, 14, 10)):
				k.candelabra(c3 + Vector3i(5, 0, 5))
		&"bandit_hold":
			# Fortified war camp: armour rack, heraldic shield, war table w/ mugs/cheese, kegs, bedrolls & ginger cat!
			if can_place.call(c0, c0 + Vector3i(14, 34, 14)):
				k.armour(c0 + Vector3i(6, 0, 6))
			if can_place.call(c1, c1 + Vector3i(14, 14, 14)):
				k.table(c1 + Vector3i(1, 0, 1), 12, 8, 11)
				k.plate(c1 + Vector3i(5, 11, 5), &"cheese", plan.seed)
				k.mug(c1 + Vector3i(9, 11, 4), true)
				k.candle(c1 + Vector3i(3, 11, 3), 3)
			if can_place.call(c2, c2 + Vector3i(14, 12, 14)):
				k.barrel(c2 + Vector3i(5, 0, 5), 4, 11)
				k.crate(c2 + Vector3i(1, 0, 10), Vector3i(7, 7, 4))
			if can_place.call(c3, c3 + Vector3i(14, 10, 14)):
				if role == &"anteroom" or role == &"entrance":
					k.cat(c3 + Vector3i(7, 0, 7), &"ginger")
				else:
					k.bedroll(c3 + Vector3i(1, 0, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1), plan.seed + 3)
			if b.solid(lo.x + 12, fy + 22, lo.z - 1) and not b.solid(lo.x + 12, fy + 22, lo.z):
				k.shield(Vector3i(lo.x + 12, fy + 22, lo.z), plan.seed + 7, 1)
		&"flooded_ruin":
			# Shimmering floor puddles + lush floor moss + collapsed rubble mounds + driftwood crates + cyan fungus!
			_spread_floor_moss(b, lo, hi, fy, 0.34, plan.seed + 301)
			_biome_corner_puddle(b, lo.x + 13, fy, lo.z + 13, 5.2)
			_biome_corner_puddle(b, hi.x - 14, fy, hi.z - 14, 4.8)
			if can_place.call(c0, c0 + Vector3i(12, 10, 12)):
				_build_rubble_mound(b, c0 + Vector3i(5, 0, 5), b_prof.pillar_stone)
			if can_place.call(c1, c1 + Vector3i(12, 10, 12)):
				b.fungus(c1.x + 6, c1.z + 6, fy, 5)
			if can_place.call(c2, c2 + Vector3i(11, 10, 11)):
				k.crate(c2 + Vector3i(2, 0, 2), Vector3i(7, 7, 7))
			if r.ceiling_style != &"plank":
				b.drape_life(lo, hi, 0.036, &"hmoss", 13, plan.seed + 307)
				b.drape_life(lo, hi, 0.018, &"root", 10, plan.seed + 311)


static func _build_goblin_barricade(b: DungeonBuilder, o: Vector3i, span: int) -> void:
	# Grounded angled timber barricade with jagged wooden stakes (0 floating voxels!).
	for i in span:
		var bx := o.x + i
		var bz := o.z + (span - 1 - i)
		for dy in range(0, 7):
			b.put(bx, o.y + dy, bz, &"dtimber", 0 if dy < 2 else 2)
			if i + 1 < span:
				b.put(bx + 1, o.y + dy, bz, &"dplank", 1)
		if posmod(i, 3) == 1:
			for dy in range(7, 11):
				b.put(bx, o.y + dy, bz, &"dtimber", 3)
			b.put(bx, o.y + 11, bz, &"bone", 2)


static func _build_floor_campfire(b: DungeonBuilder, c: Vector3i) -> void:
	# Grounded stone ring + crossed logs + bright glowing ember core + firelight anchor!
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			var d := Vector2(dx, dz).length()
			if d >= 2.8 and d <= 4.3:
				b.put(c.x + dx, c.y, c.z + dz, &"dcobble", 1 + posmod(dx + dz, 3))
			elif d < 2.8:
				b.put(c.x + dx, c.y, c.z + dz, &"dtimber", 0)
				if d < 1.9:
					b.put(c.x + dx, c.y + 1, c.z + dz, &"ember", 1 + posmod(dx + dz, 2))
	b.put(c.x, c.y + 2, c.z, &"ember", 2)
	b.anchors.braziers.append(Vector3(c.x + 0.5, c.y + 5.0, c.z + 0.5))


static func _build_silk_cocoon(b: DungeonBuilder, c: Vector3i) -> void:
	# Grounded silk-wrapped ovoid cocoon bundle in linen/canvas tones (spider_nest signature!).
	for dy in range(0, 8):
		for dz in range(-4, 5):
			for dx in range(-3, 4):
				var n := Vector3(dx / 3.4, (dy - 3.5) / 4.2, dz / 4.2)
				if n.length() <= 1.0:
					b.put(c.x + dx, c.y + dy, c.z + dz, &"linen", 0 if dy > 4 else 1)
	b.put(c.x, c.y + 8, c.z, &"linen", 0)


static func _place_corner_cobwebs(b: DungeonBuilder, k: BedroomKit, lo: Vector3i, hi: Vector3i) -> void:
	var cy := hi.y - 1
	if b.solid(lo.x, hi.y, lo.z) and b.solid(lo.x - 1, cy, lo.z) and b.solid(lo.x, cy, lo.z - 1):
		_grounded_cobweb(b, k, Vector3i(lo.x, cy, lo.z), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 9)
	if b.solid(hi.x - 1, hi.y, hi.z - 1) and b.solid(hi.x, cy, hi.z - 1) and b.solid(hi.x - 1, cy, hi.z):
		_grounded_cobweb(b, k, Vector3i(hi.x - 1, cy, hi.z - 1), Vector3i(-1, 0, 0), Vector3i(0, 0, -1), 9)


static func _grounded_cobweb(b: DungeonBuilder, k: BedroomKit, o: Vector3i, a: Vector3i, d: Vector3i, size: int) -> void:
	# Ensure solid corner anchor in ceiling/walls before hanging cobweb (0 floating web voxels!).
	k.cobweb(o, a, d, size)
	for s in range(0, size):
		var pa := o + a * s
		var pd := o + d * s
		b.put(pa.x, o.y, pa.z, &"linen", 0)
		b.put(pd.x, o.y, pd.z, &"linen", 0)


static func _build_cult_candle_ring(b: DungeonBuilder, k: BedroomKit, c: Vector3i) -> void:
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			var d := Vector2(dx, dz).length()
			if d >= 2.8 and d <= 4.1 and b.solid(c.x + dx, c.y - 1, c.z + dz):
				b.put(c.x + dx, c.y - 1, c.z + dz, &"damask", 1)
	for off: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
		k.candle(Vector3i(c.x + off.x, c.y, c.z + off.y), 3)
	b.put(c.x, c.y, c.z, &"bone", 2)
	b.put(c.x, c.y + 1, c.z, &"bone", 2)


static func _build_cult_iron_cage(b: DungeonBuilder, o: Vector3i) -> void:
	# Grounded floor-standing iron prison cage (8x8x16, zero floating iron!).
	var w := 8
	var h := 16
	b.box(o, o + Vector3i(w, 1, w), &"iron")
	b.box(o + Vector3i(0, h - 1, 0), o + Vector3i(w, h, w), &"iron")
	for x in w:
		for z in w:
			var edge := (x == 0 or x == w - 1 or z == 0 or z == w - 1)
			if edge and ((x == 0 or x == w - 1) and (z == 0 or z == w - 1) or posmod(x + z, 2) == 0):
				for y in range(1, h - 1):
					b.put(o.x + x, o.y + y, o.z + z, &"iron", 0)
	b.put(o.x + 3, o.y + 1, o.z + 3, &"bone", 1)
	b.put(o.x + 4, o.y + 1, o.z + 4, &"rag", 1)


static func _build_rubble_mound(b: DungeonBuilder, c: Vector3i, stone_grp: StringName) -> void:
	for dy in range(0, 6):
		var rad := 4.4 - dy * 0.72
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				if Vector2(dx, dz).length() <= rad:
					var h := VoxelVolume.hash3(c.x + dx, c.y + dy, c.z + dz)
					var g := &"dmoss" if (dy >= 3 and h > 0.55) else (stone_grp if h > 0.35 else &"ddirt")
					b.put(c.x + dx, c.y + dy, c.z + dz, g, int(h * 2.99))


static func _spread_floor_moss(b: DungeonBuilder, lo: Vector3i, hi: Vector3i, fy: int, density: float, seed_val: int) -> void:
	for z in range(lo.z + 1, hi.z - 1):
		for x in range(lo.x + 1, hi.x - 1):
			if not b.solid(x, fy - 1, z) or b.solid(x, fy, z):
				continue
			var n := VoxelVolume.value_noise(x / 7.0, z / 7.0, seed_val)
			if n > (1.0 - density):
				b.put(x, fy - 1, z, &"dmoss", int(VoxelVolume.hash3(x, fy, z) * 3.99))


static func _biome_corner_puddle(b: DungeonBuilder, cx: int, fy: int, cz: int, rad: float) -> void:
	for dz in range(-int(rad) - 1, int(rad) + 2):
		for dx in range(-int(rad) - 1, int(rad) + 2):
			var d := Vector2(dx, dz).length()
			if d <= rad and b.solid(cx + dx, fy - 1, cz + dz) and not b.solid(cx + dx, fy, cz + dz):
				b.put(cx + dx, fy - 1, cz + dz, &"seep" if d > rad * 0.55 else &"dwater", 0 if d > rad * 0.55 else 1)


# ---------- Pass 8: Strict content.gore pass (dark_anchors only!) ----------

static func _apply_dark_anchor(b: DungeonBuilder, plan: DungeonPlan, da: Dictionary, gore_level: StringName) -> void:
	var blo: Vector3i = da.bounds_lo
	var bhi: Vector3i = da.bounds_hi
	var fy: int = blo.y + 1
	var p: Vector3i = da.pos
	var wall_axis: int = int(da.get("wall_axis", 2))
	var wall_coord: int = int(da.get("wall_coord", blo.z))
	var inward: int = int(da.get("inward", 1))
	var inside_box := func(v: Vector3i) -> bool:
		return v.x >= blo.x and v.x < bhi.x and v.y >= blo.y and v.y < bhi.y and v.z >= blo.z and v.z < bhi.z

	var wx := wall_coord if wall_axis == 0 else clampi(p.x, blo.x + 2, bhi.x - 3)
	var wz := wall_coord if wall_axis == 2 else clampi(p.z, blo.z + 2, bhi.z - 3)
	var ax := (wx + inward) if wall_axis == 0 else wx
	var az := (wz + inward) if wall_axis == 2 else wz

	# Floor darkening / dried stains strictly inside bounds_lo..bounds_hi.
	for z in range(blo.z, bhi.z):
		for x in range(blo.x, bhi.x):
			if not b.solid(x, fy - 1, z) or b.solid(x, fy, z):
				continue
			var n := VoxelVolume.value_noise(x / 3.5, z / 3.5, plan.seed + 71)
			if gore_level == &"off":
				if n > 0.62:
					b.put(x, fy - 1, z, &"seep", 0)
			elif gore_level == &"low":
				if n > 0.66:
					b.put(x, fy - 1, z, &"stain", 0 if n > 0.78 else 1)
			else:
				if n > 0.52:
					b.put(x, fy - 1, z, &"stain", 0 if n > 0.68 else 1)

	if gore_level == &"off":
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var q := Vector3i(p.x + dx, fy, p.z + dz)
				if inside_box.call(q) and absi(dx) + absi(dz) <= 3 and b.solid(q.x, fy - 1, q.z):
					b.put(q.x, fy, q.z, &"canvas", 1)
					if absi(dx) <= 1 and absi(dz) <= 1 and inside_box.call(q + Vector3i(0, 1, 0)):
						b.put(q.x, fy + 1, q.z, &"canvas", 0)
		return

	# Low & Full: dry bones/rags + wall-bolted iron shackle chain (0 floating iron!).
	for off: Vector3i in [Vector3i(-1, 0, 0), Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, -1)]:
		var bp := Vector3i(p.x + off.x, fy, p.z + off.z)
		if inside_box.call(bp) and b.solid(bp.x, fy - 1, bp.z):
			b.put(bp.x, fy, bp.z, &"bone" if off.x != 0 else &"rag", 1)

	var mount_y := mini(bhi.y - 3, fy + 14)
	if inside_box.call(Vector3i(wx, mount_y, wz)) and b.solid(wx, mount_y, wz):
		var anchor_p := Vector3i(ax, mount_y, az)
		if inside_box.call(anchor_p):
			b.put(anchor_p.x, anchor_p.y, anchor_p.z, &"iron", 0)
			for dy in range(1, 7):
				var cp := Vector3i(ax, mount_y - dy, az)
				if inside_box.call(cp):
					b.put(cp.x, cp.y, cp.z, &"iron", dy % 2)
			var cuff_y := mount_y - 6
			var perp := Vector3i(0, 0, 1) if wall_axis == 0 else Vector3i(1, 0, 0)
			for s: int in [-1, 1]:
				var cf := Vector3i(ax + perp.x * s, cuff_y, az + perp.z * s)
				if inside_box.call(cf):
					b.put(cf.x, cf.y, cf.z, &"iron", 0)

	if gore_level == &"full":
		var perp := Vector3i(0, 0, 1) if wall_axis == 0 else Vector3i(1, 0, 0)
		for dy in range(2, mini(14, bhi.y - fy - 2)):
			for s in range(-4, 5):
				var wp := Vector3i(wx + perp.x * s, fy + dy, wz + perp.z * s)
				if inside_box.call(wp) and b.solid(wp.x, wp.y, wp.z):
					var sp := VoxelVolume.hash3(wp.x, wp.y, wp.z + plan.seed)
					if sp > 0.38:
						b.put(wp.x, wp.y, wp.z, &"stain", 0 if sp > 0.65 else 1)


# ---------- Shared utilities & coordinate offset helpers ----------

static func _floor_mosaic_inlay(b: DungeonBuilder, cx: int, fy: int, cz: int, r: int, accent_g := &"gold", base_g := &"cstone") -> void:
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var dist := Vector2(dx, dz).length()
			if dist > float(r) or not b.solid(cx + dx, fy - 1, cz + dz) or b.solid(cx + dx, fy, cz + dz):
				continue
			if absf(dist - float(r) + 0.5) < 1.1 or absi(dx) == 0 or absi(dz) == 0:
				b.put(cx + dx, fy - 1, cz + dz, base_g, 4 if base_g == &"cstone" else 0)
			elif dist < 3.2:
				b.put(cx + dx, fy - 1, cz + dz, accent_g, 2 if accent_g == &"gold" else 0)
			else:
				b.put(cx + dx, fy - 1, cz + dz, base_g, 2)


static func _floor_rug_inlay(b: DungeonBuilder, cx: int, fy: int, cz: int, rx: int, rz: int) -> void:
	for dz in range(-rz, rz + 1):
		for dx in range(-rx, rx + 1):
			var e := Vector2(dx / float(rx), dz / float(rz)).length()
			if e > 1.0 or not b.solid(cx + dx, fy - 1, cz + dz) or b.solid(cx + dx, fy, cz + dz):
				continue
			var ring := int(e * 4.5)
			var braid := posmod(int(atan2(dz, dx) * 6.0), 2)
			var grp := &"rug" if ring != 2 else &"apron"
			var sh := (1 + braid) if ring != 2 else 1
			if ring == 4:
				grp = &"gold"
				sh = 1
			b.put(cx + dx, fy - 1, cz + dz, grp, sh)


static func _find_solid_wall_span(b: DungeonBuilder, r: Dictionary, y0: int, w: int, h: int) -> Dictionary:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2
	var wall_cands := [
		{o = Vector3i(cx - w / 2, y0, hi.z),     a = Vector3i(1, 0, 0),  d = Vector3i(0, 0, 1)},
		{o = Vector3i(cx + w / 2, y0, lo.z - 1), a = Vector3i(-1, 0, 0), d = Vector3i(0, 0, -1)},
		{o = Vector3i(hi.x, y0, cz - w / 2),     a = Vector3i(0, 0, 1),  d = Vector3i(1, 0, 0)},
		{o = Vector3i(lo.x - 1, y0, cz + w / 2), a = Vector3i(0, 0, -1), d = Vector3i(-1, 0, 0)},
	]
	for wc: Dictionary in wall_cands:
		var o: Vector3i = wc.o
		var a: Vector3i = wc.a
		var d: Vector3i = wc.d
		var ok := true
		for i in w:
			for ky in range(0, h, 3):
				var wp := o + a * i + Vector3i(0, ky, 0)
				var front := wp - d
				if not b.solid(wp.x, wp.y, wp.z) or b.solid(front.x, front.y, front.z):
					ok = false
					break
			if not ok:
				break
		if ok:
			return wc
	return {}


static func _boxes_overlap(a_lo: Vector3i, a_hi: Vector3i, b_lo: Vector3i, b_hi: Vector3i, pad := 0) -> bool:
	return not (
		a_hi.x + pad <= b_lo.x or b_hi.x + pad <= a_lo.x or
		a_hi.z + pad <= b_lo.z or b_hi.z + pad <= a_lo.z
	)


static func _clear_of_dark(plan: DungeonPlan, blo: Vector3i, bhi: Vector3i, pad := 2) -> bool:
	for da: Dictionary in plan.dark_anchors:
		if _boxes_overlap(blo, bhi, da.bounds_lo, da.bounds_hi, pad):
			return false
	return true


static func _clear_of_mission_props(plan: DungeonPlan, blo: Vector3i, bhi: Vector3i, ent_pos: Vector3i, hero_pos: Vector3i) -> bool:
	for pt: Vector3i in [ent_pos, hero_pos]:
		if _boxes_overlap(blo, bhi, pt - Vector3i(6, 0, 6), pt + Vector3i(7, 26, 7), 2):
			return false
	for ky: Dictionary in plan.keys:
		var kp: Vector3i = ky.pos
		if _boxes_overlap(blo, bhi, kp - Vector3i(4, 0, 4), kp + Vector3i(5, 16, 5), 3):
			return false
	for pz: Dictionary in plan.puzzles:
		for sw: Dictionary in pz.get("switches", []):
			var sp: Vector3i = sw.pos
			if _boxes_overlap(blo, bhi, sp - Vector3i(4, 0, 4), sp + Vector3i(5, 16, 5), 3):
				return false
	for tr: Dictionary in plan.traps:
		if _boxes_overlap(blo, bhi, tr.trigger_lo, tr.trigger_hi, 3):
			return false
	return true


static func _is_standing_clear(b: DungeonBuilder, p: Vector3i) -> bool:
	var vol: VoxelVolume = b.volume
	var entries: Array = b.pal.get("_entries")
	if not b.inside(p.x, p.y - 1, p.z) or not b.inside(p.x, p.y + 31, p.z):
		return false
	var fl := vol.get_voxel(p.x, p.y - 1, p.z)
	if fl == 0 or float(entries[fl][1]) > 0.0:
		return false
	for dy in range(0, 32):
		var rad := 4 if dy < 26 else 0
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz <= 16:
					if not b.inside(p.x + dx, p.y + dy, p.z + dz):
						return false
					var vid := vol.get_voxel(p.x + dx, p.y + dy, p.z + dz)
					if vid != 0 and float(entries[vid][1]) <= 0.0:
						return false
	return true


static func _ensure_clear_standing_pos(b: DungeonBuilder, want: Vector3i, r: Dictionary) -> Vector3i:
	if _is_standing_clear(b, want):
		return want
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = int(r.floor_y)
	for rad in range(2, 40, 2):
		for dz in range(-rad, rad + 1, 2):
			for dx in range(-rad, rad + 1, 2):
				var cand := Vector3i(clampi(want.x + dx, lo.x + 6, hi.x - 6), fy, clampi(want.z + dz, lo.z + 6, hi.z - 6))
				if _is_standing_clear(b, cand):
					return cand
	return want


static func _offset_rooms(rooms: Dictionary, o: Vector3i) -> Dictionary:
	var out := {}
	for k: StringName in rooms:
		var r: Dictionary = (rooms[k] as Dictionary).duplicate(true)
		r.lo = (r.lo as Vector3i) + o
		r.hi = (r.hi as Vector3i) + o
		r.floor_y = int(r.floor_y) + o.y
		if r.has("mezz_y"):
			r.mezz_y = int(r.mezz_y) + o.y
		if r.has("mezz_lo"):
			r.mezz_lo = (r.mezz_lo as Vector3i) + o
			r.mezz_hi = (r.mezz_hi as Vector3i) + o
		var exs: Array = []
		for ex: Vector3i in r.get("exits", []):
			exs.append(ex + o)
		r.exits = exs
		out[k] = r
	return out


static func _offset_corridors(corrs: Array, o: Vector3i) -> Array:
	var out: Array = []
	for c: Dictionary in corrs:
		var cp := c.duplicate(true)
		cp.lo = (cp.lo as Vector3i) + o
		cp.hi = (cp.hi as Vector3i) + o
		cp.floor_y = int(cp.floor_y) + o.y
		cp.from_y = int(cp.from_y) + o.y
		cp.to_y = int(cp.to_y) + o.y
		out.append(cp)
	return out


static func _offset_doors(doors: Array, o: Vector3i) -> Array:
	var out: Array = []
	for d: Dictionary in doors:
		var dp := d.duplicate(true)
		dp.base = (dp.base as Vector3i) + o
		out.append(dp)
	return out


static func _offset_stairs(stairs: Array, o: Vector3i) -> Array:
	var out: Array = []
	for s: Dictionary in stairs:
		var sp := s.duplicate(true)
		sp.lo = (sp.lo as Vector3i) + o
		sp.hi = (sp.hi as Vector3i) + o
		sp.foot = (sp.foot as Vector3i) + o
		sp.top = (sp.top as Vector3i) + o
		sp.y_lo = int(sp.y_lo) + o.y
		sp.y_hi = int(sp.y_hi) + o.y
		if sp.has("corr_lo"):
			sp.corr_lo = (sp.corr_lo as Vector3i) + o
			sp.corr_hi = (sp.corr_hi as Vector3i) + o
		out.append(sp)
	return out


static func _offset_ladders(ladders: Array, o: Vector3i) -> Array:
	var out: Array = []
	for l: Dictionary in ladders:
		var lp := l.duplicate(true)
		for vk: String in ["corr_lo", "corr_hi", "bottom_pos", "top_pos", "rail_pos", "climb_lo", "climb_hi"]:
			if lp.has(vk):
				lp[vk] = (lp[vk] as Vector3i) + o
		lp.y_lo = int(lp.y_lo) + o.y
		lp.y_hi = int(lp.y_hi) + o.y
		lp.ceiling_y = int(lp.ceiling_y) + o.y
		out.append(lp)
	return out


static func _offset_pos_list(items: Array, o: Vector3i) -> Array:
	var out: Array = []
	for it: Dictionary in items:
		var cp := it.duplicate(true)
		if cp.has("pos"):
			cp.pos = (cp.pos as Vector3i) + o
		out.append(cp)
	return out


static func _offset_puzzles(puzzles: Array, o: Vector3i) -> Array:
	var out: Array = []
	for pz: Dictionary in puzzles:
		var cp := pz.duplicate(true)
		if cp.has("gate_pos"):
			cp.gate_pos = (cp.gate_pos as Vector3i) + o
		var sws: Array = []
		for sw: Dictionary in cp.get("switches", []):
			var swc := sw.duplicate(true)
			swc.pos = (swc.pos as Vector3i) + o
			sws.append(swc)
		cp.switches = sws
		out.append(cp)
	return out


static func _offset_traps(traps: Array, o: Vector3i) -> Array:
	var out: Array = []
	for tr: Dictionary in traps:
		var cp := tr.duplicate(true)
		cp.pos = (cp.pos as Vector3i) + o
		cp.trigger_lo = (cp.trigger_lo as Vector3i) + o
		cp.trigger_hi = (cp.trigger_hi as Vector3i) + o
		out.append(cp)
	return out


static func _offset_dark(anchors_in: Array, o: Vector3i) -> Array:
	var out: Array = []
	for a: Dictionary in anchors_in:
		var cp := a.duplicate(true)
		cp.pos = (cp.pos as Vector3i) + o
		cp.bounds_lo = (cp.bounds_lo as Vector3i) + o
		cp.bounds_hi = (cp.bounds_hi as Vector3i) + o
		out.append(cp)
	return out


static func _offset_water(pools: Array, o: Vector3i) -> Array:
	var out: Array = []
	for p: Dictionary in pools:
		var cp := p.duplicate(true)
		cp.lo = (cp.lo as Vector3i) + o
		cp.hi = (cp.hi as Vector3i) + o
		cp.surface_y = int(cp.surface_y) + o.y
		cp.cx = int(cp.cx) + o.x
		cp.cz = int(cp.cz) + o.z
		var exs: Array = []
		for ex: Vector3i in cp.get("exits", []):
			exs.append(ex + o)
		cp.exits = exs
		out.append(cp)
	return out


static func _offset_anchors(anc: Dictionary, o: Vector3i) -> Dictionary:
	if o == Vector3i.ZERO:
		return anc
	var res := anc.duplicate(true)
	var ov := Vector3(o)
	for k: String in ["torches", "braziers", "fungus", "lamps", "candles", "hearth", "cold", "stained", "steam", "drips", "seeps", "flies", "bugs"]:
		if res.has(k):
			var arr: Array = []
			for v in res[k]:
				arr.append((v as Vector3) + ov if v is Vector3 else (v as Vector3i) + o)
			res[k] = arr
	if res.has("water"):
		var warr: Array = []
		for wv: Vector3i in res.water:
			warr.append(wv + o)
		res.water = warr
	if res.has("shaft") and (res.shaft as Vector3i) != Vector3i.ZERO:
		res.shaft = (res.shaft as Vector3i) + o
	if res.has("sky") and (res.sky as Vector3) != Vector3.ZERO:
		res.sky = (res.sky as Vector3) + ov
	if res.has("doors"):
		for d: Dictionary in res.doors:
			if d.has("hinge"):
				d.hinge = (d.hinge as Vector3) + ov
	return res
