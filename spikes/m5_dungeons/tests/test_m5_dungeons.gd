extends SceneTree
## M5 Track 3 — Mission-Graph Dungeons Automated Headless Gate Suite + Negative Controls.
## Run:
##   godot --headless --fixed-fps 60 --path spikes/m5_dungeons --script res://tests/test_m5_dungeons.gd
## Exit code = number of failed checks (0 = PASS).

const S := 1.0 / 16.0

var checks: Array = []
var summary: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks.append({ok = ok, msg = msg})
	print(("  [PASS] " if ok else "  [FAIL] ") + msg)


static func _has_violation(viols: Array, needle: String) -> bool:
	for v: String in viols:
		if v.contains(needle):
			return true
	return false


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("=== M5 MISSION-GRAPH DUNGEONS GATE SUITE ===")
	var t0 := Time.get_ticks_msec()

	var built_12: Array = []
	var lint_12: Array = []
	var hashes_12 := {}
	var topos_12 := {}
	var builder_seen := {}
	var occupant_seen := {}
	var hero_seen := {}
	var matrix_report: Array = []

	# ==================================================================
	# Gate D1: 12 Distinct Dungeons (4 Builder Eras x 5 Occupant Eras x 2 Hero Templates)
	# ==================================================================
	print("-- Gate D1: 12 Distinct Dungeons + MissionLint + Collision + Gore + VoxelWorld --")
	var all_12_lint_ok := true
	var all_12_col_ok := true
	var master_hash_acc: int = 1469598103934665603

	for cfg: Dictionary in MissionGraph.MATRIX_12:
		var sd: int = int(cfg.seed)
		var b_era: StringName = cfg.builder_era
		var o_era: StringName = cfg.occupant_era
		var h_tpl: StringName = cfg.hero_template
		builder_seen[b_era] = true
		occupant_seen[o_era] = true
		hero_seen[h_tpl] = true

		var plan := MissionGraph.generate(sd, b_era, o_era, h_tpl, &"low")
		var built := MissionDungeonBuilder.build(plan, null, Vector3i.ZERO)
		var lr := MissionLint.lint(built)
		var col_res := await _probe_collision_coverage(built, true)

		hashes_12[built.hash] = sd
		var topo := MissionGraph.topology_signature(plan)
		topos_12[topo] = sd
		master_hash_acc = hash([master_hash_acc, sd, built.hash, topo])

		var n_loops := 0
		for e: Dictionary in plan.mission_edges:
			if bool(e.is_loop):
				n_loops += 1
		var n_locks := 0
		for d: Dictionary in plan.doors:
			if bool(d.locked):
				n_locks += 1

		var ok_this: bool = bool(lr.ok) and int(col_res.missing) == 0 and int(lr.floating_voxels) == 0 and n_loops >= 1 and n_locks >= 2 and plan.ladder_links.size() >= 1
		if not bool(lr.ok):
			all_12_lint_ok = false
		if int(col_res.missing) > 0:
			all_12_col_ok = false

		check(ok_this, "Seed %d [%s -> %s | %s]: rooms=%d loops=%d locks=%d traps=%d ladders=%d reached=%d head=%d float=%d col=%d/%d | %s" % [
			sd, b_era, o_era, h_tpl,
			(plan.rooms as Dictionary).size(), n_loops, n_locks, plan.traps.size(), plan.ladder_links.size(),
			int(lr.reached_cells), int(lr.min_headroom), int(lr.floating_voxels),
			int(col_res.total) - int(col_res.missing), int(col_res.total),
			"OK" if ok_this else ", ".join(lr.violations)
		])

		matrix_report.append({
			seed = sd,
			builder_era = String(b_era),
			occupant_era = String(o_era),
			hero_template = String(h_tpl),
			archetype = String(plan.mission_archetype),
			rooms = (plan.rooms as Dictionary).size(),
			loops = n_loops,
			locks = n_locks,
			traps = plan.traps.size(),
			ladders = plan.ladder_links.size(),
			stairs = plan.stair_links.size(),
			reached_cells = int(lr.reached_cells),
			min_headroom = int(lr.min_headroom),
			floating_voxels = int(lr.floating_voxels),
			collision_ok = int(col_res.missing) == 0,
			lint_ok = bool(lr.ok),
			voxel_hash = built.hash,
		})

		built_12.append(built)
		lint_12.append(lr)

	check(builder_seen.size() == 4 and occupant_seen.size() == 5 and hero_seen.size() == 2,
		"D1 Matrix era/template coverage: %d/4 builder eras, %d/5 occupant eras, %d/2 hero templates" % [
			builder_seen.size(), occupant_seen.size(), hero_seen.size()])
	check(hashes_12.size() == 12,
		"D1 Distinct voxel hashes: %d/12 unique" % hashes_12.size())
	check(topos_12.size() == 12,
		"D1 Distinct mission topologies: %d/12 unique" % topos_12.size())
	check(all_12_lint_ok and all_12_col_ok,
		"D1 All 12 dungeons pass MissionLint (reachability + solvability + 0 floaters + 0 missing collision)")

	# Gore isolation check (off / low / full strictly inside dark_anchors bounds)
	var p_goff := MissionGraph.generate(5004, &"clan_crypt", &"spider_nest", &"sunken_sanctum", &"off")
	var p_glow := MissionGraph.generate(5004, &"clan_crypt", &"spider_nest", &"sunken_sanctum", &"low")
	var p_gfull := MissionGraph.generate(5004, &"clan_crypt", &"spider_nest", &"sunken_sanctum", &"full")
	var b_goff := MissionDungeonBuilder.build(p_goff)
	var b_glow := MissionDungeonBuilder.build(p_glow)
	var b_gfull := MissionDungeonBuilder.build(p_gfull)
	var diff_ol := _diff_outside_anchors(b_goff.volume, b_glow.volume, b_glow.dark_anchors)
	var diff_lf := _diff_outside_anchors(b_glow.volume, b_gfull.volume, b_gfull.dark_anchors)
	var lr_goff := MissionLint.lint(b_goff)
	var lr_gfull := MissionLint.lint(b_gfull)
	check(b_goff.hash != b_glow.hash and b_glow.hash != b_gfull.hash and diff_ol.outside == 0 and diff_lf.outside == 0 and diff_ol.inside > 0 and diff_lf.inside > 0 and lr_goff.ok and lr_gfull.ok,
		"D1 Gore isolation (off/low/full): inside_diffs=(%d,%d) outside_diffs=(%d,%d) floaters=(%d,%d)" % [
			diff_ol.inside, diff_lf.inside, diff_ol.outside, diff_lf.outside, lr_goff.floating_voxels, lr_gfull.floating_voxels])

	# VoxelWorld non-zero origin stamp check
	var vw := VoxelWorld.new()
	var vw_org := Vector3i(64, 0, 64)
	var p_vw := MissionGraph.generate(5001, &"imperial_vault", &"goblin_warren", &"sunken_sanctum")
	var b_vw := MissionDungeonBuilder.build(p_vw, vw, vw_org)
	var vw_ent: Vector3i = b_vw.entrance_pos
	var vw_fl := vw.get_voxel(vw_ent.x, vw_ent.y - 1, vw_ent.z)
	var vw_air := vw.get_voxel(vw_ent.x, vw_ent.y, vw_ent.z)
	var lr_vw := MissionLint.lint(b_vw)
	check(vw_fl != 0 and vw_air == 0 and lr_vw.ok,
		"D1 VoxelWorld non-zero origin %s stamp & lint PASS (floor=%d air=%d reached=%d)" % [vw_org, vw_fl, vw_air, lr_vw.reached_cells])

	# D1 Adversarial unknown/empty eras + extreme int64 seeds (0, -1, INT64_MAX, INT64_MIN)
	const INT64_MAX_V := 9223372036854775807
	const INT64_MIN_V := -9223372036854775807 - 1
	var p_unk0 := MissionGraph.generate(0, &"", &"", &"", &"")
	var p_unk1 := MissionGraph.generate(-1, &"bogus_builder", &"bogus_occ", &"bogus_hero", &"extreme_gore")
	var p_imax := MissionGraph.generate(INT64_MAX_V, &"imperial_vault", &"goblin_warren", &"sunken_sanctum", &"full")
	var p_imin := MissionGraph.generate(INT64_MIN_V, &"clan_crypt", &"spider_nest", &"vault_rotunda", &"off")
	var b_unk0 := MissionDungeonBuilder.build(p_unk0)
	var b_unk1 := MissionDungeonBuilder.build(p_unk1)
	var b_imax := MissionDungeonBuilder.build(p_imax)
	var b_imin := MissionDungeonBuilder.build(p_imin)
	var lr_u0 := MissionLint.lint(b_unk0)
	var lr_u1 := MissionLint.lint(b_unk1)
	var lr_imax := MissionLint.lint(b_imax)
	var lr_imin := MissionLint.lint(b_imin)
	var enums_ok := (
		p_unk0.builder_era in MissionGraph.BUILDER_ERAS and p_unk0.occupant_era in MissionGraph.OCCUPANT_ERAS
		and p_unk0.hero_template in MissionGraph.HERO_TEMPLATES and p_unk0.gore_level == &"low"
		and p_unk1.builder_era in MissionGraph.BUILDER_ERAS and p_unk1.occupant_era in MissionGraph.OCCUPANT_ERAS
		and p_unk1.hero_template in MissionGraph.HERO_TEMPLATES and p_unk1.gore_level == &"low"
		and MissionGraph.generate(INT64_MAX_V, &"auto", &"auto", &"auto").seed == INT64_MAX_V
		and MissionGraph.topology_signature(MissionGraph.generate(INT64_MAX_V, &"imperial_vault", &"goblin_warren", &"sunken_sanctum"))
			!= MissionGraph.topology_signature(MissionGraph.generate(-1, &"imperial_vault", &"goblin_warren", &"sunken_sanctum"))
	)
	check(enums_ok and lr_u0.ok and lr_u1.ok and lr_imax.ok and lr_imin.ok,
		"D1 Adversarial eras/seeds (0, -1, INT64_MAX, INT64_MIN, empty/unknown): normalized & 4/4 MissionLint PASS")

	# ==================================================================
	# Gate D2: 2-Layer Era Contrast Proof (Same Builder Shell, Different Occupant Eras)
	# ==================================================================
	print("-- Gate D2: 2-Layer Era Contrast Proof --")
	var p_c1a := MissionGraph.generate(5001, &"imperial_vault", &"goblin_warren", &"sunken_sanctum")
	var p_c1b := MissionGraph.generate(5001, &"imperial_vault", &"cult_sanctum", &"sunken_sanctum")
	var b_c1a := MissionDungeonBuilder.build(p_c1a)
	var b_c1b := MissionDungeonBuilder.build(p_c1b)
	var ov_c1 := MissionDungeonBuilder.measure_shell_overlap(b_c1a, b_c1b)
	var lr_c1b := MissionLint.lint(b_c1b)
	var traps_diff_1: bool = p_c1a.traps[0].kind != p_c1b.traps[0].kind
	var lights_diff_1: bool = (b_c1a.anchors.braziers as Array).size() != (b_c1b.anchors.braziers as Array).size() or (b_c1a.anchors.candles as Array).size() != (b_c1b.anchors.candles as Array).size()
	check(ov_c1.shell_match_pct >= 90.0 and ov_c1.interior_diffs >= 500 and b_c1a.hash != b_c1b.hash and traps_diff_1 and lights_diff_1 and lr_c1b.ok,
		"D2 Contrast 1 (imperial_vault: goblin_warren vs cult_sanctum): shell_match=%.1f%% interior_diffs=%d traps=%s vs %s lint_ok=%s" % [
			ov_c1.shell_match_pct, ov_c1.interior_diffs, p_c1a.traps[0].kind, p_c1b.traps[0].kind, lr_c1b.ok])

	var p_c2a := MissionGraph.generate(5007, &"forgefolk_mine", &"spider_nest", &"vault_rotunda")
	var p_c2b := MissionGraph.generate(5007, &"forgefolk_mine", &"bandit_hold", &"vault_rotunda")
	var b_c2a := MissionDungeonBuilder.build(p_c2a)
	var b_c2b := MissionDungeonBuilder.build(p_c2b)
	var ov_c2 := MissionDungeonBuilder.measure_shell_overlap(b_c2a, b_c2b)
	var lr_c2a := MissionLint.lint(b_c2a)
	var lr_c2b := MissionLint.lint(b_c2b)
	var traps_diff_2: bool = p_c2a.traps[0].kind != p_c2b.traps[0].kind
	check(ov_c2.shell_match_pct >= 90.0 and ov_c2.interior_diffs >= 500 and b_c2a.hash != b_c2b.hash and traps_diff_2 and lr_c2a.ok and lr_c2b.ok,
		"D2 Contrast 2 (forgefolk_mine: spider_nest vs bandit_hold): shell_match=%.1f%% interior_diffs=%d traps=%s vs %s" % [
			ov_c2.shell_match_pct, ov_c2.interior_diffs, p_c2a.traps[0].kind, p_c2b.traps[0].kind])

	# ==================================================================
	# Gate D3: Negative Controls (ALL MUST FAIL AS INTENDED!)
	# ==================================================================
	print("-- Gate D3: Negative Controls (6/6 MUST FAIL as intended) --")

	# Neg 1: Unsolvable mission graph (key placed behind its own locked_gate_1 inside hero_vault!)
	var p_neg_key := MissionGraph.generate(5001, &"imperial_vault", &"goblin_warren", &"sunken_sanctum")
	p_neg_key.keys[0].room = &"hero_vault"
	var mr_neg_key := MissionLint.lint_mission_graph(p_neg_key)
	check(not bool(mr_neg_key.ok) and _has_violation(mr_neg_key.violations, "MISSION_KEY_UNREACHABLE") and _has_violation(mr_neg_key.violations, "MISSION_GATE_UNSOLVABLE"),
		"D3 Neg 1 (key behind own lock): FAILS as intended (%s)" % ", ".join(mr_neg_key.violations))

	# Neg 2: Walled-off Hero Vault
	var b_neg_wall := MissionDungeonBuilder.build(MissionGraph.generate(5001, &"imperial_vault", &"goblin_warren", &"sunken_sanctum"))
	var wall_id: int = (b_neg_wall.pal as VoxelPalette).groups[&"dcobble"][1]
	for c: Dictionary in b_neg_wall.corridors:
		if c.from == &"hero_vault" or c.to == &"hero_vault":
			(b_neg_wall.volume as VoxelVolume).fill_box(c.lo, c.hi - Vector3i.ONE, wall_id)
	var lr_neg_wall := MissionLint.lint(b_neg_wall)
	check(not bool(lr_neg_wall.ok) and _has_violation(lr_neg_wall.violations, "UNREACHABLE_HERO_ROOM"),
		"D3 Neg 2 (walled-off hero_vault): FAILS as intended (%s)" % ", ".join(lr_neg_wall.violations))

	# Neg 3: Blocked ladder shaft (caught by BOTH MissionLint AND DungeonMechanics.climb_ladder!)
	var b_neg_lad := MissionDungeonBuilder.build(MissionGraph.generate(5002, &"imperial_vault", &"cult_sanctum", &"vault_rotunda"))
	var ld0: Dictionary = b_neg_lad.ladder_links[0]
	var lb: Vector3i = ld0.bottom_pos
	(b_neg_lad.volume as VoxelVolume).fill_box(Vector3i(lb.x - 4, lb.y + 8, lb.z - 4), Vector3i(lb.x + 4, lb.y + 12, lb.z + 4), wall_id)
	var lr_neg_lad := MissionLint.lint(b_neg_lad)
	var m_neg_lad := DungeonMechanics.new(b_neg_lad.plan, b_neg_lad.volume)
	m_neg_lad.join_player(0, {pos = lb})
	var climb_blocked := m_neg_lad.climb_ladder(0, ld0.id, &"up")
	check(not bool(lr_neg_lad.ok) and _has_violation(lr_neg_lad.violations, "LADDER_SHAFT_BLOCKED") and not bool(climb_blocked.ok),
		"D3 Neg 3 (blocked ladder shaft): lint & climb_ladder FAIL as intended (%s | %s)" % [
			", ".join(lr_neg_lad.violations), climb_blocked.get("error", "")])

	# Neg 4: Low headroom (< 32 vox) over entrance
	var b_neg_head := MissionDungeonBuilder.build(MissionGraph.generate(5001, &"imperial_vault", &"goblin_warren", &"sunken_sanctum"))
	var er: Dictionary = b_neg_head.rooms[&"entrance"]
	(b_neg_head.volume as VoxelVolume).fill_box(Vector3i(er.lo.x, int(er.floor_y) + 27, er.lo.z), Vector3i(er.hi.x - 1, int(er.floor_y) + 30, er.hi.z - 1), wall_id)
	var lr_neg_head := MissionLint.lint(b_neg_head)
	check(not bool(lr_neg_head.ok) and _has_violation(lr_neg_head.violations, "HEADROOM_LOW"),
		"D3 Neg 4 (low headroom +27 < 32): FAILS as intended (%s)" % ", ".join(lr_neg_head.violations))

	# Neg 5: Synthetic floating voxel cluster (2x2x2 cube in mid-air inside entrance)
	var b_neg_flt := MissionDungeonBuilder.build(MissionGraph.generate(5001, &"imperial_vault", &"goblin_warren", &"sunken_sanctum"))
	var ep_f: Vector3i = b_neg_flt.entrance_pos
	(b_neg_flt.volume as VoxelVolume).fill_box(Vector3i(ep_f.x + 8, ep_f.y + 16, ep_f.z + 8), Vector3i(ep_f.x + 9, ep_f.y + 17, ep_f.z + 9), wall_id)
	var lr_neg_flt := MissionLint.lint(b_neg_flt)
	check(not bool(lr_neg_flt.ok) and int(lr_neg_flt.floating_voxels) == 8 and _has_violation(lr_neg_flt.violations, "FLOATING_VOXELS:8"),
		"D3 Neg 5 (synthetic 2x2x2 floating voxel): FAILS as intended (%s)" % ", ".join(lr_neg_flt.violations))

	# Neg 6: Missing collision negative control
	var col_neg := await _probe_collision_coverage(built_12[0], false)
	check(int(col_neg.missing) > 0,
		"D3 Neg 6 (no collision shapes): FAILS as intended (missing=%d/%d)" % [col_neg.missing, col_neg.total])

	# ==================================================================
	# Gate D4: Mechanics Runtime & 2-Player Isolation (MULTIPLAYER_READY.md) + Static Lint
	# ==================================================================
	print("-- Gate D4: Mechanics Runtime, 2-Slot Isolation & Static Lint --")
	var b_mech: Dictionary = built_12[1]  # Seed 5002: imperial_vault -> cult_sanctum | vault_rotunda (has inter-tier + mezzanine ladders!)
	var p_mech: DungeonPlan = b_mech.plan
	var mech := DungeonMechanics.new(p_mech, b_mech.volume)
	var j0 := mech.join_player(0, {hp = 100, lockpicking = 8, perception = 10, disarm = 10, lockpicks = 3, ropes = 1, pos = b_mech.entrance_pos})
	var j1 := mech.join_player(1, {hp = 100, lockpicking = 4, perception = 4, disarm = 4, lockpicks = 2, ropes = 1, pos = b_mech.entrance_pos})
	var s1_hash_initial := mech.slot_hash(1)

	# 4a. Key pickup & gate unlock (Slot 0 picks key; Slot 1 cannot unlock without key; Slot 0 unlocks shared gate!)
	var pk_res := mech.pickup_key(0, &"key_vault")
	var pk_dup := mech.pickup_key(1, &"key_vault")
	var ul_s1_deny := mech.unlock_with_key(1, &"locked_gate_1")
	var ul_s0_ok := mech.unlock_with_key(0, &"locked_gate_1")
	check(j0.ok and j1.ok and pk_res.ok and not pk_dup.ok and not ul_s1_deny.ok and ul_s0_ok.ok and not mech.gate_state(&"locked_gate_1").locked,
		"D4 Key pickup & unlock: slot0 owns key, dup rejected, slot1 missing_key rejected, shared locked_gate_1 opened")

	# 4b. Lockpicking (on fresh instance for Seed 5001: puzzle gate unpickable, fail breaks pick + noise, success unlocks!)
	var mech_lp := DungeonMechanics.new(built_12[0].plan, built_12[0].volume)
	mech_lp.join_player(0, {hp = 100, lockpicking = 6, lockpicks = 3, pos = built_12[0].entrance_pos})
	mech_lp.join_player(1, {hp = 100, lockpicking = 6, lockpicks = 3, pos = built_12[0].entrance_pos})
	var lp_s1_before := mech_lp.slot_hash(1)
	var lp_puz_deny := mech_lp.attempt_lockpick(0, &"puzzle_gate_1", 20)
	var lp_fail := mech_lp.attempt_lockpick(0, &"locked_gate_1", 1)
	var lp_ok := mech_lp.attempt_lockpick(0, &"locked_gate_1", 18)
	var lp_s0 := mech_lp.slot_state(0)
	check(not lp_puz_deny.ok and lp_puz_deny.error == "puzzle_gate_unpickable" and not lp_fail.ok and lp_fail.pick_broken and lp_ok.ok and not mech_lp.gate_state(&"locked_gate_1").locked and lp_s0.lockpicks == 2 and lp_s0.noise_emitted == 60 and mech_lp.slot_hash(1) == lp_s1_before,
		"D4 Lockpicking: puzzle_gate denied, fail broke pick (3->2, noise=45), success unlocked (+15 noise), slot1 hash untouched")

	# 4c. Traps: detect (per-slot!), trigger (damage/status/matter_effect isolated to slot0!), disarm & consumed!
	var tr1_id: StringName = p_mech.traps[0].id
	var tr2_id: StringName = p_mech.traps[1].id
	var det0 := mech.detect_trap(0, tr1_id, 15)
	var trig0 := mech.trigger_trap(0, tr1_id)
	var dis0 := mech.disarm_trap(0, tr1_id, 15)
	var trig_after_dis := mech.trigger_trap(0, tr1_id)
	var trig_once := mech.trigger_trap(0, tr2_id)
	var s0_after_traps := mech.slot_state(0)
	var s1_after_traps := mech.slot_state(1)
	check(det0.detected and s0_after_traps.detected_traps.has(tr1_id) and not s1_after_traps.detected_traps.has(tr1_id) and trig0.ok and s0_after_traps.hp == 100 - int(trig0.damage) - int(trig_once.damage) and s1_after_traps.hp == 100 and s1_after_traps.statuses.is_empty() and dis0.disarmed and not trig_after_dis.ok and mech.trap_state(tr2_id).state == &"consumed",
		"D4 Traps: detect isolated, trigger dmg=(%d+%d) status=%s matter=%s, disarm blocked re-trigger, non-repeatable consumed, slot1 HP=100" % [
			int(trig0.damage), int(trig_once.damage), trig0.status, trig0.matter_effect])

	# 4d. Ladders & Rope (climb up/down + rope placement on mezzanine ladder, Slot 1 untouched!)
	var lad_inter: Dictionary = p_mech.ladder_links[0]
	var lad_mezz: Dictionary = p_mech.ladder_links[1]
	var cl_up := mech.climb_ladder(0, lad_inter.id, &"up")
	var cl_dn := mech.climb_ladder(0, lad_inter.id, &"down")
	var rope_ok := mech.place_rope(0, lad_mezz.id)
	var s0_lad := mech.slot_state(0)
	check(cl_up.ok and cl_up.pos == lad_inter.top_pos and cl_dn.ok and cl_dn.pos == lad_inter.bottom_pos and rope_ok.ok and mech.ladder_state(lad_mezz.id).has_rope and s0_lad.climbs == 2 and s0_lad.ropes == 0,
		"D4 Ladders & Rope: climbed %s up->%s down->%s, placed rope on %s (ropes left=%d)" % [
			lad_inter.id, cl_up.pos, cl_dn.pos, lad_mezz.id, s0_lad.ropes])

	# 4e. Verify Slot 1 state hash was 100% untouched by ALL of Slot 0's keys, traps, climbs, and rope!
	check(mech.slot_hash(1) == s1_hash_initial,
		"D4 Strict 2-slot isolation: Slot 1 hash bit-identical (%s == %s) through all Slot 0 actions" % [mech.slot_hash(1), s1_hash_initial])

	# 4f. Dual-switch Environmental Puzzle (co-op: Slot 0 toggles sw_1a, Slot 1 toggles sw_1b -> shared puzzle_gate_1 unlocks!)
	var sw1 := mech.toggle_switch(0, &"puzzle_1", &"sw_1a")
	var still_locked: bool = mech.gate_state(&"puzzle_gate_1").locked
	var sw2 := mech.toggle_switch(1, &"puzzle_1", &"sw_1b")
	var now_unlocked: bool = not bool(mech.gate_state(&"puzzle_gate_1").locked)
	check(sw1.ok and still_locked and sw2.ok and sw2.solved and sw2.gate_unlocked and now_unlocked,
		"D4 Dual-switch puzzle (co-op): sw_1a keeps gate locked, sw_1b solves puzzle_1 & unlocks shared puzzle_gate_1")

	# 4g. Static code lint: 0 player singletons & 0 unseeded global RNG calls across ALL spikes/m5_dungeons/**/*.gd
	var lint_static := _static_code_lint()
	check(lint_static.singleton_hits.is_empty() and lint_static.rng_hits.is_empty(),
		"D4 Static lint (all *.gd): singleton_hits=%d rng_hits=%d (%d files scanned)" % [
			lint_static.singleton_hits.size(), lint_static.rng_hits.size(), lint_static.files_scanned])

	# 4h. Adversarial mechanics edge cases & null-input guards
	var m_adv := DungeonMechanics.new(p_mech, b_mech.volume)
	var adv_bad_slot: bool = not bool(m_adv.join_player(-1).ok) and not bool(m_adv.pickup_key(99, &"key_vault").ok) and not bool(m_adv.climb_ladder(-1, &"ladder_1", &"up").ok)
	var adv_clamp_ok: bool = bool(m_adv.join_player(0, {hp = -50, max_hp = -10, lockpicks = -3, ropes = -2, pos = "bad"}).ok)
	var adv_s0 := m_adv.slot_state(0)
	var adv_stats_clamped: bool = int(adv_s0.hp) == 0 and int(adv_s0.max_hp) == 1 and int(adv_s0.lockpicks) == 0 and int(adv_s0.ropes) == 0
	var adv_zero_res := m_adv.attempt_lockpick(0, &"locked_gate_1", 20)
	var adv_zero_picks: bool = not bool(adv_zero_res.ok) and str(adv_zero_res.get("error", "")) == "no_lockpicks"
	var adv_bad_ids: bool = (
		not bool(m_adv.pickup_key(0, &"no_key").ok) and not bool(m_adv.unlock_with_key(0, &"no_gate").ok)
		and not bool(m_adv.detect_trap(0, &"no_trap").ok) and not bool(m_adv.disarm_trap(0, &"no_trap").ok)
		and not bool(m_adv.toggle_switch(0, &"no_puz", &"sw_1a").ok) and not bool(m_adv.toggle_switch(0, &"puzzle_1", &"no_sw").ok)
		and not bool(m_adv.climb_ladder(0, &"no_lad", &"up").ok) and not bool(m_adv.climb_ladder(0, &"ladder_1", &"sideways").ok)
	)
	m_adv.pickup_key(0, &"key_vault")
	var adv_u1 := m_adv.unlock_with_key(0, &"locked_gate_1")
	var adv_t1 := m_adv.tick
	var adv_u2 := m_adv.unlock_with_key(0, &"locked_gate_1")
	var adv_double_unlock: bool = bool(adv_u1.ok) and bool(adv_u2.ok) and bool(adv_u2.get("already_unlocked", false)) and m_adv.tick == adv_t1 and int(m_adv.slot_state(0).gates_unlocked) == 1
	m_adv.trigger_trap(0, tr2_id)
	var adv_dis_consumed: bool = not bool(m_adv.disarm_trap(0, tr2_id, 20).ok)
	var adv_null_guards: bool = (
		not bool(MissionDungeonBuilder.build(null).get("ok", true))
		and not bool(MissionLint.lint({}).ok)
		and not bool(MissionLint.lint_mission_graph(null).ok)
		and not bool(DungeonMechanics.validate_ladder_clearance(null, {}).ok)
		and MissionGraph.topology_signature(null) == ""
	)
	check(adv_bad_slot and adv_clamp_ok and adv_stats_clamped and adv_zero_picks and adv_bad_ids and adv_double_unlock and adv_dis_consumed and adv_null_guards,
		"D4 Adversarial edges & null guards: bad slots/IDs, 0-pick reject, double-unlock idempotent, consumed disarm reject, null guards PASS")

	# ==================================================================
	# Gate D5: Save/Load Determinism (Mid-Run Mechanics + DungeonPlan JSON Round-Trip)
	# ==================================================================
	print("-- Gate D5: Save/Load Determinism, Int64 Round-Trip & Tamper Rejection --")
	var pre_voxel_hash: int = b_mech.hash
	var pre_mech_hash: String = mech.state_hash()
	var pre_s0_hash: String = mech.slot_hash(0)
	var pre_s1_hash: String = mech.slot_hash(1)

	var plan_json := p_mech.to_json()
	var mech_json := mech.save_json()

	var plan_rt_res := DungeonPlan.from_json(plan_json)
	var plan_rt: DungeonPlan = plan_rt_res.get("plan")
	var built_rt := MissionDungeonBuilder.build(plan_rt)
	var same_bytes := (built_rt.volume as VoxelVolume).get_data() == (b_mech.volume as VoxelVolume).get_data()
	var loaded := DungeonMechanics.load_json(plan_rt, mech_json, built_rt.volume)
	var mech_rt: DungeonMechanics = loaded.get("mechanics")

	check(plan_rt_res.ok and built_rt.hash == pre_voxel_hash and same_bytes,
		"D5 DungeonPlan JSON round-trip reproduces bit-identical voxel hash (%d == %d) & exact bytes" % [built_rt.hash, pre_voxel_hash])
	check(loaded.ok and mech_rt != null and mech_rt.state_hash() == pre_mech_hash and mech_rt.slot_hash(0) == pre_s0_hash and mech_rt.slot_hash(1) == pre_s1_hash,
		"D5 DungeonMechanics JSON round-trip reproduces exact state_hash (%s), slot0 (%s), slot1 (%s)" % [
			pre_mech_hash, pre_s0_hash, pre_s1_hash])

	# D5 Large int64 (> 9e15) exact JSON round-trip for BOTH DungeonPlan & DungeonMechanics
	var big_seeds: Array[int] = [9007199254740993, INT64_MAX_V, -INT64_MAX_V, INT64_MIN_V]
	var all_i64_ok := true
	for bsd: int in big_seeds:
		var pb := MissionGraph.generate(bsd, &"imperial_vault", &"goblin_warren", &"sunken_sanctum", &"low")
		var pb_rt := DungeonPlan.from_json(pb.to_json())
		if not pb_rt.ok or (pb_rt.plan as DungeonPlan).seed != bsd:
			all_i64_ok = false
			break
		var mb := DungeonMechanics.new(pb)
		mb.join_player(0, {hp = 100, lockpicking = 6, lockpicks = 3})
		mb.pickup_key(0, &"key_vault")
		var mb_h := mb.state_hash()
		var mb_ld := DungeonMechanics.load_json(pb_rt.plan, mb.save_json())
		if not mb_ld.ok or (mb_ld.mechanics as DungeonMechanics).world_seed != bsd or (mb_ld.mechanics as DungeonMechanics).state_hash() != mb_h:
			all_i64_ok = false
			break
	check(all_i64_ok,
		"D5 Large int64 (> 9e15) exact JSON round-trip: 4/4 seeds (2^53+1, INT64_MAX, -INT64_MAX, INT64_MIN) bit-exact in Plan & Mechanics")

	# Tamper, stripped-checksum, malformed JSON & leave_player negative controls
	var bad_json := DungeonMechanics.load_json(plan_rt, "{not valid json", built_rt.volume)
	var tampered_snap: Dictionary = JSON.parse_string(mech_json)
	tampered_snap["tick"] = 99999
	var bad_chk := DungeonMechanics.load_snapshot(plan_rt, tampered_snap, built_rt.volume)
	var stripped_snap: Dictionary = JSON.parse_string(mech_json)
	stripped_snap["tick"] = 77777
	stripped_snap.erase("state_hash")
	var bad_strip := DungeonMechanics.load_snapshot(plan_rt, stripped_snap, built_rt.volume)
	var empty_chk_snap: Dictionary = JSON.parse_string(mech_json)
	empty_chk_snap["state_hash"] = ""
	var bad_empty_chk := DungeonMechanics.load_snapshot(plan_rt, empty_chk_snap, built_rt.volume)
	var lv1: Dictionary = mech_rt.leave_player(1) if mech_rt != null else {ok = false}
	var post_leave: Dictionary = mech_rt.detect_trap(1, tr1_id, 18) if mech_rt != null else {ok = true}
	check(not bad_json.ok and not bad_chk.ok and bad_chk.error == "checksum_mismatch" and not bad_strip.ok and bad_strip.error == "missing_checksum" and not bad_empty_chk.ok and lv1.ok and not post_leave.ok,
		"D5 Save/Load & lifecycle neg controls: bad JSON, tampered (%s), stripped (%s), empty checksum, and post-leave rejected" % [
			bad_chk.get("error", ""), bad_strip.get("error", "")])

	# D5 Malformed / wrong-type JSON hardening (DungeonPlan.from_json/from_dict & DungeonMechanics.load_snapshot)
	var p_bad_cases := [
		DungeonPlan.from_json(""),
		DungeonPlan.from_json("[]"),
		DungeonPlan.from_json("{bad"),
		DungeonPlan.from_json("{}"),
		DungeonPlan.from_json('{"version":5,"seed":1,"rooms":[]}'),
		DungeonPlan.from_json('{"version":5,"seed":1,"rooms":{"entrance":{"lo":[0,0,0],"hi":[1,1,1],"floor_y":0},"hero_vault":{"lo":[0,0,0],"hi":[1,1,1],"floor_y":0}},"corridors":"bad"}'),
		DungeonPlan.from_json('{"version":5,"seed":1,"rooms":{"entrance":{"lo":[0,0,0],"hi":[1,1,1],"floor_y":0},"hero_vault":{"lo":[0,0,0],"hi":[1,1,1],"floor_y":0}},"puzzles":[{"switches":123}]}'),
	]
	var plan_malformed_ok := true
	for pr: Dictionary in p_bad_cases:
		if bool(pr.ok):
			plan_malformed_ok = false
	var fd_safe := DungeonPlan.from_dict({rooms = [], corridors = "bad", ops = null, era_layers = 42})
	if not fd_safe.rooms.is_empty():
		plan_malformed_ok = false
	# Craft a snapshot with a valid checksum over malformed container types to prove structural validation!
	var forged_bad := {schema_version = 1, world_seed = "5002", tick = 0, action_seq = 0, players = [], gates = {}, keys = {}, puzzles = {}, traps = {}, ladders = {}, events = []}
	forged_bad["state_hash"] = DungeonMechanics._to_hex64(DungeonMechanics._canonical_hash_variant(forged_bad))
	var m_bad_forged := DungeonMechanics.load_snapshot(plan_rt, forged_bad)
	var m_bad_null_plan := DungeonMechanics.load_snapshot(null, JSON.parse_string(mech_json))
	var m_bad_non_dict := DungeonMechanics.load_json(plan_rt, "[1,2,3]")
	check(plan_malformed_ok and not m_bad_forged.ok and not m_bad_null_plan.ok and not m_bad_non_dict.ok,
		"D5 Malformed/wrong-type JSON hardening: Plan.from_json (7/7), Plan.from_dict, and forged/null Mechanics snapshots rejected cleanly")

	master_hash_acc = hash([master_hash_acc, pre_mech_hash, pre_s0_hash, pre_s1_hash])
	var master_hex := DungeonMechanics._to_hex64(master_hash_acc)

	var fails := 0
	for c: Dictionary in checks:
		if not c.ok:
			fails += 1
	var elapsed := Time.get_ticks_msec() - t0
	summary = {
		total = checks.size(),
		passed = checks.size() - fails,
		failed = fails,
		elapsed_ms = elapsed,
		master_hash = master_hex,
		mechanics_state_hash = pre_mech_hash,
		matrix_12 = matrix_report,
		checks = checks,
	}
	var out_f := FileAccess.open("res://results/m5_dungeons_gates.json", FileAccess.WRITE)
	if out_f:
		out_f.store_string(JSON.stringify(summary, "  "))
	print("M5_DUNGEONS_MASTER_HASH=%s" % master_hex)
	print("M5_DUNGEONS_MECHANICS_HASH=%s" % pre_mech_hash)
	print("M5 MISSION DUNGEONS GATES: %s (%d/%d passed, %d ms)" % [
		"PASS" if fails == 0 else "FAIL", checks.size() - fails, checks.size(), elapsed])
	quit(fails)


