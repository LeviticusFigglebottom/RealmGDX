extends SceneTree
## M6 Track 2 — Automated Headless Gate Suite (Gates NV1-NV6 + Negative Controls + Static Lints).
## Run:
##   Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m6_notables_v2 --import
##   Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m6_notables_v2 --script res://tests/test_m6_notables_v2.gd
## Outputs:
##   spikes/m6_notables_v2/results/m6_notables_v2_gates.json

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/notables_rng.gd")
const _Sim = preload("res://notables/notables_v2_sim.gd")
const _Actions = preload("res://notables/political_actions.gd")

class _PartialChronicleMock extends RefCounted:
	func get_realms() -> Array:
		return []
	func get_notables(_limit: int = 0) -> Array:
		return []

class _EmptyChronicleMock extends RefCounted:
	func get_seed() -> int:
		return 1
	func state_hash() -> String:
		return "0x0"
	func get_tick() -> int:
		return 1440
	func get_realms() -> Array:
		return []
	func get_settlements() -> Array:
		return []
	func get_notables(_limit: int = 0) -> Array:
		return []

var _passed := 0
var _failed := 0
var _gate_results: Array[Dictionary] = []
var _metrics: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=========================================================================")
	print("REALM M6 TRACK 2 — NOTABLES V2 (AMBITIONS, SUCCESSION, PLOTS, POLICIES)")
	print("=========================================================================")

	var miss := _DataRoot.missing_error()
	if not miss.is_empty():
		_check("NV0", false, miss)
		_finish()
		return

	_gate_nv1_live_chronicle_and_ambitions()
	_gate_nv2_two_succession_laws()
	_gate_nv3_plots_lifecycle_and_intervention()
	_gate_nv4_policies_and_world_surfaces()
	_gate_nv5_multiplayer_isolation_and_lint()
	_gate_nv6_save_load_and_adversarial()

	_finish()


func _check(gate: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s" % [gate, msg])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s" % [gate, msg])
	_gate_results.append({
		"gate": gate,
		"passed": cond,
		"message": msg,
	})


func _finish() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))
	var summary := {
		"suite": "m6_notables_v2",
		"passed": _passed,
		"failed": _failed,
		"total": _passed + _failed,
		"all_passed": _failed == 0,
		"metrics": _metrics,
		"checks": _gate_results,
	}
	var out_hash := _Rng.to_hex64(_Rng.hash_variant(summary))
	summary["suite_hash"] = out_hash

	var out_path := ProjectSettings.globalize_path("res://results/m6_notables_v2_gates.json")
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(summary, "  ", true) + "\n")
		f.close()

	print("-------------------------------------------------------------------------")
	print("M6_NOTABLES_V2 SUMMARY: %d/%d PASS (failed=%d) SUITE_HASH=%s" % [
		_passed, _passed + _failed, _failed, out_hash
	])
	print("=========================================================================")
	quit(0 if _failed == 0 else 1)


func _create_live_old_empire(seed_val: int = 1, years: int = 2) -> Object:
	if not ClassDB.class_exists("Chronicle"):
		return null
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.call("set_threads", 4)
	var ok := bool(ch.call("create", _DataRoot.preset_path("old_empire"), seed_val, _DataRoot.schema_path()))
	if not ok:
		return null
	if years > 0:
		ch.call("run_years", years)
	return ch


