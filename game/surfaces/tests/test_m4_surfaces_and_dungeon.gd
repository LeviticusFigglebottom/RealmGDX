extends SceneTree
## In-Game Integration Suite for DungeonGrammar (3 Hero Rooms across 6 Biomes), DungeonWalkability,
## ValleySurfaces (canonical CommandOps folding + $i64 persistence + Rule 8 consensus), and MaterialAudio.
##
## Run (twice for bit-identical determinism check):
##   godot --headless --fixed-fps 60 --path game --script res://surfaces/tests/test_m4_surfaces_and_dungeon.gd

const S := 1.0 / 16.0
const SEEDS := [
	{seed = 4001, biome = &"lakeland",         theme = &"flooded_reliquary", canon = &"reliquary"},
	{seed = 4002, biome = &"mixed_forest",     theme = &"collapsed_crypt",   canon = &"crypt"},
	{seed = 4003, biome = &"pine_upland",      theme = &"bandit_strongroom", canon = &"strongroom"},
	{seed = 4004, biome = &"deepwood",         theme = &"reliquary",         canon = &"reliquary"},
	{seed = 4005, biome = &"temperate_meadow", theme = &"crypt",             canon = &"crypt"},
	{seed = 4006, biome = &"underdeep",        theme = &"strongroom",        canon = &"strongroom"},
]

const SINGLETON_PATTERNS := [
	[r'static var (the_)?player ', "a static player variable"],
	[r'static var (local_)?(player|controller)s?\s*[:=]', "a static player/controller store"],
	[r'static var player_\w+', "a static per-player store"],
	[r'/root/(Player|player)', "a fixed /root/Player path"],
	[r'get_node(_or_null)?\("(%|\.\./)*Player"\)', "a node path to Player"],
	[r'get_first_node_in_group\(&?"player"\)', "the player group lookup"],
	[r'add_to_group\(&?"player"\)', "a player group"],
	[r'PlayerController\.(instance|current|singleton)', "a controller singleton"],
	[r'Engine\.(register|get)_singleton\(&?"Player', "an engine singleton for the player"],
	[r'\b(is_local_player|local_player)\b', "a local-player flag in sim code"],
]