func _probe_collision_coverage(built: Dictionary, with_collision: bool) -> Dictionary:
	var scene := Node3D.new()
	root.add_child(scene)
	var vol: VoxelVolume = built.volume
	if with_collision:
		for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, true):
			var faces: PackedVector3Array = ch.faces
			if not faces.is_empty():
				var shape := ConcavePolygonShape3D.new()
				shape.set_faces(faces)
				shape.backface_collision = true
				var body := StaticBody3D.new()
				body.collision_layer = 1
				body.collision_mask = 0
				var cs := CollisionShape3D.new()
				cs.shape = shape
				body.add_child(cs)
				scene.add_child(body)
	await physics_frame
	await physics_frame

	var space := scene.get_world_3d().direct_space_state
	var total := 0
	var missing := 0
	for rid: StringName in built.rooms:
		var r: Dictionary = built.rooms[rid]
		var cx: int = (int(r.lo.x) + int(r.hi.x)) / 2
		var cz: int = (int(r.lo.z) + int(r.hi.z)) / 2
		var fy: int = int(r.floor_y)
		if rid == &"hero_vault":
			var hp: Vector3i = built.hero_room_pos
			cx = hp.x
			cz = hp.z
		total += 1
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(cx + 0.5, fy + 8.0, cz + 0.5) * S,
			Vector3(cx + 0.5, fy - 4.0, cz + 0.5) * S, 1))
		if hit.is_empty():
			missing += 1
		# Also probe mezzanine landing for vault_rotunda!
		if bool(r.get("has_mezzanine", false)):
			var mlo: Vector3i = r.mezz_lo
			var mhi: Vector3i = r.mezz_hi
			var my: int = int(r.mezz_y)
			var mcx := (mlo.x + mhi.x) / 2
			var mcz := (mlo.z + mhi.z) / 2
			total += 1
			var mhit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(mcx + 0.5, my + 8.0, mcz + 0.5) * S,
				Vector3(mcx + 0.5, my - 4.0, mcz + 0.5) * S, 1))
			if mhit.is_empty():
				missing += 1

	scene.queue_free()
	await physics_frame
	return {total = total, missing = missing}