# ------------------------------------------------------------------ GATE NV1
func _gate_nv1_live_chronicle_and_ambitions() -> void:
	print("-- Gate NV1: Live Chronicle Seeding & 6 Trait-Driven Ambitions (+ Negative Controls) --")
	var has_dll := ClassDB.class_exists("Chronicle") and ClassDB.class_exists("ChronicleView")
	var ch := _create_live_old_empire(1, 2)
	var sim_a := _Sim.new(1)
	var sim_b := _Sim.new(1)
	var seed_a := sim_a.seed_from_chronicle(ch, 0) if ch != null else {"ok": false}
	var seed_b := sim_b.seed_from_chronicle(ch, 0) if ch != null else {"ok": false}

	var amb_types_seen: Dictionary = {}
	for nid: int in sim_a.notables.keys():
		var n: Dictionary = sim_a.notables[nid]
		for a_v in (n["ambitions"] as Array):
			amb_types_seen[String((a_v as Dictionary)["id"])] = true

	var live_ok := has_dll and bool(seed_a["ok"]) and bool(seed_b["ok"]) \
		and int(seed_a["realms_loaded"]) >= 1 \
		and int(seed_a["settlements_loaded"]) >= 5 \
		and int(seed_a["notables_loaded"]) >= 20 \
		and int(seed_a["ambitions_assigned"]) >= 15 \
		and sim_a.state_hash() == sim_b.state_hash() \
		and amb_types_seen.size() >= 4
	_check("NV1", live_ok,
		"Live Chronicle old_empire Y2 seeded deterministically: %d realms, %d settlements, %d notables, %d ambitions (%d/6 kinds), live_H=%s, sim_H=%s" % [
			int(seed_a.get("realms_loaded", 0)), int(seed_a.get("settlements_loaded", 0)),
			int(seed_a.get("notables_loaded", 0)), int(seed_a.get("ambitions_assigned", 0)),
			amb_types_seen.size(), String(seed_a.get("live_chronicle_hash", "")), sim_a.state_hash()
		])

	# Verify ALL 6 ambition types score by traits, progress, block -> ambition_blocked Situation, frustrate, and fulfill!
	var sim := _Sim.new(77)
	sim.seed_synthetic_fixture("imperial_succession")
	var act := _Actions.new(sim)
	var rid := 500001
	var cap_id := 300001
	act.join_slot(0, "Envoy Aldric", rid, cap_id, 200, 25.0)

	# Assign all 6 distinct ambitions to 6 trait-matching notables
	var pairs := [
		[100005, "claim_seat", 0],         # Duke Corvin (Ambitious 82, Bold 60) -> free to fulfill
		[100008, "monopolize_trade", 0],   # Factor Bramwell (Greedy 84, Ambitious 62) -> free to fulfill
		[100006, "crush_rival", 100005],   # Baron Malrik (Hot 48, Cruel -55) -> blocked by Duke Corvin -> ambition_blocked -> frustrated!
		[100007, "build_sanctuary", 0],    # Abbess Maren (Pious 88, Kind 68) -> blocked by Baron Malrik -> cleared by Slot 0 -> fulfilled!
		[100010, "reform_law", 0],         # Chancellor Edric (Honest 82, Loyal 74, Calm -62) -> free to fulfill
		[100009, "raise_warband", 0],      # Captain Torin (Bold 78, Loyal 82, Hot 45) -> free to fulfill
	]
	var all_assigned := true
	for p: Array in pairs:
		var r := sim.assign_ambition(int(p[0]), String(p[1]), 0, int(p[2]))
		if not bool(r["ok"]):
			all_assigned = false
	# Also block Abbess Maren's build_sanctuary by Baron Malrik so we test ambition_blocked + player unblock -> fulfillment
	var blk_maren := sim.block_ambition(100007, "build_sanctuary", 100006, "Steward withheld quarry stone")
	var fame_corvin_pre := float(sim.notables[100005]["fame"])
	var wealth_bram_pre := float(sim.notables[100008]["wealth"])
	var leg_pre := float(sim.realms[rid]["legitimacy"])

	# Advance 9 days -> blocked ambitions (Malrik & Maren) cross stall_days (8) and emit `ambition_blocked` Situations!
	sim.step_days(9)
	var blocked_sits := 0
	for sit_v in sim.situations.values():
		var sit: Dictionary = sit_v
		if String(sit["kind_token"]) == "ambition_blocked" and int(sit["kind"]) == _Sim.SIT_AMBITION_BLOCKED:
			blocked_sits += 1
	var maren_amb_mid: Dictionary = (sim.notables[100007]["ambitions"] as Array)[0]
	var malrik_amb_mid: Dictionary = (sim.notables[100006]["ambitions"] as Array)[0]
	var blocked_ok := all_assigned and bool(blk_maren["ok"]) and blocked_sits == 2 \
		and String(maren_amb_mid["state"]) == "blocked" and int(maren_amb_mid["situation_id"]) != 0 \
		and String(malrik_amb_mid["state"]) == "blocked" and int(malrik_amb_mid["situation_id"]) != 0
	_check("NV1", blocked_ok,
		"All 6 ambition kinds assigned; stalled blockers opened %d `ambition_blocked` Situations (core_index=8) for Baron Malrik & Abbess Maren" % blocked_sits)

	# Slot 0 backs Abbess Maren (clears blocker), then advance 16 more days -> Maren & 4 free notables fulfill, Malrik frustrates/thwarts!
	var back_res := act.back_ambition(0, 100007, "build_sanctuary", 40, true)
	sim.step_days(16)
	var fulfilled_ids: Array[String] = []
	var thwarted_ids: Array[String] = []
	for p: Array in pairs:
		var amb: Dictionary = (sim.notables[int(p[0])]["ambitions"] as Array)[0]
		if String(amb["state"]) == "fulfilled":
			fulfilled_ids.append(String(amb["id"]))
		elif String(amb["state"]) == "thwarted":
			thwarted_ids.append(String(amb["id"]))

	var maren_sit_state := String(sim.situations[int(maren_amb_mid["situation_id"])]["state"])
	var malrik_op_after := int((sim.notables[100006]["opinion_of"] as Dictionary).get("100005", 0))
	var lifecycle_ok := bool(back_res["ok"]) \
		and fulfilled_ids.size() == 5 \
		and thwarted_ids == ["crush_rival"] \
		and maren_sit_state == "resolved" \
		and float(sim.notables[100005]["fame"]) > fame_corvin_pre \
		and float(sim.notables[100008]["wealth"]) > wealth_bram_pre \
		and float(sim.realms[rid]["legitimacy"]) > leg_pre \
		and malrik_op_after <= -90
	_check("NV1", lifecycle_ok,
		"Ambition lifecycle verified: %d/5 fulfilled (%s), 1 thwarted (%s -> op=%d), Maren's ambition_blocked Situation closed (%s), real fame/wealth/legitimacy deltas applied" % [
			fulfilled_ids.size(), ", ".join(fulfilled_ids), ", ".join(thwarted_ids), malrik_op_after, maren_sit_state
		])

	# Negative controls: invalid notable, unknown ambition, dead notable, duplicate ambition, >2 cap, self-blocker
	var sim_neg := _Sim.new(11)
	sim_neg.seed_synthetic_fixture("imperial_succession")
	var n_bad_notable := sim_neg.assign_ambition(999999, "claim_seat")
	var n_bad_amb := sim_neg.assign_ambition(100005, "conquer_moon")
	var n_self_blk := sim_neg.assign_ambition(100005, "claim_seat", 0, 100005)
	sim_neg.assign_ambition(100005, "claim_seat")
	var n_dup_amb := sim_neg.assign_ambition(100005, "claim_seat")
	sim_neg.assign_ambition(100005, "raise_warband")
	var n_over_cap := sim_neg.assign_ambition(100005, "monopolize_trade")
	sim_neg.notables[100004]["alive"] = false
	var n_dead := sim_neg.assign_ambition(100004, "claim_seat")
	var neg_ok := (not bool(n_bad_notable["ok"])) and (not bool(n_bad_amb["ok"])) and (not bool(n_self_blk["ok"])) \
		and (not bool(n_dup_amb["ok"])) and (not bool(n_over_cap["ok"])) and (not bool(n_dead["ok"]))
	_check("NV1", neg_ok,
		"Negative controls: unknown notable, unknown ambition, self-blocker, duplicate ambition, >2 cap, and dead notable all rejected cleanly")

	# Audit regressions: atomic Chronicle guard + ambition target/blocker/status/bounds validation
	var sim_reg1 := _Sim.new(12)
	sim_reg1.seed_synthetic_fixture("imperial_succession")
	var h_reg1_pre := sim_reg1.state_hash()
	var r_ch_null := sim_reg1.seed_from_chronicle(null, 10)
	var r_ch_partial := sim_reg1.seed_from_chronicle(_PartialChronicleMock.new(), 10)
	var r_ch_empty := sim_reg1.seed_from_chronicle(_EmptyChronicleMock.new(), 10)
	var r_ch_atomic := sim_reg1.state_hash() == h_reg1_pre
	var r_self_rival := sim_reg1.assign_ambition(100005, "crush_rival", 100005, 0)
	var r_bad_tgt := sim_reg1.assign_ambition(100005, "claim_seat", 999999, 0)
	sim_reg1.notables[100004]["alive"] = false
	sim_reg1.notables[100004]["status"] = "dead"
	var r_dead_blk := sim_reg1.assign_ambition(100005, "claim_seat", 0, 100004)
	sim_reg1.assign_ambition(100007, "build_sanctuary")
	sim_reg1.notables[100007]["alive"] = false
	sim_reg1.notables[100007]["status"] = "dead"
	var r_blk_dead := sim_reg1.block_ambition(100007, "build_sanctuary", 100006)
	sim_reg1.assign_ambition(100008, "monopolize_trade")
	sim_reg1.notables[100008]["status"] = "jailed"
	var r_boost_jail := sim_reg1.boost_ambition(100008, "monopolize_trade", 0.5)
	sim_reg1.assign_ambition(100009, "raise_warband")
	var r_boost_huge := sim_reg1.boost_ambition(100009, "raise_warband", 1e300)
	var reg1_ok := _Sim.has_chronicle_extension() \
		and (not bool(r_ch_null["ok"])) and (not bool(r_ch_partial["ok"])) and (not bool(r_ch_empty["ok"])) and r_ch_atomic \
		and (not bool(r_self_rival["ok"])) and (not bool(r_bad_tgt["ok"])) and (not bool(r_dead_blk["ok"])) \
		and (not bool(r_blk_dead["ok"])) and (not bool(r_boost_jail["ok"])) and (not bool(r_boost_huge["ok"]))
	_check("NV1", reg1_ok,
		"Audit regressions: Chronicle null/partial/empty seeding atomic (0 mutation); ambition self-target, unknown target, dead blocker, jailed boost & huge delta rejected cleanly")

	_metrics["nv1_live_and_ambitions"] = {
		"live_chronicle_hash": String(seed_a.get("live_chronicle_hash", "")),
		"live_realms": int(seed_a.get("realms_loaded", 0)),
		"live_settlements": int(seed_a.get("settlements_loaded", 0)),
		"live_notables": int(seed_a.get("notables_loaded", 0)),
		"ambitions_catalog_size": _Sim.AMBITION_CATALOG.size(),
		"fulfilled_count": fulfilled_ids.size(),
		"thwarted_count": thwarted_ids.size(),
		"ambition_blocked_situations": blocked_sits,
	}


