extends SceneTree
## M4 Procedural Small Dungeon Gate Suite + Negative Controls
## Run:
##   godot --headless --fixed-fps 60 --path spikes/m4_dungeon --script res://tests/test_m4_dungeon.gd
## Exit code = number of failed checks (0 = PASS).

const S := 1.0 / 16.0
const SEEDS := [
	{seed = 4001, biome = &"lakeland",     theme = &"reliquary"},
	{seed = 4002, biome = &"mixed_forest", theme = &"crypt"},
	{seed = 4003, biome = &"pine_upland",  theme = &"strongroom"},
	{seed = 4004, biome = &"deepwood",     theme = &"reliquary"},
	{seed = 4005, biome = &"meadow",       theme = &"crypt"},
	{seed = 4006, biome = &"cave",         theme = &"strongroom"},
]

var checks: Array = []
var summary: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks.append({ok = ok, msg = msg})
	print(("  [PASS] " if ok else "  [FAIL] ") + msg)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("=== M4 PROCEDURAL DUNGEON GATES ===")
	var t0 := Time.get_ticks_msec()

	var built_list: Array = []
	var lint_list: Array = []
	var hashes := {}
	var topologies := {}

	# ------------------------------------------------------------------
	# Gate 1: Determinism across runs & 6 distinct seeds/topologies/hashes
	# ------------------------------------------------------------------
	print("-- Gate 1: Determinism & 6-seed topology/hash variety --")
	var det_ok := true
	for cfg: Dictionary in SEEDS:
		var sd: int = cfg.seed
		var p1 := DungeonGrammar.generate(sd, cfg.biome, cfg.theme)
		var b1 := DungeonGrammar.build(p1, null, Vector3i.ZERO)
		var p2 := DungeonGrammar.generate(sd, cfg.biome, cfg.theme)
		var b2 := DungeonGrammar.build(p2, null, Vector3i.ZERO)

		var same_hash: bool = b1.hash == b2.hash and b1.hash != 0
		var same_bytes: bool = (b1.volume as VoxelVolume).get_data() == (b2.volume as VoxelVolume).get_data()
		var same_plan: bool = JSON.stringify(p1.to_dict()) == JSON.stringify(p2.to_dict())
		if not (same_hash and same_bytes and same_plan):
			det_ok = false
			check(false, "Seed %d determinism failed (hash=%s bytes=%s plan=%s)" % [sd, same_hash, same_bytes, same_plan])

		var n_rooms: int = (b1.rooms as Dictionary).size()
		var n_loops := 0
		for c: Dictionary in b1.corridors:
			if bool(c.is_loop):
				n_loops += 1
		var has_hero := (b1.rooms as Dictionary).has(&"hero_room")
		var has_vest := (b1.rooms as Dictionary).has(&"vestibule")
		var has_stair := not (b1.stair_links as Array).is_empty()
		var room_count_ok := n_rooms >= 5 and n_rooms <= 8
		check(room_count_ok and has_hero and has_vest and has_stair and n_loops >= 1,
			"Seed %d (%s/%s): rooms=%d loops=%d stairs=%d doors=%d hash=%d" % [
				sd, cfg.biome, cfg.theme, n_rooms, n_loops,
				(b1.stair_links as Array).size(), (b1.doors as Array).size(), b1.hash])

		hashes[b1.hash] = sd
		var rgrid := []
		for rid: StringName in p1.rooms:
			rgrid.append("%s:%s" % [rid, str((p1.rooms[rid] as Dictionary).get("grid", []))])
		rgrid.sort()
		var topo_sig := "%s|%s|%s|%s" % [
			str(p1.entrance_pos), str(p1.hero_room_pos), String(p1.theme_kind), ",".join(rgrid)
		]
		topologies[topo_sig] = sd
		built_list.append(b1)

	check(det_ok, "All 6 seeds reproduce byte-exact volumes, hashes, and serialized DungeonPlans")
	check(hashes.size() == SEEDS.size(), "All 6 seeds produce distinct voxel hashes (%d/%d)" % [hashes.size(), SEEDS.size()])
	check(topologies.size() == SEEDS.size(), "All 6 seeds produce distinct dungeon topologies (%d/%d)" % [topologies.size(), SEEDS.size()])

	# Verify VoxelWorld realizer integration (section-aligned stamp at non-zero origin).
	var vw := VoxelWorld.new()
	var origin := Vector3i(64, 0, 64)
	var p_vw := DungeonGrammar.generate(4001, &"lakeland", &"reliquary")
	var b_vw := DungeonGrammar.build(p_vw, vw, origin)
	var ent_vw: Vector3i = b_vw.entrance_pos
	var floor_id := vw.get_voxel(ent_vw.x, ent_vw.y - 1, ent_vw.z)
	var air_id := vw.get_voxel(ent_vw.x, ent_vw.y, ent_vw.z)
	check(floor_id != 0 and air_id == 0 and ent_vw == p_vw.entrance_pos + origin,
		"DungeonGrammar.build stamps cleanly into C++ VoxelWorld at origin %s (floor=%d air=%d)" % [origin, floor_id, air_id])

	# ------------------------------------------------------------------
	# Gate 2: Human-scale reachability lint + negative control
	# ------------------------------------------------------------------
	print("-- Gate 2: Reachability lint (SCALE.md) + walled-off negative control --")
	for i in built_list.size():
		var b: Dictionary = built_list[i]
		var cfg: Dictionary = SEEDS[i]
		var lr := DungeonWalkability.lint(b)
		lint_list.append(lr)
		check(lr.ok, "Seed %d (%s): reachable=%d cells, rooms=%d/%d, min_head=%d, path=%d pts | %s" % [
			cfg.seed, cfg.theme, lr.reached_cells, (lr.reached_rooms as Dictionary).size(),
			(b.rooms as Dictionary).size(), lr.min_headroom, (lr.path_to_hero as Array).size(),
			"OK" if lr.ok else ", ".join(lr.violations)])

	# Negative control: wall off every corridor leading into hero_room on seed 4001 -> MUST FAIL!
	var p_neg := DungeonGrammar.generate(4001, &"lakeland", &"reliquary")
	var b_neg := DungeonGrammar.build(p_neg, null, Vector3i.ZERO)
	var vol_neg: VoxelVolume = b_neg.volume
	var pal_neg: VoxelPalette = b_neg.pal
	var wall_id: int = pal_neg.groups[&"dcobble"][1]
	for c: Dictionary in b_neg.corridors:
		if c.from == &"hero_room" or c.to == &"hero_room":
			var clo: Vector3i = c.lo
			var chi: Vector3i = c.hi
			vol_neg.fill_box(clo, chi - Vector3i.ONE, wall_id)
	var lr_neg := DungeonWalkability.lint(b_neg)
	var caught_hero := false
	for v: String in lr_neg.violations:
		if v.contains("hero_room") or v.contains("HERO"):
			caught_hero = true
			break
	check(not lr_neg.ok and caught_hero,
		"Negative control (walled-off hero room): lint FAILS as intended (%s)" % ", ".join(lr_neg.violations))

	# ------------------------------------------------------------------
	# Gate 3: content.gore variants (off / low / full) anchor isolation
	# ------------------------------------------------------------------
	print("-- Gate 3: content.gore (off / low / full) dark-anchor isolation --")
	var p_off := DungeonGrammar.generate(4002, &"mixed_forest", &"crypt", &"off")
	var p_low := DungeonGrammar.generate(4002, &"mixed_forest", &"crypt", &"low")
	var p_full := DungeonGrammar.generate(4002, &"mixed_forest", &"crypt", &"full")
	var b_off := DungeonGrammar.build(p_off, null, Vector3i.ZERO)
	var b_low := DungeonGrammar.build(p_low, null, Vector3i.ZERO)
	var b_full := DungeonGrammar.build(p_full, null, Vector3i.ZERO)

	check(b_off.hash != b_low.hash and b_low.hash != b_full.hash and b_off.hash != b_full.hash,
		"Gore variants produce 3 distinct voxel hashes (off=%d, low=%d, full=%d)" % [b_off.hash, b_low.hash, b_full.hash])

	var diff_ol := _diff_outside_anchors(b_off.volume, b_low.volume, b_low.dark_anchors)
	var diff_lf := _diff_outside_anchors(b_low.volume, b_full.volume, b_full.dark_anchors)
	var diff_of := _diff_outside_anchors(b_off.volume, b_full.volume, b_full.dark_anchors)
	check(diff_ol.inside > 0 and diff_ol.outside == 0,
		"Gore off vs low: %d voxel diffs inside dark_anchors, %d outside" % [diff_ol.inside, diff_ol.outside])
	check(diff_lf.inside > 0 and diff_lf.outside == 0,
		"Gore low vs full: %d voxel diffs inside dark_anchors, %d outside" % [diff_lf.inside, diff_lf.outside])
	check(diff_of.inside > 0 and diff_of.outside == 0,
		"Gore off vs full: %d voxel diffs inside dark_anchors, %d outside" % [diff_of.inside, diff_of.outside])

	# ------------------------------------------------------------------
	# Gate 4: Collision coverage + real CharacterBody3D walkthrough + 0-fall sweep + negative control
	# ------------------------------------------------------------------
	print("-- Gate 4: Collision coverage + CharacterBody3D walkthrough + 0-fall sweep --")
	for idx: int in [0, 1, 2]:  # reliquary, crypt, strongroom (covers both descending & ascending stairs!)
		var b: Dictionary = built_list[idx]
		var lr: Dictionary = lint_list[idx]
		var cfg: Dictionary = SEEDS[idx]
		var phys_res: Dictionary = await _physics_walkthrough(b, lr, cfg.seed, true)
		check(phys_res.coverage_missing == 0,
			"Seed %d (%s) collision coverage: 0/%d room floor probes missing" % [cfg.seed, cfg.theme, phys_res.coverage_total])
		check(phys_res.reached_hero and phys_res.falls == 0 and phys_res.fall_guards == 0 and phys_res.stair_mantles == 0,
			"Seed %d (%s) RigActor walkthrough: hero=%s falls=%d fall_guards=%d stair_mantles=%d steps=%d" % [
				cfg.seed, cfg.theme, phys_res.reached_hero, phys_res.falls, phys_res.fall_guards,
				phys_res.stair_mantles, phys_res.ground_steps])

	# Negative control: legacy/no-collision MUST fail with falls!
	var neg_phys: Dictionary = await _physics_walkthrough(built_list[0], lint_list[0], 4001, false)
	check(neg_phys.falls > 0 and neg_phys.coverage_missing > 0,
		"Negative control (no collision): FAILS as intended (falls=%d, missing_probes=%d)" % [
			neg_phys.falls, neg_phys.coverage_missing])

	# Summarize & write JSON artifact
	var fails := 0
	for c: Dictionary in checks:
		if not c.ok:
			fails += 1
	var elapsed := Time.get_ticks_msec() - t0
	summary = {
		total = checks.size(),
		failed = fails,
		elapsed_ms = elapsed,
		checks = checks,
	}
	var out_f := FileAccess.open("res://results/dungeon_gates.json", FileAccess.WRITE)
	if out_f:
		out_f.store_string(JSON.stringify(summary, "  "))
	print("M4 DUNGEON GATES: %s (%d/%d passed, %d ms)" % ["PASS" if fails == 0 else "FAIL", checks.size() - fails, checks.size(), elapsed])
	quit(fails)