var _passed := 0
var _failed := 0
var _digest := {
	dungeons = {},
	gore = {},
	surfaces = {},
	audio = {},
	controls = {},
}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, msg: String) -> void:
	if ok:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		print("  [FAIL] " + msg)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	print("=== M4 SURFACES & SMALL DUNGEON IN-GAME GATE SUITE ===")

	_gate_static_lint()
	await _gate_dungeons()
	_gate_surfaces_and_audio()

	var elapsed := Time.get_ticks_msec() - t0
	var digest_hex := RealmRng.hash_variant(_digest)
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("=== SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate 0: Static lint (zero singletons, zero raw RNG)

func _gate_static_lint() -> void:
	print("\n-- Gate 0: Static Lint (zero player singletons & zero raw RNG) --")
	var regs := []
	for p: Array in SINGLETON_PATTERNS:
		var r := RegEx.new()
		r.compile(p[0])
		regs.append([r, p[1]])
	var rng_re := RegEx.new()
	rng_re.compile("(?<![.\\w])(randf|randi|randf_range|randi_range|randomize)\\s*\\(")

	var files: Array[String] = [
		"res://world/dungeons/dungeon_grammar.gd",
		"res://world/dungeons/dungeon_walkability.gd",
		"res://surfaces/valley_surfaces.gd",
		"res://surfaces/material_audio.gd",
	]
	var hits: Array[String] = []
	for fp: String in files:
		var txt := FileAccess.get_file_as_string(fp)
		var lines := txt.split("\n")
		for i in lines.size():
			var ln := lines[i]
			if ln.strip_edges().begins_with("#"):
				continue
			if rng_re.search(ln) != null:
				hits.append("%s:%d (raw RNG)" % [fp, i + 1])
			for rp: Array in regs:
				if (rp[0] as RegEx).search(ln):
					hits.append("%s:%d (%s)" % [fp, i + 1, rp[1]])
	_check(hits.is_empty(), "Zero player singletons & zero raw RNG across %d dungeon/surface files (%s)" % [
		files.size(), "CLEAN" if hits.is_empty() else "; ".join(hits)])


# ===================================================================== Part A: DungeonGrammar & DungeonWalkability

func _gate_dungeons() -> void:
	print("\n-- Gate 1: DungeonGrammar (3 Hero Rooms x 6 Biomes, $i64 Plan JSON, VoxelWorld Origins) --")
	var built_list: Array = []
	var lint_list: Array = []
	var hashes := {}
	var topologies := {}
	var det_ok := true

	for cfg: Dictionary in SEEDS:
		var sd: int = cfg.seed
		var p1 := DungeonGrammar.generate(sd, cfg.biome, cfg.theme)
		var b1 := DungeonGrammar.build(p1, null, Vector3i.ZERO)
		var p2 := DungeonGrammar.generate(sd, cfg.biome, cfg.theme)
		var b2 := DungeonGrammar.build(p2, null, Vector3i.ZERO)

		var same_hash: bool = b1.hash == b2.hash and b1.hash != 0
		var same_bytes: bool = (b1.volume as VoxelVolume).get_data() == (b2.volume as VoxelVolume).get_data()
		var same_plan: bool = p1.to_json() == p2.to_json()
		if not (same_hash and same_bytes and same_plan):
			det_ok = false
		var n_rooms: int = (b1.rooms as Dictionary).size()
		var n_loops := 0
		for c: Dictionary in b1.corridors:
			if bool(c.is_loop):
				n_loops += 1
		var ok: bool = p1 is DungeonPlan and p1.theme_kind == cfg.canon and p1.biome == cfg.biome \
			and n_rooms >= 5 and n_rooms <= 8 and (b1.rooms as Dictionary).has(&"hero_room") \
			and (b1.rooms as Dictionary).has(&"vestibule") and not (b1.stair_links as Array).is_empty() and n_loops >= 1
		_check(ok, "Seed %d (%s/%s->%s): rooms=%d loops=%d stairs=%d doors=%d" % [
			sd, p1.biome, cfg.theme, p1.theme_kind, n_rooms, n_loops,
			(b1.stair_links as Array).size(), (b1.doors as Array).size()])

		hashes[b1.hash] = sd
		var rgrid := []
		for rid: StringName in p1.rooms:
			rgrid.append("%s:%s" % [rid, str((p1.rooms[rid] as Dictionary).get("grid", []))])
		rgrid.sort()
		var topo_sig := "%s|%s|%s|%s" % [str(p1.entrance_pos), str(p1.hero_room_pos), String(p1.theme_kind), ",".join(rgrid)]
		topologies[topo_sig] = sd
		_digest.dungeons[str(sd)] = [RealmRng.to_hex64(int(b1.hash)), String(p1.theme_kind), n_rooms, n_loops]
		built_list.append(b1)

	_check(det_ok, "All 6 dungeon seeds reproduce byte-exact volumes, hashes, and canonical JSON plans")
	_check(hashes.size() == SEEDS.size(), "All 6 dungeon seeds produce distinct voxel hashes (%d/6)" % hashes.size())
	_check(topologies.size() == SEEDS.size(), "All 6 dungeon seeds produce distinct topologies (%d/6)" % topologies.size())

	# Legacy biome alias compatibility
	var p_am := DungeonGrammar.generate(4005, &"meadow", &"collapsed_crypt")
	var p_ac := DungeonGrammar.generate(4006, &"cave", &"bandit_strongroom")
	_check(p_am.biome == &"temperate_meadow" and p_am.theme_kind == &"crypt" and p_ac.biome == &"underdeep" and p_ac.theme_kind == &"strongroom",
		"Biome & hero-room aliases resolve cleanly (meadow/collapsed_crypt, cave/bandit_strongroom)")

	# $i64-safe Plan JSON round-trip with genuine >2^53 seed!
	var big_seed: int = 0x0123_4567_89AB_CDEF
	var p_big := DungeonGrammar.generate(big_seed, &"lakeland", &"flooded_reliquary")
	var b_big1 := DungeonGrammar.build(p_big, null, Vector3i.ZERO)
	var j_big := p_big.to_json()
	var p_big_rt := DungeonGrammar.Plan.from_json(j_big)
	var b_big2 := DungeonGrammar.build(p_big_rt, null, Vector3i.ZERO)
	_check(j_big.contains("\"$i64\"") and p_big_rt != null and p_big_rt.seed == big_seed and b_big1.hash == b_big2.hash,
		"DungeonGrammar.Plan $i64 JSON round-trip preserves 64-bit seed & rebuilds exact voxel hash")

	# VoxelWorld non-zero origins (aligned + unaligned) on unified realm_voxel DLL
	var vw_al := VoxelWorld.new()
	var org_al := Vector3i(64, 0, 64)
	var p_vw := DungeonGrammar.generate(4001, &"lakeland", &"flooded_reliquary")
	var b_vw := DungeonGrammar.build(p_vw, vw_al, org_al)
	var ent_vw: Vector3i = b_vw.entrance_pos
	var lr_al := DungeonWalkability.lint(b_vw)
	_check(vw_al.get_voxel(ent_vw.x, ent_vw.y - 1, ent_vw.z) != 0 and vw_al.get_voxel(ent_vw.x, ent_vw.y, ent_vw.z) == 0 and lr_al.ok,
		"VoxelWorld aligned origin %s passes floor/air & walkability (reached=%d)" % [org_al, lr_al.reached_cells])

	var vw_un := VoxelWorld.new()
	var org_un := Vector3i(10, 0, 10)
	var b_un := DungeonGrammar.build(p_vw, vw_un, org_un)
	var ent_un: Vector3i = b_un.entrance_pos
	var lr_un := DungeonWalkability.lint(b_un)
	_check(vw_un.get_voxel(ent_un.x, ent_un.y - 1, ent_un.z) != 0 and vw_un.get_voxel(ent_un.x, ent_un.y, ent_un.z) == 0 and lr_un.ok,
		"VoxelWorld unaligned origin %s passes floor/air & walkability" % org_un)

	# Gate 2: Walkability lint + 4 negative controls
	print("\n-- Gate 2: DungeonWalkability Lint (all 6 seeds) + 4 Negative Controls --")
	for i in built_list.size():
		var b: Dictionary = built_list[i]
		var cfg: Dictionary = SEEDS[i]
		var lr := DungeonWalkability.lint(b)
		lint_list.append(lr)
		_check(lr.ok, "Walkability seed %d (%s): reached=%d min_head=%d path=%d" % [
			cfg.seed, cfg.canon, lr.reached_cells, lr.min_headroom, (lr.path_to_hero as Array).size()])

	# Neg 1: blocked_hero_room
	var b_neg1 := DungeonGrammar.build(DungeonGrammar.generate(4001, &"lakeland", &"flooded_reliquary"), null, Vector3i.ZERO)
	var wall_id: int = (b_neg1.pal as VoxelPalette).groups[&"dcobble"][1]
	for c: Dictionary in b_neg1.corridors:
		if c.from == &"hero_room" or c.to == &"hero_room":
			(b_neg1.volume as VoxelVolume).fill_box(c.lo, c.hi - Vector3i.ONE, wall_id)
	var lr_neg1 := DungeonWalkability.lint(b_neg1)
	_check(not lr_neg1.ok and _has_violation(lr_neg1.violations, "HERO"),
		"NegControl blocked_hero_room fails walkability (%s)" % ", ".join(lr_neg1.violations))
	_digest.controls["blocked_hero_room"] = not lr_neg1.ok

	# Neg 2: low_headroom (<32)
	var b_neg2 := DungeonGrammar.build(DungeonGrammar.generate(4001, &"lakeland", &"flooded_reliquary"), null, Vector3i.ZERO)
	var vr: Dictionary = b_neg2.rooms[&"vestibule"]
	(b_neg2.volume as VoxelVolume).fill_box(Vector3i(vr.lo.x, int(vr.floor_y) + 27, vr.lo.z), Vector3i(vr.hi.x - 1, int(vr.floor_y) + 30, vr.hi.z - 1), wall_id)
	var lr_neg2 := DungeonWalkability.lint(b_neg2)
	_check(not lr_neg2.ok and _has_violation(lr_neg2.violations, "HEADROOM_LOW"),
		"NegControl low_headroom (+27) fails walkability")
	_digest.controls["dungeon_low_headroom"] = not lr_neg2.ok

	# Neg 3: narrow_stair (<16)
	var b_neg3 := DungeonGrammar.build(DungeonGrammar.generate(4001, &"lakeland", &"flooded_reliquary"), null, Vector3i.ZERO)
	var st0: Dictionary = b_neg3.stair_links[0]
	var slo: Vector3i = st0.lo
	var shi: Vector3i = st0.hi
	if int(st0.axis) == 0:
		(b_neg3.volume as VoxelVolume).fill_box(slo, Vector3i(shi.x - 1, shi.y - 1, slo.z + 11), wall_id)
	else:
		(b_neg3.volume as VoxelVolume).fill_box(slo, Vector3i(slo.x + 11, shi.y - 1, shi.z - 1), wall_id)
	var lr_neg3 := DungeonWalkability.lint(b_neg3)
	_check(not lr_neg3.ok and _has_violation(lr_neg3.violations, "STAIR_VOXEL_WIDTH"),
		"NegControl narrow_stair fails walkability")
	_digest.controls["dungeon_narrow_stair"] = not lr_neg3.ok

	# Neg 4: barred_door
	var b_neg4 := DungeonGrammar.build(DungeonGrammar.generate(4001, &"lakeland", &"flooded_reliquary"), null, Vector3i.ZERO)
	var dr0: Dictionary = b_neg4.doors[0]
	var dn: Vector3i = dr0.n
	var dside := Vector3i(absi(dn.z), 0, absi(dn.x))
	if dn.x > 0 or dn.z < 0:
		dside = -dside
	for s in range(-int(dr0.w) / 2, int(dr0.w) - int(dr0.w) / 2):
		if s == 0:
			continue
		for y in range(18, 22):
			var bp: Vector3i = (dr0.base as Vector3i) + dside * s + Vector3i(0, y, 0)
			(b_neg4.volume as VoxelVolume).set_voxel(bp.x, bp.y, bp.z, wall_id)
	var lr_neg4 := DungeonWalkability.lint(b_neg4)
	_check(not lr_neg4.ok and _has_violation(lr_neg4.violations, "DOOR_BLOCKED"),
		"NegControl barred_door fails walkability")
	_digest.controls["dungeon_barred_door"] = not lr_neg4.ok

	# Gate 3: Gore isolation + Reliquary VoxelLiquid + 20-seed Crypt sweep + Prop grounding
	print("\n-- Gate 3: Gore Isolation, Reliquary VoxelLiquid, Crypt 20-Seed Sweep & Prop Grounding --")
	var b_off := DungeonGrammar.build(DungeonGrammar.generate(4002, &"mixed_forest", &"collapsed_crypt", &"off"), null, Vector3i.ZERO)
	var b_low := DungeonGrammar.build(DungeonGrammar.generate(4002, &"mixed_forest", &"collapsed_crypt", &"low"), null, Vector3i.ZERO)
	var b_full := DungeonGrammar.build(DungeonGrammar.generate(4002, &"mixed_forest", &"collapsed_crypt", &"full"), null, Vector3i.ZERO)
	_check(b_off.hash != b_low.hash and b_low.hash != b_full.hash and b_off.hash != b_full.hash,
		"content.gore off/low/full produce 3 distinct voxel hashes")
	var d_ol := _diff_outside_anchors(b_off.volume, b_low.volume, b_low.dark_anchors)
	var d_lf := _diff_outside_anchors(b_low.volume, b_full.volume, b_full.dark_anchors)
	_check(d_ol.inside > 0 and d_ol.outside == 0 and d_lf.inside > 0 and d_lf.outside == 0,
		"content.gore diffs strictly confined to dark_anchors (0 outside)")
	_digest.gore["hashes"] = [RealmRng.to_hex64(int(b_off.hash)), RealmRng.to_hex64(int(b_low.hash)), RealmRng.to_hex64(int(b_full.hash))]

	# Reliquary VoxelLiquid water field >= 25% + valid ArrayMesh on unified realm_voxel DLL!
	for ridx: int in [0, 3]:
		var rb: Dictionary = built_list[ridx]
		var rhr: Dictionary = rb.rooms[&"hero_room"]
		var area_total: int = (int(rhr.hi.x) - int(rhr.lo.x)) * (int(rhr.hi.z) - int(rhr.lo.z))
		var wf: RefCounted = DungeonGrammar.build_water_field(rb)
		var lvls: PackedFloat32Array = wf.get("levels")
		var wcells := 0
		for v: float in lvls:
			if v > 0.0:
				wcells += 1
		var pct := float(wcells) * 100.0 / float(area_total)
		var lmesh: ArrayMesh = wf.call(&"build_liquid_mesh", 8)
		_check(pct >= 25.0 and lmesh != null and lmesh.get_surface_count() > 0,
			"Seed %d Reliquary VoxelLiquid water basin: %.1f%% (>=25%%), surfaces=%d" % [
				SEEDS[ridx].seed, pct, lmesh.get_surface_count() if lmesh else 0])

	# 20-seed Crypt sweep
	var crypt_camps := 0
	var crypt_min_oss := 100.0
	for csd in range(4000, 4020):
		var cb := DungeonGrammar.build(DungeonGrammar.generate(csd, &"mixed_forest", &"collapsed_crypt"), null, Vector3i.ZERO)
		var chr: Dictionary = cb.rooms[&"hero_room"]
		for bp: Vector3 in cb.anchors.get("braziers", []):
			if bp.x >= chr.lo.x and bp.x <= chr.hi.x and bp.z >= chr.lo.z and bp.z <= chr.hi.z:
				crypt_camps += 1
				break
		crypt_min_oss = minf(crypt_min_oss, _measure_ossuary_intact_pct(cb))
	_check(crypt_camps == 20 and crypt_min_oss >= 95.0,
		"20-seed Crypt sweep: squatter camp=%d/20, min ossuary=%.1f%%" % [crypt_camps, crypt_min_oss])

	# Prop grounding across all 6 seeds
	var float_torches := 0
	var float_lanterns := 0
	var strongroom_bars_ok := true
	for i in built_list.size():
		var b: Dictionary = built_list[i]
		var vol: VoxelVolume = b.volume
		for tp: Vector3 in b.anchors.get("torches", []):
			if not _torch_grounded(vol, tp):
				float_torches += 1
		for lp: Vector3 in b.anchors.get("lamps", []):
			if not _lantern_grounded(vol, lp):
				float_lanterns += 1
		for cp: Vector3 in b.anchors.get("cold", []):
			if not _lantern_grounded(vol, cp):
				float_lanterns += 1
		if SEEDS[i].canon == &"strongroom":
			var bars := 0
			for d: Dictionary in b.doors:
				if d.style == &"bars":
					bars += 1
			if bars == 0:
				strongroom_bars_ok = false
	_check(float_torches == 0 and float_lanterns == 0 and strongroom_bars_ok,
		"6-seed prop grounding & strongroom portcullis (float_torches=%d, float_lanterns=%d, bars=%s)" % [
			float_torches, float_lanterns, strongroom_bars_ok])

	# Gate 4: Real RigActor Fwd+Rev Physics Walkthrough across all 3 Hero Room themes + Negative Control
	print("\n-- Gate 4: RigActor Fwd+Rev Physics Walkthrough (all 6 seeds) + No-Collision Negative Control --")
	for idx in built_list.size():
		var b: Dictionary = built_list[idx]
		var lr: Dictionary = lint_list[idx]
		var cfg: Dictionary = SEEDS[idx]
		var phys_res: Dictionary = await _physics_walkthrough(b, lr, cfg.seed, true)
		_check(phys_res.coverage_missing == 0 and phys_res.reached_hero and phys_res.reached_ent_rev and phys_res.falls == 0 and phys_res.fall_guards == 0 and phys_res.stair_mantles == 0,
			"Seed %d (%s) RigActor Fwd+Rev: cov=%d/%d hero=%s rev=%s falls=%d mantles=%d" % [
				cfg.seed, cfg.canon, phys_res.coverage_total - phys_res.coverage_missing, phys_res.coverage_total,
				phys_res.reached_hero, phys_res.reached_ent_rev, phys_res.falls, phys_res.stair_mantles])

	var neg_phys: Dictionary = await _physics_walkthrough(built_list[0], lint_list[0], 4001, false)
	_check(neg_phys.falls > 0 and neg_phys.coverage_missing > 0,
		"NegControl (dungeon no-collision): FAILS as intended (falls=%d, missing=%d)" % [neg_phys.falls, neg_phys.coverage_missing])
	_digest.controls["dungeon_no_collision"] = neg_phys.falls > 0 and neg_phys.coverage_missing > 0


# ===================================================================== Part B: ValleySurfaces, Canonical CommandOps & MaterialAudio

func _gate_surfaces_and_audio() -> void:
	print("\n-- Gate 5: Canonical CommandOps Folding (NO duplicate near-aliases!) --")
	var sim := ValleySurfaces.new(777)

	var no_dupes := (not CommandOps.has(&"market_buy")) and (not CommandOps.has(&"market_sell")) \
		and (not CommandOps.has(&"pay_fine")) and (not CommandOps.has(&"sleep_rest"))
	var canon_builtins := CommandOps.has(&"buy") and CommandOps.route(&"buy") == CommandOps.Route.SIM \
		and CommandOps.has(&"sell") and CommandOps.route(&"sell") == CommandOps.Route.SIM \
		and CommandOps.has(&"pay") and CommandOps.route(&"pay") == CommandOps.Route.SIM \
		and CommandOps.has(&"rest") and CommandOps.route(&"rest") == CommandOps.Route.SIM
	var distinct_verbs := [
		&"rent_room", &"day_labour", &"discover_tile", &"add_map_pin", &"add_journal",
		&"issue_fine", &"resist_fine", &"agree_compression", &"set_price_mult",
		&"toggle_needs_mode", &"tick_needs",
	]
	var distinct_ok := true
	for v: StringName in distinct_verbs:
		if not CommandOps.has(v) or CommandOps.route(v) != CommandOps.Route.SIM:
			distinct_ok = false
	_check(no_dupes, "Zero duplicate near-alias ops registered (market_buy/market_sell/pay_fine/sleep_rest absent)")
	_check(canon_builtins and distinct_ok, "Canonical built-in ops (buy/sell/pay/rest) & %d distinct SIM verbs registered" % distinct_verbs.size())

	print("\n-- Gate 6: ValleySurfaces 2-Player Isolation, Canonical Ops, Rule 8 & Negative Controls --")
	# Use genuine 64-bit person_ids (> 2^53) to prove full $i64 lossless safety!
	var pid0: int = 0x0123_4567_89AB_0010
	var pid1: int = 0x0123_4567_89AB_0020
	sim.join_player(0, pid0, 100)
	sim.join_player(1, pid1, 100)
	sim.set_hp(0, 45)
	sim.set_hp(1, 80)

	var p1_hash_before := sim.slot_hash(1)
	var p1_dict_before := RealmRng.canonical_json(sim.slot_to_dict(1))

	# Drive Slot 0 wet_cold exposure
	for _i in 60:
		sim.tick_needs(0, 0.1, {in_water = true, submersion = 0.85, ambient_temp_c = 5.0})
	sim.flush()
	var p0_wc: Dictionary = sim.needs.call(&"state_of", 0)
	_check(float(p0_wc.wetness) > 70.0 and float(p0_wc.cold) > 40.0,
		"Slot 0 wet_cold exposure tracked via tick_needs (wet=%.1f, cold=%.1f)" % [float(p0_wc.wetness), float(p0_wc.cold)])

	# Negative control: rest without lease rejected
	sim.submit(0, &"rest", {kind = &"sleep", hours = 8, inn_id = &"sunken_flagon"})
	sim.flush()
	_check(int(sim.player_state(0).rest_count) == 0 and int(sim.player_state(0).hp) == 45,
		"NegControl: canonical rest(kind=sleep) without room lease is rejected")

	# Rule 8 (2+ players): Slot 0 alone requesting rest holds world_hour until Slot 1 agrees!
	var hr0 := sim.world_hour
	sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	sim.submit(0, &"rest", {kind = &"sleep", hours = 8, inn_id = &"sunken_flagon"})
	sim.flush()
	_check(sim.world_hour == hr0 and bool(sim.pending_compression.active) and int(sim.player_state(0).rest_count) == 0,
		"NegControl Rule 8: 2-player rest holds world_hour=%d until both players agree" % sim.world_hour)
	_digest.controls["rule8_holds_clock"] = sim.world_hour == hr0 and bool(sim.pending_compression.active)

	# Day labour pays Slot 0 exact wages without jumping 2-player clock
	var coin_before_work := int(sim.player_state(0).coin)
	sim.submit(0, &"day_labour", {workplace = &"smithy"})
	sim.submit(0, &"day_labour", {workplace = &"sawmill"})
	sim.submit(0, &"day_labour", {workplace = &"farmstead"})
	sim.flush()
	_check(int(sim.player_state(0).coin) == coin_before_work + 56 and int(sim.player_state(0).shifts_worked) == 3 and sim.world_hour == hr0,
		"day_labour pays exact wages (+56 cp) without unilateral 2-player clock jump")

	# Fines via canonical &"pay" {kind = &"fine", fine_id = ...}
	sim.submit(0, &"issue_fine", {jurisdiction = &"harrow_ford", amount = 16, reason = &"trespass"})
	sim.flush()
	sim.submit(0, &"pay", {kind = &"fine", fine_id = 1})
	sim.flush()
	_check(int(sim.player_state(0).bounty) == 0 and not bool(sim.player_state(0).wanted),
		"Canonical pay(kind=fine) settles fine #1 cleanly")
	sim.submit(0, &"issue_fine", {jurisdiction = &"harrow_ford", amount = 20, reason = &"brawl"})
	sim.flush()
	sim.submit(0, &"resist_fine", {fine_id = 2})
	sim.flush()
	_check(bool(sim.player_state(0).wanted) and int(sim.player_state(0).bounty) == 30,
		"resist_fine escalates fine #2 bounty 20->30 & sets wanted=true")

	# Market trade via canonical &"buy" / &"sell" {source = &"market", good = ..., qty = ...} + map/pins/journal
	sim.submit(0, &"buy", {source = &"market", good = &"grain", qty = 4})
	sim.submit(0, &"sell", {source = &"market", good = &"grain", qty = 1})
	sim.submit(0, &"discover_tile", {tile = Vector2i(3, 4), kind = &"reliquary_entrance"})
	sim.submit(0, &"discover_tile", {tile = Vector2i(4, 4), kind = &"ford"})
	sim.submit(0, &"add_map_pin", {pos = Vector2i(3, 4), label = "Flooded Reliquary", confidence = 90})
	sim.submit(0, &"add_journal", {kind = &"quest", title = "Find the stolen relic", body = "Rumour points past the mill."})
	sim.flush()

	var p0_mid := sim.player_state(0)
	_check(int(p0_mid.inventory[&"grain"]) == 3 and (p0_mid.map_discovered as Dictionary).size() == 2 and (p0_mid.journal as Array).size() >= 8,
		"Canonical buy/sell + discover_tile/add_map_pin/add_journal update Slot 0 cleanly")
	_check(sim.slot_hash(1) == p1_hash_before and RealmRng.canonical_json(sim.slot_to_dict(1)) == p1_dict_before,
		"2-PLAYER ISOLATION: Slot 1 map, journal, wallet, fines, and needs 100% untouched")

	# Slot 1 agrees -> Rule 8 resolves pending sleep!
	sim.submit(1, &"agree_compression", {agree = true})
	sim.flush()
	var p0_rested := sim.player_state(0)
	var p0_wc_after: Dictionary = sim.needs.call(&"state_of", 0)
	_check(sim.world_hour == hr0 + 8 and int(p0_rested.hp) == 100 and float(p0_wc_after.wetness) == 0.0 and float(p0_wc_after.cold) == 0.0 and int(p0_rested.rest_count) == 1,
		"Rule 8 consensus: Slot 1 agreement resolves sleep & advances world_hour (%d->%d)" % [hr0, sim.world_hour])

	# Reverse isolation: Slot 1 discovers tile & buys timber
	var p0_hash_mid := sim.slot_hash(0)
	sim.submit(1, &"discover_tile", {tile = Vector2i(10, 12), kind = &"pine_ridge"})
	sim.submit(1, &"buy", {source = &"market", good = &"timber", qty = 2})
	sim.flush()
	_check(sim.slot_hash(0) == p0_hash_mid and (sim.player_state(1).map_discovered as Dictionary).has(Vector2i(10, 12)) and not (sim.player_state(0).map_discovered as Dictionary).has(Vector2i(10, 12)),
		"Reverse isolation: Slot 1 map/trade does not leak into Slot 0")

	# $i64 persistence round-trip BEFORE leaving slot 1 (tests active 2-player state + 64-bit person_ids!)
	print("\n-- Gate 7: $i64-Safe to_dict/from_dict & Canonical JSON Persistence Round-Trip --")
	var pre_digest := sim.state_digest()
	var json_save := sim.encode_json()
	var restored := ValleySurfaces.decode_json(json_save)
	var post_digest := restored.state_digest() if restored != null else ""
	_check(json_save.contains("\"$i64\"") and restored != null and post_digest == pre_digest \
		and int(restored.player_state(0).person_id) == pid0 and int(restored.player_state(1).person_id) == pid1 \
		and restored.slot_hash(0) == sim.slot_hash(0) and restored.slot_hash(1) == sim.slot_hash(1),
		"$i64 JSON save/load round-trip preserves exact 64-bit person_ids, slots, map, journal & digest")
	_digest.surfaces["save_digest"] = pre_digest

	# Continue executing commands on restored instance to prove last_client_seq persisted cleanly!
	var err_after_load := restored.submit(0, &"discover_tile", {tile = Vector2i(7, 8), kind = &"crypt_ridge"})
	restored.flush()
	_check(err_after_load == "" and (restored.player_state(0).map_discovered as Dictionary).has(Vector2i(7, 8)),
		"Restored ValleySurfaces accepts subsequent sequenced commands cleanly")

	# PlayerSlots.leave() + single-player auto-agree
	sim.slots.leave(1)
	var left_err := sim.submit(1, &"day_labour", {workplace = &"smithy"})
	sim.flush()
	_check(left_err != "" and int(sim.player_state(1).shifts_worked) == 0,
		"PlayerSlots.leave(1) rejects further commands cleanly")
	var sp_hr0 := sim.world_hour
	sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	sim.submit(0, &"rest", {kind = &"sleep", hours = 8, inn_id = &"sunken_flagon"})
	sim.flush()
	_check(sim.world_hour == sp_hr0 + 8 and int(sim.player_state(0).rest_count) == 2,
		"Rule 8 single-player auto-agree advances world_hour immediately (%d->%d)" % [sp_hr0, sim.world_hour])

	# toggle_needs_mode op check
	for _i in 30:
		sim.tick_needs(0, 0.1, {in_water = true, submersion = 0.9, ambient_temp_c = 4.0})
	sim.flush()
	var wet_before_off: float = float(sim.needs.call(&"state_of", 0).wetness)
	sim.submit(0, &"toggle_needs_mode", {mode = &"off"})
	sim.flush()
	var st_after_off: Dictionary = sim.needs.call(&"state_of", 0)
	_check(wet_before_off > 40.0 and sim.needs.get("mode") == &"off" and float(st_after_off.wetness) == 0.0 and float(st_after_off.cold) == 0.0,
		"toggle_needs_mode(off) cleanly resets wet_cold needs to 0")

	# Dynamic 2x famine pricing, low-coin negative controls, overflow guards & replay determinism
	print("\n-- Gate 8: Dynamic Pricing, Low-Coin & Exploit Negative Controls, Replay Determinism --")
	var shop_sim := ValleySurfaces.new(909)
	shop_sim.join_player(0, 0x2001, 500)
	var buy_1x := shop_sim.buy_price(&"grain")
	var sell_1x := shop_sim.sell_price(&"grain")
	shop_sim.submit(0, &"buy", {source = &"market", good = &"grain", qty = 2})
	shop_sim.flush()
	var coin_after_norm := int(shop_sim.player_state(0).coin)
	shop_sim.submit(0, &"set_price_mult", {good = &"grain", mult_bp = 20000, reason = &"famine"})
	shop_sim.flush()
	var buy_2x := shop_sim.buy_price(&"grain")
	var sell_2x := shop_sim.sell_price(&"grain")
	shop_sim.submit(0, &"buy", {source = &"market", good = &"grain", qty = 5})
	shop_sim.flush()
	var coin_after_buy := int(shop_sim.player_state(0).coin)
	shop_sim.submit(0, &"sell", {source = &"market", good = &"grain", qty = 3})
	shop_sim.flush()
	var coin_after_sell := int(shop_sim.player_state(0).coin)
	_check(buy_2x == buy_1x * 2 and sell_2x == sell_1x * 2 and coin_after_norm - coin_after_buy == buy_2x * 5 and coin_after_sell - coin_after_buy == sell_2x * 3,
		"2x famine multiplier & canonical buy/sell coin accounting exact")

	for _ni in 10:
		shop_sim.tick_needs(0, 0.1, {in_water = true, submersion = 0.8, ambient_temp_c = 6.0})
	shop_sim.flush()
	var replayed := ValleySurfaces.replay(909, [{player_slot = 0, person_id = 0x2001, coin = 500}], shop_sim.command_log)
	_check(replayed.state_digest() == shop_sim.state_digest() and replayed.slot_hash(0) == shop_sim.slot_hash(0),
		"Command replay reproduces bit-identical state_digest")
	_digest.surfaces["replay_digest"] = shop_sim.state_digest()

	# Low-coin negative control (buy & rent_room BOTH rejected!)
	var poor_sim := ValleySurfaces.new(404)
	poor_sim.join_player(0, 0x4001, 5)
	poor_sim.submit(0, &"buy", {source = &"market", good = &"grain", qty = 1})
	poor_sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	poor_sim.flush()
	var poor_p0 := poor_sim.player_state(0)
	var low_coin_ok := int(poor_p0.coin) == 5 and int(poor_p0.inventory[&"grain"]) == 0 and not bool(poor_p0.rented_room.active)
	_check(low_coin_ok, "NegControl: low coin (5 cp) rejects both buy (12 cp) and rent_room (12 cp)")
	_digest.controls["low_coin_rejects_buy_rent"] = low_coin_ok

	# Exploit/overflow/bad-type guards
	var sec_sim := ValleySurfaces.new(313)
	sec_sim.join_player(0, 0x3001, 100)
	sec_sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 800000000000000000})
	sec_sim.submit(0, &"buy", {source = &"market", good = &"grain", qty = -5})
	sec_sim.submit(0, &"buy", {source = &"market", good = &"grain", qty = 0})
	sec_sim.submit(0, &"sell", {source = &"market", good = &"grain", qty = -3})
	sec_sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = -4})
	sec_sim.submit(0, &"issue_fine", {jurisdiction = &"harrow_ford", amount = -50, reason = &"neg"})
	var bad_type_err := sec_sim.submit(0, &"discover_tile", {tile = "not_a_vec2i", kind = &"forest"})
	sec_sim.submit(0, &"discover_tile", {tile = Vector2i(1, 2), kind = &"forest"})
	sec_sim.flush()
	var sec_p0 := sec_sim.player_state(0)
	_check(int(sec_p0.coin) == 100 and (sec_p0.fines as Array).is_empty() and bad_type_err != "" and (sec_p0.map_discovered as Dictionary).has(Vector2i(1, 2)),
		"Exploit guards reject overflow/negative/zero/bad-type commands cleanly")

	# Resist-fine cap guard
	sec_sim.submit(0, &"issue_fine", {jurisdiction = &"harrow_ford", amount = 1000, reason = &"heist"})
	sec_sim.flush()
	for _ri in 90:
		sec_sim.submit(0, &"resist_fine", {fine_id = 1})
		sec_sim.flush()
	var f_amt: int = int((sec_sim.player_state(0).fines as Array)[0].amount)
	sec_sim.submit(0, &"pay", {kind = &"fine", fine_id = 1})
	sec_sim.flush()
	_check(f_amt > 0 and f_amt <= ValleySurfaces.MAX_FINE and int(sec_sim.player_state(0).coin) == 100 and bool(sec_sim.player_state(0).wanted),
		"Resist-fine cap prevents int64 overflow (capped=%d)" % f_amt)

	# Gate 9: MaterialAudio cue mapping & cross-slot bark isolation
	print("\n-- Gate 9: MaterialAudio Cue Mapping & Cross-Slot Bark Isolation --")
	var aud := sim.audio
	aud.play_surface(0, VoxelPalette.Surface.STONE, &"step")
	aud.play_surface(0, VoxelPalette.Surface.WOOD, &"step")
	aud.play_surface(0, VoxelPalette.Surface.SEEP, &"land")
	var cues_ok := aud.surface_cue(VoxelPalette.Surface.STONE, &"step") == &"step_stone" \
		and aud.surface_cue(VoxelPalette.Surface.WOOD, &"step") == &"step_wood" \
		and aud.surface_cue(VoxelPalette.Surface.METAL, &"hit") == &"clang_metal" \
		and aud.surface_cue(VoxelPalette.Surface.GLASS, &"hit") == &"clink_glass" \
		and aud.surface_cue(VoxelPalette.Surface.SEEP, &"land") == &"splash"
	var s0_barks := aud.events_for_slot(0).filter(func(e: Dictionary) -> bool: return e.kind == &"bark" and (e.notes_hz as Array).size() >= 2)
	_check(cues_ok and s0_barks.size() >= 4, "MaterialAudio cue mapping & deterministic bark contours (%d barks)" % s0_barks.size())

	var a_clean := MaterialAudio.new()
	var s1_sfx_a := a_clean.play_sfx(1, &"step_stone")
	var s1_bark_a := a_clean.voice_bark(1, &"guard", &"guard", "Keep the peace.")
	var a_busy := MaterialAudio.new()
	for _k in 7:
		a_busy.play_sfx(0, &"coin_clink")
		a_busy.voice_bark(0, &"merchant", &"merchant", "Fine goods.")
	var s1_sfx_b := a_busy.play_sfx(1, &"step_stone")
	var s1_bark_b := a_busy.voice_bark(1, &"guard", &"guard", "Keep the peace.")
	_check(absf(float(s1_sfx_a.pitch) - float(s1_sfx_b.pitch)) < 0.0001 and s1_bark_a.notes_hz == s1_bark_b.notes_hz,
		"MaterialAudio per-slot isolation: Slot 0 events never perturb Slot 1 pitch or bark notes")
	_digest.audio["slot1_bark"] = s1_bark_a.notes_hz