# ------------------------------------------------------------------ GATE NV2
func _gate_nv2_two_succession_laws() -> void:
	print("-- Gate NV2: 2 Succession Laws Proof (primogeniture vs elective) (+ Heirless & Negative Controls) --")
	var rid := 500001
	var cap_id := 300001

	# Prepare identical base snapshot before King Aldric Valen's death
	var base_sim := _Sim.new(42)
	base_sim.seed_synthetic_fixture("imperial_succession")
	var snap := base_sim.save_json()

	# Branch A: Primogeniture -> eldest child Prince Rowan (age 15, timid/weak) inherits with legitimacy penalty & contestation
	var sim_primo := _Sim.new(1)
	sim_primo.load_json(snap)
	var set_p := sim_primo.set_succession_law(rid, "primogeniture")
	var res_primo := sim_primo.trigger_ruler_death(rid, "illness")

	# Branch B: Elective on EXACT SAME ruler death -> Council elects charismatic wealthy Duke Corvin Thorne!
	var sim_elec := _Sim.new(1)
	sim_elec.load_json(snap)
	var set_e := sim_elec.set_succession_law(rid, "elective")
	var res_elec := sim_elec.trigger_ruler_death(rid, "illness")

	var ballots: Array = res_elec.get("elector_ballots", [])
	var tally: Dictionary = res_elec.get("vote_tally", {})
	var tally_sum := 0
	for k in tally.keys():
		tally_sum += int(tally[k])

	var diverge_ok := bool(set_p["ok"]) and bool(set_e["ok"]) \
		and bool(res_primo["ok"]) and bool(res_elec["ok"]) \
		and int(res_primo["successor_id"]) == 100002 \
		and String(res_primo["line_tier"]) == "eldest_child" \
		and bool(res_primo["weak_heir"]) and bool(res_primo["contested"]) \
		and int(res_elec["successor_id"]) == 100005 \
		and int(res_primo["successor_id"]) != int(res_elec["successor_id"]) \
		and ballots.size() >= 6 and tally_sum == int(res_elec["total_votes"]) \
		and float(res_elec["legitimacy_after"]) > float(res_primo["legitimacy_after"]) + 0.20 \
		and float(res_elec["unrest_delta"]) < float(res_primo["unrest_delta"])
	_check("NV2", diverge_ok,
		"Same ruler death diverged cleanly: Primogeniture -> %s (weak=%s, leg=%+.2f, unr=%+.2f) vs Elective -> %s (%d/%d votes, leg=%+.2f, unr=%+.2f)" % [
			String(res_primo["successor_name"]), str(res_primo["weak_heir"]), float(res_primo["legitimacy_delta"]), float(res_primo["unrest_delta"]),
			String(res_elec["successor_name"]), int(res_elec["winner_votes"]), int(res_elec["total_votes"]), float(res_elec["legitimacy_delta"]), float(res_elec["unrest_delta"])
		])

	# Branch C: Elective + Player Slot 0 endorsement & bribe swings election to Lady Isolde Valen (100003)!
	var sim_swing := _Sim.new(1)
	sim_swing.load_json(snap)
	sim_swing.set_succession_law(rid, "elective")
	var act_swing := _Actions.new(sim_swing)
	act_swing.join_slot(0, "Kingmaker Aldric", rid, cap_id, 300, 42.0)
	var end_res := act_swing.endorse_candidate(0, rid, 100003, 140)
	var res_swing := sim_swing.trigger_ruler_death(rid, "illness")
	var swing_ok := bool(end_res["ok"]) and bool(res_swing["ok"]) \
		and int(res_swing["successor_id"]) == 100003 \
		and int(res_swing["successor_id"]) != int(res_elec["successor_id"]) \
		and int(res_swing["player_swayed_electors"]) >= 2
	_check("NV2", swing_ok,
		"Player endorsement + bribe swung Elective council: %s -> %s (%d/%d votes, %d electors swayed by Slot 0)" % [
			String(res_elec["successor_name"]), String(res_swing["successor_name"]),
			int(res_swing["winner_votes"]), int(res_swing["total_votes"]), int(res_swing["player_swayed_electors"])
		])

	# Branch D: Primogeniture hereditary fallback (sibling -> cadet kin) + Heirless Crisis!
	var sim_sib := _Sim.new(1)
	sim_sib.load_json(snap)
	sim_sib.notables[100002]["alive"] = false
	var res_sib := sim_sib.trigger_ruler_death(rid, "illness")

	var sim_cadet := _Sim.new(1)
	sim_cadet.load_json(snap)
	sim_cadet.notables[100002]["alive"] = false
	sim_cadet.notables[100003]["alive"] = false
	var res_cadet := sim_cadet.trigger_ruler_death(rid, "illness")

	var sim_hl := _Sim.new(42)
	sim_hl.seed_synthetic_fixture("heirless_realm")
	var res_hl := sim_hl.trigger_ruler_death(500099, "old_age")
	var hl_ok := int(res_sib["successor_id"]) == 100003 and String(res_sib["line_tier"]) == "sibling" \
		and int(res_cadet["successor_id"]) == 100004 and String(res_cadet["line_tier"]) == "cadet_kin" \
		and bool(res_hl["ok"]) and bool(res_hl["heirless_crisis"]) and int(res_hl["successor_id"]) == 0 \
		and bool(sim_hl.realms[500099]["interregnum"]) and int(res_hl["situation_id"]) != 0 \
		and float(res_hl["legitimacy_delta"]) <= -0.30
	_check("NV2", hl_ok,
		"Primogeniture chain & heirless crisis verified: sibling=%s, cadet=%s, heirless -> interregnum (crisis=%s, sit=%d, leg=%+.2f)" % [
			String(res_sib["successor_name"]), String(res_cadet["successor_name"]),
			str(res_hl["heirless_crisis"]), int(res_hl["situation_id"]), float(res_hl["legitimacy_delta"])
		])

	# Negative controls: unknown law, dead candidate endorsement, unknown realm
	var n_law := sim_elec.set_succession_law(rid, "tanistry")
	var act_neg := _Actions.new(sim_elec)
	act_neg.join_slot(0, "Probe", rid, cap_id, 100, 15.0)
	var n_dead_cand := act_neg.endorse_candidate(0, rid, 100001, 10)  # 100001 is late King Aldric (dead!)
	var n_bad_realm := sim_elec.trigger_ruler_death(999999, "illness")
	var n_double_death := sim_hl.trigger_ruler_death(500099, "illness")  # Already interregnum (no living ruler!)
	var neg_ok := (not bool(n_law["ok"])) and (not bool(n_dead_cand["ok"])) and (not bool(n_bad_realm["ok"])) and (not bool(n_double_death["ok"]))
	_check("NV2", neg_ok,
		"Negative controls: unknown law ('tanistry'), dead candidate endorsement, unknown realm, and interregnum double-death all rejected cleanly")

	# Audit regressions: 0 electors, 0 candidates, stale endorsement clear, bribe-after-succession, 0-realm empty sim
	var sim_0e := _Sim.new(42)
	sim_0e.load_json(snap)
	sim_0e.set_succession_law(rid, "elective")
	for nid: int in sim_0e.notables.keys():
		if nid != 100001 and nid != 100002:
			sim_0e.notables[nid]["alive"] = false
			sim_0e.notables[nid]["status"] = "dead"
	var res_0e := sim_0e.trigger_ruler_death(rid, "illness")

	var sim_0c := _Sim.new(42)
	sim_0c.load_json(snap)
	sim_0c.set_succession_law(rid, "elective")
	for nid: int in sim_0c.notables.keys():
		if nid != 100001:
			sim_0c.notables[nid]["alive"] = false
			sim_0c.notables[nid]["status"] = "dead"
	var res_0c := sim_0c.trigger_ruler_death(rid, "illness")

	var stale_cleared := not sim_swing.player_endorsements.has(rid)
	var r_bribe_post := act_swing.endorse_candidate(0, rid, int(res_swing["successor_id"]), 50)
	var sim_empty := _Sim.new(7)
	var empty_step := sim_empty.step_day()
	var sim_empty2 := _Sim.new(9)
	var empty_rt := sim_empty2.load_json(sim_empty.save_json())
	var reg2_ok := bool(res_0e["ok"]) and bool(res_0e["heirless_crisis"]) and int(res_0e["successor_id"]) == 0 and String(res_0e["line_tier"]) == "no_electors" \
		and bool(res_0c["ok"]) and bool(res_0c["heirless_crisis"]) and int(sim_0c.realms[rid]["heir"]) == 0 and sim_0c.succession_records.size() == 1 \
		and stale_cleared and (not bool(r_bribe_post["ok"])) \
		and bool(empty_step["ok"]) and bool(empty_rt["ok"]) and sim_empty2.state_hash() == sim_empty.state_hash()
	_check("NV2", reg2_ok,
		"Audit regressions: elective 0-elector & 0-candidate interregnum crisis, post-succession endorsement clear & sitting-ruler bribe rejection, and 0-realm sim round-trip verified")

	_metrics["nv2_succession"] = {
		"primogeniture_successor": String(res_primo["successor_name"]),
		"primogeniture_legitimacy_after": float(res_primo["legitimacy_after"]),
		"primogeniture_unrest_delta": float(res_primo["unrest_delta"]),
		"elective_successor": String(res_elec["successor_name"]),
		"elective_votes": "%d/%d" % [int(res_elec["winner_votes"]), int(res_elec["total_votes"])],
		"elective_legitimacy_after": float(res_elec["legitimacy_after"]),
		"elective_unrest_delta": float(res_elec["unrest_delta"]),
		"player_swung_successor": String(res_swing["successor_name"]),
		"player_swayed_electors": int(res_swing["player_swayed_electors"]),
		"heirless_crisis_triggered": bool(res_hl["heirless_crisis"]),
	}