func _diff_outside_anchors(va: VoxelVolume, vb: VoxelVolume, anchors: Array) -> Dictionary:
	var da := va.get_data()
	var db := vb.get_data()
	var sz := va.get_size()
	var sx := sz.x
	var szz := sz.z
	var inside_c := 0
	var outside_c := 0
	for i in da.size():
		if da[i] == db[i]:
			continue
		var x := i % sx
		var rem := i / sx
		var z := rem % szz
		var y := rem / szz
		var in_any := false
		for a: Dictionary in anchors:
			var lo: Vector3i = a.bounds_lo
			var hi: Vector3i = a.bounds_hi
			if x >= lo.x and x < hi.x and y >= lo.y and y < hi.y and z >= lo.z and z < hi.z:
				in_any = true
				break
		if in_any:
			inside_c += 1
		else:
			outside_c += 1
	return {inside = inside_c, outside = outside_c}


func _physics_walkthrough(built: Dictionary, lr: Dictionary, seed_val: int, with_collision: bool) -> Dictionary:
	var scene := Node3D.new()
	root.add_child(scene)
	var vol: VoxelVolume = built.volume
	if with_collision:
		for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, true):
			var faces: PackedVector3Array = ch.faces
			if not faces.is_empty():
				RigWorld.add_collision(scene, faces)
	await physics_frame
	await physics_frame

	# 1. Collision coverage check over every room floor center & stair landing.
	var space := scene.get_world_3d().direct_space_state
	var cov_total := 0
	var cov_missing := 0
	for rid: StringName in built.rooms:
		var r: Dictionary = built.rooms[rid]
		var cx: int = (r.lo.x + r.hi.x) / 2
		var cz: int = (r.lo.z + r.hi.z) / 2
		var fy: int = r.floor_y
		if rid == &"hero_room":
			var hp: Vector3i = built.hero_room_pos
			cx = hp.x
			cz = hp.z
		cov_total += 1
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(cx + 0.5, fy + 8.0, cz + 0.5) * S,
			Vector3(cx + 0.5, fy - 4.0, cz + 0.5) * S, 1))
		if hit.is_empty():
			cov_missing += 1

	# 2. Spawn real RigActor (via CommandBus + PlayerSlots, NO player singletons).
	var mat := StandardMaterial3D.new()
	var slots := PlayerSlots.new()
	var bus := CommandBus.new(slots)
	var ent: Vector3i = built.entrance_pos
	var start_pos := Vector3(ent.x + 0.5, ent.y + 0.5, ent.z + 0.5) * S
	var actor := RigWorld.spawn_actor(scene, start_pos, 0.0, mat, mat, RigParts.villager(), &"", 1000 + seed_val)
	actor.standalone = false
	actor.slot = slots.join(actor.actor_id)
	bus.register_actor(actor.actor_id, actor.execute)
	var src := CommandSource.new(bus, actor.actor_id, actor.slot)

	await physics_frame
	for i in 12:
		bus.step(i)
		actor.tick(1.0 / 60.0)
		await physics_frame

	var min_floor_m := float(mini(built.plan.floor_y, built.plan.upper_floor_y) - 6) * S
	var falls := 0
	if actor.global_position.y < min_floor_m:
		falls += 1

	var reached_hero := false
	var path: Array = lr.path_to_hero
	var tick_n := 20
	if with_collision and not path.is_empty():
		var hero_v: Vector3i = built.hero_room_pos
		var hero_m := Vector3(hero_v.x + 0.5, hero_v.y, hero_v.z + 0.5) * S
		for wp_i in range(1, path.size()):
			var wp: Vector3i = path[wp_i]
			var target := Vector3(wp.x + 0.5, wp.y, wp.z + 0.5) * S
			for f in 180:
				var pos := actor.global_position
				if pos.y < min_floor_m:
					falls += 1
				var delta := Vector3(target.x - pos.x, 0.0, target.z - pos.z)
				if delta.length() < 4.0 * S and absf(pos.y - target.y) < 6.0 * S:
					break
				var dnorm := delta.normalized()
				src.send(&"move", {"dir": dnorm})
				src.send(&"look", {"yaw": atan2(dnorm.x, dnorm.z), "pitch": 0.0})
				bus.step(tick_n)
				tick_n += 1
				actor.tick(1.0 / 60.0)
				await physics_frame
		src.send(&"move", {"dir": Vector3.ZERO})
		for f in 10:
			bus.step(tick_n)
			tick_n += 1
			actor.tick(1.0 / 60.0)
			await physics_frame
		var final_pos := actor.global_position
		var dist_h := Vector2(final_pos.x - hero_m.x, final_pos.z - hero_m.z).length()
		reached_hero = dist_h < 18.0 * S and absf(final_pos.y - hero_m.y) < 5.0 * S

		# 3. 0-fall drop sweep across every room center.
		for rid: StringName in built.rooms:
			var r: Dictionary = built.rooms[rid]
			var rx: int = (r.lo.x + r.hi.x) / 2 if rid != &"hero_room" else int(built.hero_room_pos.x)
			var rz: int = (r.lo.z + r.hi.z) / 2 if rid != &"hero_room" else int(built.hero_room_pos.z)
			var ry: int = r.floor_y
			actor.global_position = Vector3(rx + 0.5, ry + 10.0, rz + 0.5) * S
			actor.velocity = Vector3.ZERO
			for f in 45:
				bus.step(tick_n)
				tick_n += 1
				actor.tick(1.0 / 60.0)
				await physics_frame
			if actor.global_position.y < float(ry - 4) * S:
				falls += 1
	else:
		# Negative control (no collision): step 60 frames and expect falling through the floor.
		for f in 60:
			bus.step(tick_n)
			tick_n += 1
			actor.tick(1.0 / 60.0)
			await physics_frame
		if actor.global_position.y < min_floor_m:
			falls += 1

	var res := {
		coverage_total = cov_total,
		coverage_missing = cov_missing,
		reached_hero = reached_hero,
		falls = falls,
		fall_guards = actor.fall_guards,
		stair_mantles = actor.air_steps,
		ground_steps = actor.ground_steps,
	}
	scene.queue_free()
	await physics_frame
	await physics_frame
	return res