# ===================================================================== helpers

static func _has_violation(viols: Array, needle: String) -> bool:
	for v: String in viols:
		if v.contains(needle):
			return true
	return false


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


func _measure_ossuary_intact_pct(cb: Dictionary) -> float:
	var hr: Dictionary = cb.rooms[&"hero_room"]
	var vol: VoxelVolume = cb.volume
	var lo: Vector3i = hr.lo
	var hi: Vector3i = hr.hi
	var fy: int = hr.floor_y
	var along_x: bool = int(hr.hero_axis) == 0
	var oss_end: int = int(hr.get("ossuary_end", 1))
	var total := 0
	var solid_c := 0
	if along_x:
		var ox := hi.x - 1 if oss_end > 0 else lo.x
		for z in range(lo.z + 6, hi.z - 6):
			for y in range(fy + 4, hi.y - 8):
				total += 1
				if vol.get_voxel(ox, y, z) != 0:
					solid_c += 1
	else:
		var oz := hi.z - 1 if oss_end > 0 else lo.z
		for x in range(lo.x + 6, hi.x - 6):
			for y in range(fy + 4, hi.y - 8):
				total += 1
				if vol.get_voxel(x, y, oz) != 0:
					solid_c += 1
	return float(solid_c) * 100.0 / float(maxi(1, total))