# ------------------------------------------------------------------ GATE NV3
func _gate_nv3_plots_lifecycle_and_intervention() -> void:
	print("-- Gate NV3: Plots Lifecycle & Intervention (Unchecked vs Exposed + All Verbs & Negative Controls) --")
	var rid := 500001
	var cap_id := 300001
	var base := _Sim.new(88)
	base.seed_synthetic_fixture("imperial_succession")
	var p_res := base.create_plot("assassinate_ruler", 100006, 100001, rid, cap_id, [100011, 100008])
	var pid := int((p_res["plot"] as Dictionary)["id"])
	base.step_days(2)  # Advance plot slightly so secrecy & progress are live
	var mid_snap := base.save_json()

	# Branch A: Unchecked plot advances -> executes assassination, kills King Aldric, alters realm leadership!
	var sim_exec := _Sim.new(1)
	sim_exec.load_json(mid_snap)
	var pre_leader := int(sim_exec.realms[rid]["leader"])
	sim_exec.step_days(12)
	var plot_a: Dictionary = sim_exec.plots[pid]
	var post_leader := int(sim_exec.realms[rid]["leader"])
	var exec_ok := String(plot_a["state"]) == "executed" \
		and not bool(sim_exec.notables[100001]["alive"]) \
		and post_leader != pre_leader \
		and String(sim_exec.situations[int(plot_a["situation_id"])]["state"]) == "resolved"

	# Branch B: Slot 0 exposes the EXACT SAME plot -> dismantled, conspirators jailed/wanted, King Aldric saved!
	var sim_exp := _Sim.new(1)
	sim_exp.load_json(mid_snap)
	var act_exp := _Actions.new(sim_exp)
	act_exp.join_slot(0, "Watch Informant", rid, cap_id, 120, 20.0)
	var exp_res := act_exp.expose_plot(0, pid)
	var plot_b: Dictionary = sim_exp.plots[pid]
	var arrested: Array = exp_res.get("arrested", [])
	var wanted: Array = exp_res.get("wanted", [])
	var exp_ok := bool(exp_res["ok"]) and String(plot_b["state"]) == "exposed" \
		and bool(sim_exp.notables[100001]["alive"]) and int(sim_exp.realms[rid]["leader"]) == pre_leader \
		and (arrested.size() + wanted.size()) == 3 \
		and String(sim_exp.notables[100006]["status"]) == "jailed" \
		and String(sim_exp.situations[int(plot_b["situation_id"])]["state"]) == "resolved"
	_check("NV3", exec_ok and exp_ok,
		"Same conspiracy diverged cleanly: Branch A unchecked -> EXECUTED (leader %d -> %d) vs Branch B Slot 0 EXPOSED (%d jailed, %d wanted, target alive)" % [
			pre_leader, post_leader, arrested.size(), wanted.size()
		])

	# Test remaining verbs (warn_target, blackmail_plotter, join_plot) + secondary plot kinds (sabotage_granary, embezzle_tithe, frame_rival)
	var sim_v := _Sim.new(1)
	sim_v.load_json(mid_snap)
	var act_v := _Actions.new(sim_v)
	act_v.join_slot(0, "Broker", rid, cap_id, 100, 18.0)
	var sec_pre := float(sim_v.plots[pid]["secrecy"])
	var prog_pre := float(sim_v.plots[pid]["progress"])
	var bm := act_v.blackmail_plotter(0, pid)
	var wn := act_v.warn_plot_target(0, pid)
	var sec_post := float(sim_v.plots[pid]["secrecy"])
	var prog_post := float(sim_v.plots[pid]["progress"])

	# Join & execute sabotage_granary + embezzle_tithe + frame_rival
	var sg := sim_v.create_plot("sabotage_granary", 100011, 0, rid, cap_id, [100008])
	var sg_id := int((sg["plot"] as Dictionary)["id"])
	var jn := act_v.join_plot(0, sg_id)
	var em := sim_v.create_plot("embezzle_tithe", 100008, 0, rid, cap_id, [])
	var em_id := int((em["plot"] as Dictionary)["id"])
	var fr := sim_v.create_plot("frame_rival", 100006, 100004, rid, cap_id, [])
	var fr_id := int((fr["plot"] as Dictionary)["id"])
	var treas_pre := float(sim_v.realms[rid]["treasury"])
	var grain_pre := float((sim_v.compute_world_surfaces(cap_id)["effective_prices"] as Dictionary)["grain"])
	sim_v.step_days(12)
	var grain_post := float((sim_v.compute_world_surfaces(cap_id)["effective_prices"] as Dictionary)["grain"])
	# Also verify usurp_seat plot (5th/5 plot kind) & lenient-law exposure marking co-conspirator wanted
	var sim_us := _Sim.new(91)
	sim_us.seed_synthetic_fixture("imperial_succession")
	var us_res := sim_us.create_plot("usurp_seat", 100006, 100001, rid, cap_id, [100011])
	var us_id := int((us_res["plot"] as Dictionary)["id"])
	sim_us.step_days(12)
	var us_ok := String(sim_us.plots[us_id]["state"]) == "executed" \
		and int(sim_us.realms[rid]["leader"]) == 100006 \
		and String(sim_us.notables[100001]["status"]) == "exiled"

	var sim_len := _Sim.new(92)
	sim_len.seed_synthetic_fixture("imperial_succession")
	sim_len.configure({"law_harshness": 0.2})
	var len_p := int((sim_len.create_plot("embezzle_tithe", 100006, 0, rid, cap_id, [100005, 100009, 100011])["plot"] as Dictionary)["id"])
	var len_exp := sim_len.resolve_plot_exposed(len_p, 800000, 0)
	var len_wanted: Array = len_exp.get("wanted", [])
	var len_arrested: Array = len_exp.get("arrested", [])

	var verbs_ok := bool(bm["ok"]) and int(bm["payout"]) >= 15 \
		and bool(wn["ok"]) and sec_post < sec_pre - 0.40 and prog_post < prog_pre \
		and bool(jn["ok"]) \
		and String(sim_v.plots[sg_id]["state"]) == "executed" and grain_post > grain_pre + 0.35 \
		and String(sim_v.plots[em_id]["state"]) == "executed" and float(sim_v.realms[rid]["treasury"]) < treas_pre \
		and String(sim_v.plots[fr_id]["state"]) == "executed" and String(sim_v.notables[100004]["status"]) == "jailed" \
		and us_ok and len_arrested.size() >= 1 and len_wanted.size() >= 1
	_check("NV3", verbs_ok,
		"All 5/5 plot kinds & verbs verified: blackmail (+%d coin), warn_target (sec %.2f->%.2f), join_plot, sabotage_granary (grain %.2f->%.2f), embezzle_tithe, frame_rival, usurp_seat (exiled ruler) & lenient verdict (%d jailed, %d wanted)" % [
			int(bm.get("payout", 0)), sec_pre, sec_post, grain_pre, grain_post, len_arrested.size(), len_wanted.size()
		])

	# Negative controls: inactive/departed slot, unknown plot, already-closed plot, unknown plot kind, self-target
	act_exp.join_slot(1, "Departing Scout", rid, cap_id, 50, 10.0)
	act_exp.leave_slot(1)
	var n_inactive := act_exp.expose_plot(1, pid)
	var n_unknown_plot := act_exp.expose_plot(0, 999999)
	var n_re_expose := act_exp.expose_plot(0, pid)
	var n_bad_kind := sim_exp.create_plot("summon_meteor", 100005, 100001, rid, cap_id)
	var n_self_tgt := sim_exp.create_plot("frame_rival", 100005, 100005, rid, cap_id)
	var neg_ok := (not bool(n_inactive["ok"])) and (not bool(n_unknown_plot["ok"])) \
		and (not bool(n_re_expose["ok"])) and (not bool(n_bad_kind["ok"])) and (not bool(n_self_tgt["ok"]))
	_check("NV3", neg_ok,
		"Negative controls: inactive slot, unknown plot, re-exposing closed plot, unknown plot kind & self-target all rejected cleanly")

	# Audit regressions: ruler self-assassination, stale dead target, usurper self-exile, warn spam, direct neg slot, dead-leader blackmail, ghost favor 0
	var sim_pr := _Sim.new(88)
	sim_pr.seed_synthetic_fixture("imperial_succession")
	var r_self_ass := sim_pr.create_plot("assassinate_ruler", 100001, 100005, rid, cap_id, [])
	var r_nonruler_ass := sim_pr.create_plot("assassinate_ruler", 100006, 100005, rid, cap_id, [])
	var r_tgt_consp := sim_pr.create_plot("assassinate_ruler", 100006, 100001, rid, cap_id, [100001])

	var p_stale_id := int((sim_pr.create_plot("assassinate_ruler", 100006, 100001, rid, cap_id, [100011, 100008])["plot"] as Dictionary)["id"])
	sim_pr.trigger_ruler_death(rid, "natural")
	sim_pr.step_days(12)
	var stale_safe := String(sim_pr.plots[p_stale_id]["state"]) == "abandoned" and bool(sim_pr.notables[100002]["alive"])

	var sim_us2 := _Sim.new(88)
	sim_us2.seed_synthetic_fixture("imperial_succession")
	sim_us2.set_succession_law(rid, "elective")
	var p_u2_id := int((sim_us2.create_plot("usurp_seat", 100005, 100001, rid, cap_id, [])["plot"] as Dictionary)["id"])
	sim_us2.trigger_ruler_death(rid, "natural")
	sim_us2.step_days(15)
	var usurp_safe := String(sim_us2.plots[p_u2_id]["state"]) == "abandoned" and String(sim_us2.notables[100005]["status"]) == "free"

	var sim_w := _Sim.new(88)
	sim_w.seed_synthetic_fixture("imperial_succession")
	var pw_id := int((sim_w.create_plot("assassinate_ruler", 100006, 100001, rid, cap_id, [100011])["plot"] as Dictionary)["id"])
	var act_w := _Actions.new(sim_w)
	act_w.join_slot(0, "Guard", rid, cap_id, 100, 20.0)
	var w1 := act_w.warn_plot_target(0, pw_id)
	var w2 := act_w.warn_plot_target(0, pw_id)
	var r_neg_j := sim_w.apply_plot_join(pw_id, -1)
	var r_neg_e := sim_w.resolve_plot_exposed(pw_id, 0, -5)
	sim_w.notables[100006]["alive"] = false
	sim_w.notables[100006]["status"] = "dead"
	var r_bm_dead := act_w.blackmail_plotter(0, pw_id)
	var psg_id := int((sim_w.create_plot("sabotage_granary", 100008, 0, rid, cap_id, [])["plot"] as Dictionary)["id"])
	act_w.expose_plot(0, psg_id)
	var no_ghost_fav := not (act_w.get_slot_state(0)["favors"] as Dictionary).has(_Rng.to_hex64(0))

	var reg3_ok := (not bool(r_self_ass["ok"])) and (not bool(r_nonruler_ass["ok"])) and (not bool(r_tgt_consp["ok"])) \
		and stale_safe and usurp_safe and bool(w1["ok"]) and (not bool(w2["ok"])) \
		and (not bool(r_neg_j["ok"])) and (not bool(r_neg_e["ok"])) and (not bool(r_bm_dead["ok"])) and no_ghost_fav
	_check("NV3", reg3_ok,
		"Audit regressions: ruler self-assassination, stale-target coup, usurper self-exile, repeat-warn spam, direct neg slot, dead-leader blackmail & ghost favor(0) all prevented")

	_metrics["nv3_plots"] = {
		"plot_id": pid,
		"unchecked_state": String(plot_a["state"]),
		"unchecked_new_leader": post_leader,
		"exposed_state": String(plot_b["state"]),
		"exposed_arrested": arrested.size(),
		"exposed_wanted": wanted.size(),
		"blackmail_payout": int(bm.get("payout", 0)),
		"sabotage_grain_price_before": grain_pre,
		"sabotage_grain_price_after": grain_post,
	}