func _diff_outside_anchors(va: VoxelVolume, vb: VoxelVolume, anchors: Array) -> Dictionary:
	var da := va.get_data()
	var db := vb.get_data()
	var sz := va.get_size()
	var sx := sz.x
	var szz := sz.z
	var inside_c := 0
	var outside_c := 0
	var total_bytes := da.size()
	var chunk_sz := 4096
	var off := 0
	while off < total_bytes:
		var end := mini(total_bytes, off + chunk_sz)
		if da.slice(off, end) != db.slice(off, end):
			for i in range(off, end):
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
		off = end
	return {inside = inside_c, outside = outside_c}


func _collect_gd_files(dir_path: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if not nm.begins_with("."):
			var full := dir_path.path_join(nm)
			if d.current_is_dir():
				_collect_gd_files(full, out)
			elif nm.ends_with(".gd"):
				out.append(full)
		nm = d.get_next()
	d.list_dir_end()


func _static_code_lint() -> Dictionary:
	var files: Array[String] = []
	_collect_gd_files("res://", files)
	files.sort()
	var singleton_re := RegEx.new()
	singleton_re.compile("\\b(GlobalPlayer|PlayerSingleton|current_player|get_player\\s*\\(|/root/Player)\\b")
	var global_rng_re := RegEx.new()
	global_rng_re.compile("(?<![.\\w])(randf|randf_range|randi|randi_range|randfn|randomize)\\s*\\(")
	var strict_rng_re := RegEx.new()
	strict_rng_re.compile("\\b(randf|randf_range|randi|randi_range|randfn|randomize|RandomNumberGenerator)\\b")

	var s_hits: Array[String] = []
	var r_hits: Array[String] = []
	for path: String in files:
		var is_strict := path.begins_with("res://dungeons/") or path == "res://world/plans/dungeon_plan.gd"
		var is_self := path == "res://tests/test_m5_dungeons.gd"
		var txt := FileAccess.get_file_as_string(path)
		var lines := txt.split("\n")
		for li in lines.size():
			var ln := lines[li]
			var code_part := ln.split("#")[0]
			if is_self and code_part.contains(".compile("):
				continue
			if singleton_re.search(code_part) != null:
				s_hits.append("%s:%d" % [path, li + 1])
			if is_strict:
				if strict_rng_re.search(code_part) != null:
					r_hits.append("%s:%d" % [path, li + 1])
			else:
				if global_rng_re.search(code_part) != null:
					r_hits.append("%s:%d" % [path, li + 1])
	return {files_scanned = files.size(), singleton_hits = s_hits, rng_hits = r_hits}