func _torch_grounded(vol: VoxelVolume, anchor: Vector3) -> bool:
	var hx := int(floor(anchor.x))
	var hy := int(floor(anchor.y - 3.0)) - 6
	var hz := int(floor(anchor.z))
	for dir: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var p1 := Vector3i(hx, hy, hz) + dir
		var p2 := Vector3i(hx, hy, hz) + dir * 2
		var p3 := Vector3i(hx, hy, hz) + dir * 3
		if vol.get_voxel(p1.x, p1.y, p1.z) != 0 and vol.get_voxel(p2.x, p2.y, p2.z) != 0 and vol.get_voxel(p3.x, p3.y, p3.z) != 0:
			return true
	return false


func _lantern_grounded(vol: VoxelVolume, anchor: Vector3) -> bool:
	var lx := int(floor(anchor.x))
	var ly := int(floor(anchor.y)) + 4
	var lz := int(floor(anchor.z))
	var sz := vol.get_size()
	for y in range(ly, mini(sz.y - 1, ly + 22)):
		var cur := vol.get_voxel(lx, y, lz)
		var alt := vol.get_voxel(lx + 1, y, lz)
		if cur == 0 and alt == 0:
			return false
		if cur != 0 and vol.get_voxel(lx + 1, y, lz) != 0 and vol.get_voxel(lx - 1, y, lz) != 0 and vol.get_voxel(lx, y, lz + 1) != 0:
			return true
	return true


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
	var reached_ent_rev := false
	var tick_n := 20
	if with_collision and not (lr.path_to_hero as Array).is_empty():
		var hero_v: Vector3i = built.hero_room_pos
		var hero_m := Vector3(hero_v.x + 0.5, hero_v.y, hero_v.z + 0.5) * S
		var ent_m := Vector3(ent.x + 0.5, ent.y, ent.z + 0.5) * S

		var res_fwd := await _walk_path(actor, src, bus, lr.path_to_hero, tick_n, min_floor_m)
		tick_n = int(res_fwd.tick_n)
		falls += int(res_fwd.falls)
		var fp := actor.global_position
		reached_hero = Vector2(fp.x - hero_m.x, fp.z - hero_m.z).length() < 18.0 * S and absf(fp.y - hero_m.y) < 5.0 * S

		var path_rev: Array = lr.get("path_from_hero", [])
		if not path_rev.is_empty():
			var res_rev := await _walk_path(actor, src, bus, path_rev, tick_n, min_floor_m)
			tick_n = int(res_rev.tick_n)
			falls += int(res_rev.falls)
			var ep := actor.global_position
			reached_ent_rev = Vector2(ep.x - ent_m.x, ep.z - ent_m.z).length() < 18.0 * S and absf(ep.y - ent_m.y) < 5.0 * S

		for rid: StringName in built.rooms:
			var r: Dictionary = built.rooms[rid]
			var rx: int = (r.lo.x + r.hi.x) / 2 if rid != &"hero_room" else int(built.hero_room_pos.x)
			var rz: int = (r.lo.z + r.hi.z) / 2 if rid != &"hero_room" else int(built.hero_room_pos.z)
			var ry: int = r.floor_y
			actor.global_position = Vector3(rx + 0.5, ry + 10.0, rz + 0.5) * S
			actor.velocity = Vector3.ZERO
			for _f in 45:
				bus.step(tick_n)
				tick_n += 1
				actor.tick(1.0 / 60.0)
				await physics_frame
			if actor.global_position.y < float(ry - 4) * S:
				falls += 1
	else:
		for _f in 60:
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
		reached_ent_rev = reached_ent_rev,
		falls = falls,
		fall_guards = actor.fall_guards,
		stair_mantles = actor.air_steps,
		ground_steps = actor.ground_steps,
	}
	scene.queue_free()
	await physics_frame
	await physics_frame
	return res


func _walk_path(actor: RigActor, src: CommandSource, bus: CommandBus, path: Array, tick_n: int, min_floor_m: float) -> Dictionary:
	var falls := 0
	for wp_i in range(1, path.size()):
		var wp: Vector3i = path[wp_i]
		var target := Vector3(wp.x + 0.5, wp.y, wp.z + 0.5) * S
		for _f in 180:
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
	for _f in 10:
		bus.step(tick_n)
		tick_n += 1
		actor.tick(1.0 / 60.0)
		await physics_frame
	return {tick_n = tick_n, falls = falls}