# ------------------------------------------------------------------ GATE NV4
func _gate_nv4_policies_and_world_surfaces() -> void:
	print("-- Gate NV4: Policies With Measurable World Surfaces (+ Negative Controls) --")
	var sim := _Sim.new(101)
	var tag_chk := sim.validate_policy_tags()
	_check("NV4", bool(tag_chk["ok"]) and int(tag_chk["checked"]) == 6,
		"All %d policy tags validated 1:1 against data/cultures/_shared.json policy_tags" % int(tag_chk["checked"]))

	sim.seed_synthetic_fixture("imperial_succession")
	var rid := 500001
	var cap_id := 300001
	var ruler_id := 100001
	var base_surf := sim.compute_world_surfaces(cap_id)

	# Regime A: Enact grain_tariff + curfew_watch
	var e_tar := sim.enact_policy(rid, "grain_tariff", ruler_id)
	var e_cur := sim.enact_policy(rid, "curfew_watch", ruler_id)
	var surf_a := sim.compute_world_surfaces(cap_id)

	var a_grain := float((surf_a["effective_prices"] as Dictionary)["grain"])
	var b_grain := float((base_surf["effective_prices"] as Dictionary)["grain"])
	var a_guard := float(surf_a["guard_patrol_mult"])
	var a_fine := float(surf_a["fine_mult"])
	var a_unr := float(surf_a["effective_unrest"])
	var a_tax := float(surf_a["tax_rate"])
	var a_appr: Dictionary = surf_a["approval_summary"]
	var a_tags: Array = surf_a["rumour_tags"]
	var a_procls: Array = surf_a["proclamations"]

	# Verify proclamations have ZERO unresolved {token} or #symbol# placeholders
	var token_leaks := 0
	for p_v in a_procls:
		var txt := String((p_v as Dictionary)["text"])
		if txt.find("{") != -1 or txt.find("}") != -1 or txt.find("#") != -1 or txt.length() < 30:
			token_leaks += 1

	var reg_a_ok := bool(e_tar["ok"]) and bool(e_cur["ok"]) \
		and a_grain > b_grain + 0.25 \
		and a_tax > float(base_surf["tax_rate"]) + 0.08 \
		and a_guard >= 1.45 and bool(surf_a["curfew_active"]) \
		and a_fine > float(base_surf["fine_mult"]) + 0.50 \
		and a_unr > float(base_surf["effective_unrest"]) + 0.18 \
		and int(a_appr["supporters"]) >= 1 and int(a_appr["opponents"]) >= 1 \
		and ("policy:grain_tariff" in a_tags) and ("surface:dusk_bell" in a_tags) \
		and a_procls.size() == 2 and token_leaks == 0
	_check("NV4", reg_a_ok,
		"Regime A (grain_tariff + curfew_watch): grain %.2f->%.2f, tax %.0f%%->%.0f%%, guard x%.2f, fine x%.2f, curfew=ON, unrest %.2f->%.2f, approvals +%d/-%d, 0 proclamation leaks" % [
			b_grain, a_grain, float(base_surf["tax_rate"]) * 100.0, a_tax * 100.0,
			a_guard, a_fine, float(base_surf["effective_unrest"]), a_unr,
			int(a_appr["supporters"]), int(a_appr["opponents"])
		])

	# Regime B: Repeal tariff & curfew, enact free_charter -> prices, tax, fine, unrest all drop cleanly!
	var r_tar := sim.repeal_policy(rid, "grain_tariff", ruler_id)
	var r_cur := sim.repeal_policy(rid, "curfew_watch", ruler_id)
	var e_free := sim.enact_policy(rid, "free_charter", ruler_id)
	var surf_b := sim.compute_world_surfaces(cap_id)
	var b2_grain := float((surf_b["effective_prices"] as Dictionary)["grain"])
	var b2_tax := float(surf_b["tax_rate"])
	var b2_unr := float(surf_b["effective_unrest"])
	var b2_fine := float(surf_b["fine_mult"])
	var b2_tags: Array = surf_b["rumour_tags"]
	for p_v in (surf_b["proclamations"] as Array):
		var txt := String((p_v as Dictionary)["text"])
		if txt.find("{") != -1 or txt.find("}") != -1 or txt.find("#") != -1:
			token_leaks += 1

	# Also verify remaining 3 policies (sanctuary_tithe, conscription_levy, hearth_fire_code)
	var e_tithe := sim.enact_policy(rid, "sanctuary_tithe", ruler_id)
	var e_levy := sim.enact_policy(rid, "conscription_levy", ruler_id)
	var e_fire := sim.enact_policy(rid, "hearth_fire_code", ruler_id)
	var surf_all := sim.compute_world_surfaces(cap_id)

	var reg_b_ok := bool(r_tar["ok"]) and bool(r_cur["ok"]) and bool(e_free["ok"]) \
		and b2_grain < b_grain - 0.10 and b2_grain < a_grain - 0.40 \
		and b2_tax < float(base_surf["tax_rate"]) \
		and not bool(surf_b["curfew_active"]) \
		and b2_fine < a_fine - 0.60 \
		and b2_unr < float(base_surf["effective_unrest"]) \
		and ("policy:free_charter" in b2_tags) and ("rumour:cheap_loaf" in b2_tags) \
		and bool(e_tithe["ok"]) and bool(e_levy["ok"]) and bool(e_fire["ok"]) \
		and (surf_all["visible_props"] as Array).size() == 4 \
		and token_leaks == 0
	_check("NV4", reg_b_ok,
		"Regime B (free_charter) contrast verified: grain %.2f vs %.2f, tax %.0f%% vs %.0f%%, fine x%.2f vs x%.2f, unrest %.2f vs %.2f; all 6 policies enact cleanly with 0 token leaks" % [
			b2_grain, a_grain, b2_tax * 100.0, a_tax * 100.0, b2_fine, a_fine, b2_unr, a_unr
		])

	# Negative controls: unauthorized non-ruler actor, unknown policy, duplicate active policy, repeal inactive, unknown realm
	var n_unauth := sim.enact_policy(rid, "grain_tariff", 100008)  # Factor Bramwell is NOT ruler!
	var n_unauth_rep := sim.repeal_policy(rid, "free_charter", 100008)
	var n_bad_pol := sim.enact_policy(rid, "tax_air", ruler_id)
	var n_dup_pol := sim.enact_policy(rid, "free_charter", ruler_id)
	var n_inact_rep := sim.repeal_policy(rid, "curfew_watch", ruler_id)
	var n_bad_realm := sim.enact_policy(999999, "free_charter", ruler_id)
	var neg_ok := (not bool(n_unauth["ok"])) and String(n_unauth["error"]).find("unauthorized") != -1 \
		and (not bool(n_unauth_rep["ok"])) and (not bool(n_bad_pol["ok"])) \
		and (not bool(n_dup_pol["ok"])) and (not bool(n_inact_rep["ok"])) and (not bool(n_bad_realm["ok"]))
	_check("NV4", neg_ok,
		"Negative controls: unauthorized non-ruler enact/repeal, unknown policy, duplicate policy, inactive repeal & unknown realm all rejected cleanly")

	# Audit regressions: conflicting policies (grain_tariff vs free_charter + lobby), jailed ruler, read-only surfaces
	var sim_p4 := _Sim.new(101)
	sim_p4.seed_synthetic_fixture("imperial_succession")
	var act_p4 := _Actions.new(sim_p4)
	act_p4.join_slot(0, "Lobbyist", rid, cap_id, 100, 20.0)
	sim_p4.enact_policy(rid, "grain_tariff", ruler_id)
	var r_conf_a := sim_p4.enact_policy(rid, "free_charter", ruler_id)
	var coin_pre_lob := int(act_p4.get_slot_state(0)["coin"])
	var r_conf_lob := act_p4.lobby_policy(0, rid, "free_charter", true, 30)
	var coin_kept := int(act_p4.get_slot_state(0)["coin"]) == coin_pre_lob
	sim_p4.repeal_policy(rid, "grain_tariff", ruler_id)
	sim_p4.enact_policy(rid, "free_charter", ruler_id)
	var r_conf_b := sim_p4.enact_policy(rid, "grain_tariff", ruler_id)
	sim_p4.notables[ruler_id]["status"] = "jailed"
	var r_jail_en := sim_p4.enact_policy(rid, "curfew_watch", ruler_id)
	var r_jail_rp := sim_p4.repeal_policy(rid, "free_charter", ruler_id)
	var sim_ro := _Sim.new(101)
	sim_ro.seed_synthetic_fixture("imperial_succession")
	(sim_ro.realms[rid]["active_policies"] as Array).append("grain_tariff")
	var h_ro_pre := sim_ro.state_hash()
	sim_ro.compute_world_surfaces(cap_id)
	var surf_ro := sim_ro.state_hash() == h_ro_pre
	var reg4_ok := (not bool(r_conf_a["ok"])) and (not bool(r_conf_lob["ok"])) and coin_kept \
		and (not bool(r_conf_b["ok"])) and (not bool(r_jail_en["ok"])) and (not bool(r_jail_rp["ok"])) and surf_ro
	_check("NV4", reg4_ok,
		"Audit regressions: conflicting policies (grain_tariff <-> free_charter + lobby), jailed ruler enact/repeal rejected, and compute_world_surfaces() verified read-only")

	_metrics["nv4_policies"] = {
		"regime_a_grain_price": a_grain,
		"regime_b_grain_price": b2_grain,
		"regime_a_guard_mult": a_guard,
		"regime_a_fine_mult": a_fine,
		"regime_b_fine_mult": b2_fine,
		"regime_a_unrest": a_unr,
		"regime_b_unrest": b2_unr,
		"proclamations_rendered": (surf_all["proclamations"] as Array).size(),
		"proclamation_token_leaks": token_leaks,
	}


# ------------------------------------------------------------------ GATE NV5
func _gate_nv5_multiplayer_isolation_and_lint() -> void:
	print("-- Gate NV5: 2-Player Isolation (MULTIPLAYER_READY.md) & Static Lint --")
	var sim := _Sim.new(202)
	sim.seed_synthetic_fixture("imperial_succession")
	var rid := 500001
	var cap_id := 300001
	sim.assign_ambition(100007, "build_sanctuary")
	sim.assign_ambition(100009, "raise_warband")
	var p1 := int((sim.create_plot("assassinate_ruler", 100006, 100001, rid, cap_id, [100011])["plot"] as Dictionary)["id"])
	var p2 := int((sim.create_plot("sabotage_granary", 100008, 0, rid, cap_id, [])["plot"] as Dictionary)["id"])

	var act := _Actions.new(sim)
	var j0 := act.join_slot(0, "Envoy Aldric", rid, cap_id, 250, 35.0)
	var j1 := act.join_slot(1, "Envoy Maren", rid, cap_id, 250, 35.0)

	# Forward isolation: Slot 0 acts across EVERY political verb -> Slot 1's hash must remain 100% unchanged!
	var s1_pre := act.slot_hash(1)
	var r0_end := act.endorse_candidate(0, rid, 100003, 50)
	var r0_sec := act.discover_plot_secret(0, p1, "tavern_informant")
	var r0_bm := act.blackmail_plotter(0, p1)
	var r0_exp := act.expose_plot(0, p1)
	var r0_lob := act.lobby_policy(0, rid, "hearth_fire_code", true, 20)
	var r0_amb := act.back_ambition(0, 100007, "build_sanctuary", 25, false)
	var s1_post := act.slot_hash(1)
	var s0_mid := act.slot_hash(0)
	var fwd_iso := bool(j0["ok"]) and bool(j1["ok"]) \
		and bool(r0_end["ok"]) and bool(r0_sec["ok"]) and bool(r0_bm["ok"]) \
		and bool(r0_exp["ok"]) and bool(r0_lob["ok"]) and bool(r0_amb["ok"]) \
		and s1_post == s1_pre \
		and (act.get_slot_state(1)["known_secrets"] as Array).is_empty() \
		and (act.get_slot_state(1)["favors"] as Dictionary).is_empty() \
		and not (act.get_slot_state(0)["known_secrets"] as Array).is_empty()

	# Reverse isolation: Slot 1 acts -> Slot 0's hash must remain 100% unchanged!
	var r1_sec := act.discover_plot_secret(1, p2, "harbour_rumour")
	var r1_wn := act.warn_plot_target(1, p2)
	var r1_end := act.endorse_candidate(1, rid, 100005, 30)
	var r1_lob := act.lobby_policy(1, rid, "free_charter", true, 15)
	var r1_amb := act.back_ambition(1, 100009, "raise_warband", 20, false)
	var s0_post := act.slot_hash(0)
	var rev_iso := bool(r1_sec["ok"]) and bool(r1_wn["ok"]) and bool(r1_end["ok"]) \
		and bool(r1_lob["ok"]) and bool(r1_amb["ok"]) \
		and s0_post == s0_mid \
		and act.slot_hash(1) != s1_pre

	# Departed slot rejection
	var lv := act.leave_slot(1)
	var after_leave := act.lobby_policy(1, rid, "grain_tariff", true, 10)
	_check("NV5", fwd_iso and rev_iso and bool(lv["ok"]) and not bool(after_leave["ok"]),
		"Bidirectional 2-player isolation exact: Slot0->Slot1 hash %s==%s, Slot1->Slot0 hash %s==%s; departed Slot 1 rejected cleanly" % [
			s1_pre, s1_post, s0_mid, s0_post
		])

	# Static regex lint across ALL .gd files in spikes/m6_notables_v2/
	var spike_root := ProjectSettings.globalize_path("res://")
	var singleton_patterns := [
		["\\bthe_player\\b", "the_player singleton"],
		["\\bglobal_player\\b", "global_player singleton"],
		["\\bcurrent_player\\b", "current_player singleton"],
		["\\bplayer_singleton\\b", "player_singleton"],
		["\\bPlayer\\.instance\\b", "Player.instance singleton"],
		["\\bget_player\\s*\\(", "get_player() singleton"],
		["\\bsingle_player_state\\b", "single_player_state"],
	]
	var rng_patterns := [
		["\\brandf\\s*\\(", "raw randf()"],
		["\\brandi\\s*\\(", "raw randi()"],
		["\\brandfn\\s*\\(", "raw randfn()"],
		["\\brandf_range\\s*\\(", "raw randf_range()"],
		["\\brandi_range\\s*\\(", "raw randi_range()"],
		["\\brandomize\\s*\\(", "raw randomize()"],
		["\\.pick_random\\s*\\(", "Array.pick_random()"],
		["\\.shuffle\\s*\\(", "Array.shuffle()"],
		["\\bRandomNumberGenerator\\b", "stateful RandomNumberGenerator"],
	]
	var s_hits := _lint_tree(spike_root, singleton_patterns)
	var r_hits := _lint_tree(spike_root, rng_patterns)
	_check("NV5", s_hits.is_empty() and r_hits.is_empty(),
		"Static lint across spikes/m6_notables_v2/**: %d player-singleton hits, %d unseeded global RNG hits" % [
			s_hits.size(), r_hits.size()
		])

	_metrics["nv5_multiplayer_and_lint"] = {
		"slot0_hash": s0_post,
		"slot1_pre_hash": s1_pre,
		"slot1_post_hash": act.slot_hash(1),
		"singleton_lint_hits": s_hits.size(),
		"rng_lint_hits": r_hits.size(),
	}


# ------------------------------------------------------------------ GATE NV6
func _gate_nv6_save_load_and_adversarial() -> void:
	print("-- Gate NV6: Deterministic Save/Load Round-Trip & Adversarial Input Hardening --")
	# 1. Mid-simulation save/load on LIVE Chronicle entities (64-bit EntityIds >= 2^56!) + 2 active slots
	var ch := _create_live_old_empire(1, 2)
	var sim_a := _Sim.new(1)
	sim_a.seed_from_chronicle(ch, 0)
	var act_a := _Actions.new(sim_a)
	var realm_ids: Array = sim_a.realms.keys()
	realm_ids.sort()
	var rid := int(realm_ids[0])
	var cap_id := int(sim_a.realms[rid]["capital"])
	var ruler_id := int(sim_a.realms[rid]["leader"])

	# Pick two living non-ruler notables in this live realm
	var realm_nots: Array[int] = []
	for nid: int in sim_a.notables.keys():
		if nid != ruler_id and bool(sim_a.notables[nid]["alive"]) and int(sim_a.notables[nid]["liege"]) == rid:
			realm_nots.append(nid)
	realm_nots.sort()

	sim_a.enact_policy(rid, "grain_tariff", ruler_id)
	var live_plot_id := 0
	if realm_nots.size() >= 2:
		var pr := sim_a.create_plot("embezzle_tithe", realm_nots[0], 0, rid, cap_id, [realm_nots[1]])
		live_plot_id = int((pr["plot"] as Dictionary)["id"])
	act_a.join_slot(0, "Live Envoy 0", rid, cap_id, 180, 22.0)
	act_a.join_slot(1, "Live Envoy 1", rid, cap_id, 160, 19.0)
	if live_plot_id != 0:
		act_a.discover_plot_secret(0, live_plot_id, "live_spy")
	if realm_nots.size() >= 1:
		act_a.endorse_candidate(1, rid, realm_nots[0], 25)
	sim_a.step_days(5)

	var pre_bundle_hash := act_a.state_hash()
	var pre_sim_hash := sim_a.state_hash()
	var pre_s0 := act_a.slot_hash(0)
	var pre_s1 := act_a.slot_hash(1)
	var saved_json := act_a.save_json()

	var sim_b := _Sim.new(999)
	var act_b := _Actions.new(sim_b)
	var load_res := act_b.load_json(saved_json)
	var ids_exact := sim_b.realms.has(rid) and sim_b.settlements.has(cap_id) and sim_b.notables.has(ruler_id)
	var rt_ok := bool(load_res["ok"]) and ids_exact \
		and act_b.state_hash() == pre_bundle_hash \
		and sim_b.state_hash() == pre_sim_hash \
		and act_b.slot_hash(0) == pre_s0 \
		and act_b.slot_hash(1) == pre_s1

	# Advance BOTH original and restored +15 days -> continuation must be 100% bit-identical!
	sim_a.step_days(15)
	sim_b.step_days(15)
	var cont_ok := act_a.state_hash() == act_b.state_hash() and sim_a.state_hash() == sim_b.state_hash()
	_check("NV6", rt_ok and cont_ok,
		"Live Chronicle 64-bit EntityId mid-sim Save/Load exact (rid=0x%s, H=%s) + 15-day continuation exact (H+15d=%s)" % [
			_Rng.to_hex64(rid), pre_bundle_hash, act_a.state_hash()
		])

	# 2. Lossless int64 (> 9e15 & negative int64) hex64 round-trip fidelity
	var hex_ok := true
	for x: int in [0, 1, -1, 9007199254740993, 8152386140832988911, -7046029254386353131, 9223372036854775807, -9223372036854775807 - 1]:
		var bk := _Rng.from_hex64(_Rng.to_hex64(x))
		if not bool(bk["ok"]) or int(bk["value"]) != x:
			hex_ok = false
	var int64_ok := hex_ok
	for s64: int in [8152386140832988911, -7046029254386353131]:
		var s_hi := _Sim.new(s64)
		s_hi.seed_synthetic_fixture("imperial_succession")
		s_hi.next_event_id = 9007199254740997
		var a_hi := _Actions.new(s_hi)
		var huge_slot := 9007199254741234
		a_hi.join_slot(huge_slot, "Highborn", 500001, 300001, 200, 30.0)
		a_hi.endorse_candidate(huge_slot, 500001, 100005, 25)
		var h_pre := a_hi.state_hash()
		var sh_pre := a_hi.slot_hash(huge_slot)
		var s_lo := _Sim.new(1)
		var a_lo := _Actions.new(s_lo)
		var lr := a_lo.load_json(a_hi.save_json())
		if not bool(lr["ok"]) or s_lo.world_seed != s64 or s_lo.next_event_id != 9007199254740997 or a_lo.state_hash() != h_pre or a_lo.slot_hash(huge_slot) != sh_pre:
			int64_ok = false
	_check("NV6", int64_ok,
		"Lossless signed int64 (> 9e15, INT64_MAX, INT64_MIN, negative) JSON hex64 round-trip exact across world_seed, counters & huge player_slot")

	# 3. Adversarial input hardening (malformed JSON, tamper, NaN/Inf, negative slots, crafted valid-checksum corruptions)
	var guard_pre := act_b.state_hash()
	var r_mal := act_b.load_json("{corrupt_json!!!")
	var r_empty := act_b.load_json("")
	var r_tamper := act_b.load_json(saved_json.replace(pre_bundle_hash, "0000000000000000"))
	var r_bad_fmt := act_b.from_dict({"format": "wrong", "version": 99, "state_hash_hex": "0000000000000000"})

	# Crafted valid-checksum snapshots with corrupted schema / negative slot / bad succession law / bad traits
	var resign := func(d: Dictionary) -> Dictionary:
		d.erase("state_hash_hex")
		var dec := _Rng.decode_json_lossless(d)
		d["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(dec["value"]))
		return d

	var c_neg_slot: Dictionary = JSON.parse_string(saved_json)
	(c_neg_slot["player_slots"] as Dictionary)[_Rng.to_hex64(-5)] = {
		"player_slot": {"$i64": _Rng.to_hex64(-5)}, "active": true, "coin": {"$i64": _Rng.to_hex64(10)},
		"influence": 5.0, "favors": {}, "known_secrets": [], "endorsements": {},
	}
	var r_c_neg := act_b.from_dict(resign.call(c_neg_slot))

	var c_non_dict_slot: Dictionary = JSON.parse_string(saved_json)
	(c_non_dict_slot["player_slots"] as Dictionary)[_Rng.to_hex64(0)] = "NOT_A_DICT"
	var r_c_nd := act_b.from_dict(resign.call(c_non_dict_slot))

	var c_bad_law: Dictionary = JSON.parse_string(saved_json)
	var first_rk := String((c_bad_law["sim"]["realms"] as Dictionary).keys()[0])
	((c_bad_law["sim"]["realms"] as Dictionary)[first_rk] as Dictionary)["succession_law"] = "bogus_law"
	var r_c_law := act_b.from_dict(resign.call(c_bad_law))

	var c_bad_traits: Dictionary = JSON.parse_string(saved_json)
	var first_nk := String((c_bad_traits["sim"]["notables"] as Dictionary).keys()[0])
	((c_bad_traits["sim"]["notables"] as Dictionary)[first_nk] as Dictionary)["traits"] = [1, 2]
	var r_c_traits := act_b.from_dict(resign.call(c_bad_traits))

	# Runtime adversarial calls: NaN/Inf, negative slot, negative bribe, atomic configure rollback
	var r_nan_cfg := sim_b.configure({"law_harshness": 1.8, "election_volatility": NAN})
	var r_inf_cfg := sim_b.configure({"plot_rate_scale": INF})
	var r_neg_slot := act_b.join_slot(-1, "Bad", rid, cap_id, 50, 10.0)
	var r_nan_inf := act_b.join_slot(9, "BadInf", rid, cap_id, 50, NAN)
	var r_neg_bribe := act_b.endorse_candidate(0, rid, ruler_id, -25)
	var r_neg_coin := act_b.lobby_policy(0, rid, "free_charter", true, -10)
	var rng_safe := _Rng.draw_bell(1, 1, _Rng.STREAM_POL_SUCCESSION, 1, NAN, 0) == 0.0 \
		and _Rng.draw_bell(1, 1, _Rng.STREAM_POL_SUCCESSION, 1, INF, 0) == 0.0 \
		and _Rng.pick_weighted_index([NAN, 5.0, INF], 1, 1, _Rng.STREAM_POL_SUCCESSION, 1, 0) == 1

	var adv_ok := (not bool(r_mal["ok"])) and (not bool(r_empty["ok"])) \
		and (not bool(r_tamper["ok"])) and String(r_tamper["error"]).find("checksum") != -1 \
		and (not bool(r_bad_fmt["ok"])) \
		and (not bool(r_c_neg["ok"])) and (not bool(r_c_nd["ok"])) \
		and (not bool(r_c_law["ok"])) and (not bool(r_c_traits["ok"])) \
		and (not bool(r_nan_cfg["ok"])) and (not bool(r_inf_cfg["ok"])) \
		and (not bool(r_neg_slot["ok"])) and (not bool(r_nan_inf["ok"])) \
		and (not bool(r_neg_bribe["ok"])) and (not bool(r_neg_coin["ok"])) \
		and rng_safe \
		and act_b.state_hash() == guard_pre
	_check("NV6", adv_ok,
		"Adversarial hardening (15 attack vectors): malformed JSON, tampered checksum, crafted schema/negative-slot/bad-law/bad-traits, NaN/Inf, negative slot/bribe & atomic rollback all rejected with 0 state mutation")

	# 4. Extended audit regressions: non-dict from_dict(), crafted valid-checksum missing counters, OOB knobs, conflicting policies, corrupt rows & int64 draw_int_range overflow
	var guard_ext := act_b.state_hash()
	var nd_str: Variant = "not_a_dict"
	var nd_arr: Variant = [1, 2]
	var r_nd_sim: Dictionary = sim_b.call("from_dict", nd_str)
	var r_nd_act: Dictionary = act_b.call("from_dict", nd_arr)

	var c_no_ct: Dictionary = JSON.parse_string(saved_json)
	(c_no_ct["sim"] as Dictionary)["counters"] = {}
	var r_no_ct := act_b.from_dict(resign.call(c_no_ct))

	var c_oob_k: Dictionary = JSON.parse_string(saved_json)
	(c_oob_k["sim"]["knobs"] as Dictionary)["law_harshness"] = 999.0
	var r_oob_k := act_b.from_dict(resign.call(c_oob_k))

	var c_conf_p: Dictionary = JSON.parse_string(saved_json)
	((c_conf_p["sim"]["realms"] as Dictionary)[first_rk] as Dictionary)["active_policies"] = ["grain_tariff", "free_charter"]
	var r_conf_p := act_b.from_dict(resign.call(c_conf_p))

	var c_bad_set: Dictionary = JSON.parse_string(saved_json)
	var first_sk := String((c_bad_set["sim"]["settlements"] as Dictionary).keys()[0])
	(c_bad_set["sim"]["settlements"] as Dictionary)[first_sk] = {}
	var r_bad_set := act_b.from_dict(resign.call(c_bad_set))

	var c_bad_not: Dictionary = JSON.parse_string(saved_json)
	((c_bad_not["sim"]["notables"] as Dictionary)[first_nk] as Dictionary)["attributes"] = []
	((c_bad_not["sim"]["notables"] as Dictionary)[first_nk] as Dictionary)["traits"] = ["x", "x", "x", "x", "x", "x", "x", "x"]
	var r_bad_not := act_b.from_dict(resign.call(c_bad_not))

	var c_bad_ev: Dictionary = JSON.parse_string(saved_json)
	(c_bad_ev["sim"]["events"] as Array).append("BAD_EVENT")
	var r_bad_ev := act_b.from_dict(resign.call(c_bad_ev))

	var c_bad_ps: Dictionary = JSON.parse_string(saved_json)
	var first_psk := String((c_bad_ps["player_slots"] as Dictionary).keys()[0])
	((c_bad_ps["player_slots"] as Dictionary)[first_psk] as Dictionary).erase("plot_actions")
	var r_bad_ps := act_b.from_dict(resign.call(c_bad_ps))

	var c_neg_lt: Dictionary = JSON.parse_string(saved_json)
	(c_neg_lt["lobby_tallies"] as Dictionary)["k"] = {"support": -10.0, "oppose": 0.0}
	var r_neg_lt := act_b.from_dict(resign.call(c_neg_lt))

	var rng_huge := _Rng.draw_int_range(1, 1, _Rng.STREAM_POL_SUCCESSION, 1, 0, -9223372036854775807 - 1, 9223372036854775807)
	var rng_huge2 := _Rng.draw_int_range(1, 1, _Rng.STREAM_POL_SUCCESSION, 1, 0, -9223372036854775807 - 1, 9223372036854775807)
	var ext_ok := (not bool(r_nd_sim["ok"])) and (not bool(r_nd_act["ok"])) \
		and (not bool(r_no_ct["ok"])) and (not bool(r_oob_k["ok"])) and (not bool(r_conf_p["ok"])) \
		and (not bool(r_bad_set["ok"])) and (not bool(r_bad_not["ok"])) and (not bool(r_bad_ev["ok"])) \
		and (not bool(r_bad_ps["ok"])) and (not bool(r_neg_lt["ok"])) \
		and rng_huge == rng_huge2 \
		and act_b.state_hash() == guard_ext
	_check("NV6", ext_ok,
		"Extended snapshot & RNG audit regressions (11 vectors): non-dict from_dict, missing counters, OOB knobs, conflicting policies, corrupt settlement/notable/event/slot/lobby rows & full-int64 range draw all guarded with 0 mutation")

	_metrics["nv6_save_load"] = {
		"live_bundle_hash": pre_bundle_hash,
		"forward_15d_hash": act_a.state_hash(),
		"slot0_hash": pre_s0,
		"slot1_hash": pre_s1,
		"int64_lossless": int64_ok,
	}


# ------------------------------------------------------------------ Static Lint Helper
func _lint_tree(root_dir: String, patterns: Array) -> Array[String]:
	var regs: Array = []
	for p: Array in patterns:
		var r := RegEx.new()
		r.compile(String(p[0]))
		regs.append([r, String(p[1])])
	var hits: Array[String] = []
	_lint_dir_recursive(root_dir, regs, hits)
	return hits


func _lint_dir_recursive(dir_path: String, regs: Array, hits: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var fname := d.get_next()
	while fname != "":
		if not fname.begins_with("."):
			var full := dir_path.path_join(fname)
			if d.current_is_dir():
				_lint_dir_recursive(full, regs, hits)
			elif fname.ends_with(".gd"):
				var lines := FileAccess.get_file_as_string(full).split("\n")
				for i in lines.size():
					var ln := lines[i]
					if ln.strip_edges().begins_with("#") or ln.find("# lint-ignore") != -1:
						continue
					# Skip regex pattern string literals inside the test file itself
					if fname == "test_m6_notables_v2.gd" and (ln.find("\\\\b") != -1 or ln.find("\\\\.") != -1 or ln.find("singleton_patterns") != -1 or ln.find("rng_patterns") != -1):
						continue
					for rp: Array in regs:
						if (rp[0] as RegEx).search(ln):
							hits.append("%s:%d (%s)" % [full, i + 1, String(rp[1])])
		fname = d.get_next()
	d.list_dir_end()
