extends SceneTree
## Step 5 Integrated Headless Gate Suite for M7 Craft Sessions & Crime (`game/crime/**`):
##   - Gates CC1-CC6 (simple-mode forging & cooking, court trials, disguise & recognition,
##     crime organisations & the fence, 2-player isolation + static lint, lossless $i64 save/load & hardening)
##   - Gate CC7 (Step 5 integration):
##       * Real SaveGame Format-3 `.rlmsav` CRIM (mixed) + LDGR (slot) chunks disk round-trip
##       * Live native Chronicle DLL binding (64-bit realm, settlement, notable judge/witness/observer PersonIds)
##       * GameSession save_to_file / load_from_file (Chronicle + PLYR + LDGR + CRIM)
##       * CommandBus + dynamically registered crime/craft ops + built-in craft / pay / sell dispatch
##       * Per-slot NoticeFeed surfacing (bounties, trial convened, verdicts/exile/pardon, disguise blown toast, rank-up)
##
## Run twice to verify bit-identical deterministic digest:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://crime/tests/test_m7_craft_crime_integrated.gd

var _passed := 0
var _failed := 0
var _checks: Array[Dictionary] = []
var _metrics: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _check(gate: String, ok: bool, msg: String) -> void:
	if ok:
		_passed += 1
		print("  [PASS] [%s] %s" % [gate, msg])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s" % [gate, msg])
	_checks.append({"gate": gate, "ok": ok, "msg": msg})


func _run() -> void:
	print("=========================================================================")
	print("REALM STEP 5 — M7 CRAFT SESSIONS & CRIME INTEGRATED TEST SUITE (CC1..CC7)")
	print("=========================================================================")

	var data := CcData.new()
	var integ := data.validate_integrity()
	_check("DATA", bool(integ["ok"]), "Loaded canonical data via DataRoot (%s)" % RealmRng.canonical_json(integ["counts"]))

	_gate_cc1_simple_forging_and_cooking(data)
	_gate_cc2_court_trials(data)
	_gate_cc3_disguise_and_recognition()
	_gate_cc4_crime_organisations_and_fence()
	_gate_cc5_multiplayer_isolation_and_lint(data)
	_gate_cc6_save_load_and_hardening(data)
	_gate_cc7_savegame_chronicle_commands_and_notices(data)

	var summary := {
		"suite": "m7_craft_crime_integrated",
		"passed": _passed,
		"failed": _failed,
		"total": _passed + _failed,
		"all_passed": _failed == 0,
		"metrics": _metrics,
		"checks": _checks,
	}
	var digest := RealmRng.hash_variant(summary)
	print("-------------------------------------------------------------------------")
	print("M7_CRAFT_CRIME_INTEGRATED_DIGEST=%s" % digest)
	print("M7_CRAFT_CRIME_INTEGRATED SUMMARY: %d/%d PASS (failed=%d)" % [_passed, _passed + _failed, _failed])
	print("=========================================================================")
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# Gate CC1: simple-Mode Forging & Cooking Proof (+ Negative Controls)
# ==============================================================================
func _gate_cc1_simple_forging_and_cooking(data: CcData) -> void:
	print("-- Gate CC1: simple-Mode Forging & Cooking Proof (+ Negative Controls) --")
	var sim := SimpleCraftSim.new(data, 7701)

	var s_good := sim.start_forge_session(0, {
		"material_id": "ferrous.steel",
		"base_id": "wpn.blade.arming",
		"station_id": "st.forge",
		"heat_source_id": "hs.charcoal",
		"quench_id": "oil",
		"temper_id": "straw",
		"bellows": true,
		"skill": 55.0,
		"tool_q": 0.65,
		"target_strikes": 5,
	}, 100)
	var h1 := sim.step_forge(0, 7.5, "heat")
	var st1 := sim.hammer_strike(0, 0.50)
	sim.hammer_strike(0, 0.52)
	sim.hammer_strike(0, 0.46)
	sim.step_forge(0, 6.0, "anvil")
	var rh := sim.step_forge(0, 5.0, "reheat")
	sim.hammer_strike(0, 0.54)
	sim.hammer_strike(0, 0.48)
	var fin_good := sim.quench_and_finish(0, "oil", "straw")

	var s_cold := sim.start_forge_session(1, {
		"material_id": "ferrous.steel",
		"base_id": "wpn.blade.arming",
		"station_id": "st.forge",
		"heat_source_id": "hs.charcoal",
		"quench_id": "oil",
		"temper_id": "straw",
		"bellows": true,
		"skill": 55.0,
		"tool_q": 0.65,
		"target_strikes": 5,
	}, 100)
	sim.step_forge(1, 2.0, "heat")
	var cs1 := sim.hammer_strike(1, 0.08)
	sim.hammer_strike(1, 0.92)
	var cs3 := sim.hammer_strike(1, 0.22)
	sim.hammer_strike(1, 0.85)
	sim.hammer_strike(1, 0.12)
	var fin_cold := sim.quench_and_finish(1, "oil", "straw")

	var gi: Dictionary = fin_good.get("item", {})
	var ci: Dictionary = fin_cold.get("item", {})
	var forge_mono := (
		bool(s_good["ok"]) and bool(s_cold["ok"]) and bool(h1["in_heat_window"]) and bool(rh["in_heat_window"])
		and bool(fin_good["ok"]) and bool(fin_cold["ok"])
		and String((st1["strike"] as Dictionary)["grade"]) == "perfect"
		and String((cs1["strike"] as Dictionary)["grade"]) == "miss"
		and String((cs3["strike"] as Dictionary)["grade"]) == "graze"
		and int(gi["strikes_in_window"]) == 5 and int(ci["strikes_in_window"]) == 0 and int(gi["reheat_count"]) == 1
		and float(gi["hammer_precision_score"]) > float(ci["hammer_precision_score"]) + 0.65
		and int(gi["quality_u8"]) > int(ci["quality_u8"]) + 40
		and float(gi["hardness"]) > float(ci["hardness"])
		and int(gi["durability_hits"]) > int(ci["durability_hits"]) + 80
		and float(gi["light_damage"]) > float(ci["light_damage"])
		and int(gi["item_id"]) > RealmRng.MAX_JSON_SAFE_INT
	)
	_check("CC1", forge_mono,
		"Forging simple mode monotonic: warm/perfect (q=%d, dur=%d) > cold/miss (q=%d, dur=%d)" % [
			int(gi.get("quality_u8", 0)), int(gi.get("durability_hits", 0)),
			int(ci.get("quality_u8", 0)), int(ci.get("durability_hits", 0)),
		])

	var q_hard := {}
	for qm: String in ["air", "tallow", "oil", "water", "brine"]:
		sim.start_forge_session(2, {
			"material_id": "ferrous.steel", "base_id": "wpn.blade.arming",
			"station_id": "st.forge", "heat_source_id": "hs.charcoal",
			"quench_id": qm, "temper_id": "none", "bellows": true, "skill": 60.0, "tool_q": 0.6, "target_strikes": 3,
		}, 120)
		sim.step_forge(2, 7.5, "heat")
		sim.hammer_strike(2, 0.50)
		sim.hammer_strike(2, 0.50)
		sim.hammer_strike(2, 0.50)
		var qres := sim.quench_and_finish(2, qm, "none")
		q_hard[qm] = float((qres.get("item", {}) as Dictionary).get("hardness", 0.0))
	var quench_ok := (
		float(q_hard["air"]) < float(q_hard["tallow"])
		and float(q_hard["tallow"]) < float(q_hard["oil"])
		and float(q_hard["oil"]) < float(q_hard["water"])
		and float(q_hard["water"]) < float(q_hard["brine"])
	)
	_check("CC1", quench_ok, "Quench severity hardness ordering: air < tallow < oil < water < brine")

	var cook_spec := {
		"template_id": "dish.stew",
		"method_id": "cook.boil",
		"station_id": "st.kitchen",
		"heat_source_id": "hs.wood_fire",
		"eater_culture": "clanfolk",
		"skill": 60.0,
		"ingredients": [
			{"id": "meat.game", "share": 0.50},
			{"id": "root_veg", "share": 0.30},
			{"id": "spice.hot", "share": 0.20},
		],
	}
	sim.start_cook_session(0, cook_spec, 200)
	sim.step_cook(0, 3.0, 0.65)
	var pull_under := sim.pull_dish(0, 20.0, "crock")
	var du: Dictionary = pull_under.get("dish", {})

	sim.start_cook_session(0, cook_spec, 210)
	sim.step_cook(0, 7.0, 0.65)
	var stir_r := sim.stir_pot(0)
	sim.step_cook(0, 8.0, 0.65)
	var pull_done := sim.pull_dish(0, 20.0, "crock")
	var dd: Dictionary = pull_done.get("dish", {})

	sim.start_cook_session(0, cook_spec, 220)
	for _k in 6:
		sim.step_cook(0, 6.0, 1.0)
	var pull_burnt := sim.pull_dish(0, 20.0, "crock")
	var db: Dictionary = pull_burnt.get("dish", {})

	var done_buff_ids: Array[String] = []
	for b_v: Variant in (dd.get("buffs", []) as Array):
		done_buff_ids.append(String((b_v as Dictionary)["id"]))
	var cook_ok := (
		bool(pull_under["ok"]) and bool(pull_done["ok"]) and bool(stir_r["ok"]) and bool(pull_burnt["ok"])
		and String(du["doneness"]) == "underdone" and (du["buffs"] as Array).is_empty()
		and String(dd["doneness"]) == "done" and done_buff_ids.has("buff.fed") and done_buff_ids.has("buff.warming")
		and String(db["doneness"]) == "burnt" and bool(db["charred"]) and (db["buffs"] as Array).is_empty()
		and float(dd["nutrition"]) > float(db["nutrition"])
		and float((db["flavours"] as Dictionary)["bitter"]) > float((dd["flavours"] as Dictionary)["bitter"]) + 0.30
		and float(du["toxicity"]) > float(dd["toxicity"])
		and int(dd["quality_u8"]) > int(du["quality_u8"]) and int(dd["quality_u8"]) > int(db["quality_u8"])
	)
	_check("CC1", cook_ok,
		"Cooking simple mode timing: underdone(q=%d) < done(q=%d, buffs=%s) > burnt(q=%d, char=true)" % [
			int(du.get("quality_u8", 0)), int(dd.get("quality_u8", 0)), "+".join(done_buff_ids), int(db.get("quality_u8", 0)),
		])

	var g_perf := SimpleCraftSim.evaluate_timing_gauge(0.50)
	var g_good := SimpleCraftSim.evaluate_timing_gauge(0.61)
	var g_graze := SimpleCraftSim.evaluate_timing_gauge(0.74)
	var g_miss := SimpleCraftSim.evaluate_timing_gauge(0.92)
	_check("CC1",
		String(g_perf["grade"]) == "perfect" and String(g_good["grade"]) == "good"
		and String(g_graze["grade"]) == "graze" and String(g_miss["grade"]) == "miss"
		and float(g_perf["timing_score"]) > float(g_good["timing_score"])
		and float(g_good["timing_score"]) > float(g_graze["timing_score"])
		and float(g_graze["timing_score"]) > float(g_miss["timing_score"]),
		"Hammer timing gauge strict grade ordering: perfect > good > graze > miss")

	var neg_slot := sim.start_forge_session(-1, {"material_id": "ferrous.steel"}, 100)
	var neg_shared := sim.start_forge_session(SaveGame.SHARED_SECTION, {"material_id": "ferrous.steel"}, 100)
	var neg_mat := sim.start_forge_session(0, {"material_id": "mythril.fake"}, 100)
	var neg_nonmetal := sim.start_forge_session(0, {"material_id": "wood.oak"}, 100)
	var neg_pair := sim.start_forge_session(0, {"material_id": "ferrous.bog", "station_id": "st.forge", "heat_source_id": "hs.peat"}, 100)
	var neg_strike := sim.hammer_strike(99, 0.5)
	var neg_quench := sim.quench_and_finish(99, "oil", "straw")
	var neg_ing := sim.start_cook_session(0, {"template_id": "dish.stew", "method_id": "cook.boil", "station_id": "st.kitchen", "heat_source_id": "hs.wood_fire", "ingredients": ["fake.root"]}, 100)
	var neg_pull := sim.pull_dish(99)
	_check("CC1",
		not bool(neg_slot["ok"]) and not bool(neg_shared["ok"]) and not bool(neg_mat["ok"])
		and not bool(neg_nonmetal["ok"]) and not bool(neg_pair["ok"])
		and not bool(neg_strike["ok"]) and not bool(neg_quench["ok"]) and not bool(neg_ing["ok"]) and not bool(neg_pull["ok"]),
		"Negative controls rejected cleanly (bad/shared slot, bad material, illegal st.forge+hs.peat, inactive strike/pull)")

	var g_nan := SimpleCraftSim.evaluate_timing_gauge(NAN)
	var gp_nan := SimpleCraftSim.gauge_pos_at(NAN)
	var sp_bad := (
		bool(sim.compute_spoilage(NAN, 1.0)["ok"]) or bool(sim.compute_spoilage(0.0, 1.0)["ok"])
		or bool(sim.compute_spoilage(2.0, -1.0)["ok"]) or bool(sim.compute_spoilage(2.0, 1.0, 500.0)["ok"])
	)
	sim.start_forge_session(9, {"material_id": "ferrous.steel", "bellows": false}, 150)
	sim.step_forge(9, 7.0, "heat")
	var neg_bel := sim.step_forge(9, 2.0, "bellows")
	var neg_ov := sim.hammer_strike(9, -0.5)
	var ok_st := sim.hammer_strike(9, 0.50)
	var ok_q := sim.quench_and_finish(9)
	var dbl_q := sim.quench_and_finish(9)
	var after_st := sim.hammer_strike(9, 0.50)

	sim.start_cook_session(9, {"template_id": "dish.stew", "method_id": "cook.ferment", "station_id": "st.kitchen", "heat_source_id": "hs.wood_fire"}, 160)
	var tiny_sh := sim.add_cook_ingredient(9, "root_veg", 0.00001)
	var ferm_add := sim.add_cook_ingredient(9, "meat.game", 1.0)
	var ferm_sess := sim.get_cook_session(9)
	var bad_amb := sim.pull_dish(9, 500.0, "open")
	var ok_pull := sim.pull_dish(9, 20.0, "open")
	var dbl_pull := sim.pull_dish(9, 20.0, "open")
	_check("CC1",
		not is_nan(float(g_nan["timing_score"])) and not is_nan(gp_nan) and not sp_bad
		and not bool(neg_bel["ok"]) and not bool(neg_ov["ok"]) and bool(ok_st["ok"]) and bool(ok_q["ok"])
		and not bool(dbl_q["ok"]) and not bool(after_st["ok"])
		and not bool(tiny_sh["ok"]) and bool(ferm_add["ok"])
		and float(ferm_sess["cook_lo_c"]) <= float(ferm_sess["cook_hi_c"])
		and not bool(bad_amb["ok"]) and bool(ok_pull["ok"]) and not bool(dbl_pull["ok"]),
		"Crafting hardening regressions passed (NaN gauge/spoilage, bellows=false, double-quench/pull, tiny share, non-inverted window)")

	_metrics["cc1"] = {
		"forge_warm_q": int(gi["quality_u8"]),
		"forge_cold_q": int(ci["quality_u8"]),
		"cook_done_q": int(dd["quality_u8"]),
		"cook_burnt_q": int(db["quality_u8"]),
	}


# ==============================================================================
# Gate CC2: Court Trials System Proof (+ Negative Controls)
# ==============================================================================
func _gate_cc2_court_trials(data: CcData) -> void:
	print("-- Gate CC2: Court Trials Proof (Witnesses, Patron, Honest vs Greedy Bribe) --")
	var tsim := TrialSim.new(data, 7702)
	for s in 9:
		tsim.ensure_slot(s, 500, 10)

	var honest_judge := {"judge_id": 101, "name": "Magistrate Aldwin", "culture_id": "hearthfolk", "honest": 80, "cruel": 25, "greedy": -40, "lawful": 70}
	var greedy_judge := {"judge_id": 102, "name": "Magistrate Vane", "culture_id": "imperial", "honest": -55, "cruel": 10, "greedy": 85, "lawful": -20}

	tsim.record_crime(0, {"deed_kind": "Theft", "faction_id": "harrow_watch", "hops": 0, "confidence": 240, "traced": true, "bounty_delta": 140, "witness_ids": [201, 202], "tick": 500})
	var bt0 := tsim.begin_trial(0, "harrow_watch", honest_judge, [
		{"witness_id": 201, "name": "Watchman Hal", "hops": 0, "confidence": 240, "credibility": 1.0},
		{"witness_id": 202, "name": "Baker Maren", "hops": 0, "confidence": 220, "credibility": 1.0},
	], [{"item_id": "stolen_silver_cup", "label": "Stolen Silver Cup", "weight": 12.0}], "arrested", 510)
	var rv0 := tsim.resolve_trial(0)
	var d0: Dictionary = rv0.get("docket", {})
	_check("CC2", bool(bt0["ok"]) and bool(rv0["ok"]) and String(d0["verdict"]) == "gaol_sentence" and int(d0["gaol_days"]) >= 3 and int(d0["post_bounty_cp"]) == 0 and not bool(d0["post_wanted"]),
		"Strong hops=0 eyewitnesses + evidence convict cleanly to gaol_sentence (%d days)" % int(d0.get("gaol_days", 0)))

	tsim.record_crime(5, {"deed_kind": "Theft", "faction_id": "harrow_watch", "hops": 0, "confidence": 200, "traced": true, "bounty_delta": 80, "tick": 512})
	tsim.begin_trial(5, "harrow_watch", honest_judge, [{"witness_id": 205, "hops": 0, "confidence": 200}], [], "surrender", 513)
	tsim.submit_defense(5, "argue_alibi", {"speech": 60.0, "wits": 60.0, "corroborated": false})
	tsim.submit_defense(5, "plead_guilty", {})
	var d5: Dictionary = tsim.resolve_trial(5).get("docket", {})

	tsim.record_crime(6, {"deed_kind": "Arson", "faction_id": "harrow_watch", "hops": 0, "confidence": 250, "traced": true, "bounty_delta": 300, "tick": 514})
	tsim.begin_trial(6, "harrow_watch", honest_judge, [
		{"witness_id": 206, "hops": 0, "confidence": 250, "credibility": 1.2},
		{"witness_id": 207, "hops": 0, "confidence": 240, "credibility": 1.1},
	], [{"item_id": "oil_torch", "label": "Pitch Torch", "weight": 20.0}], "arrested", 515)
	var d6: Dictionary = tsim.resolve_trial(6).get("docket", {})

	tsim.record_crime(7, {"deed_kind": "Assault", "faction_id": "harrow_watch", "hops": 0, "confidence": 210, "traced": true, "bounty_delta": 90, "tick": 516})
	tsim.begin_trial(7, "harrow_watch", honest_judge, [{"witness_id": 208, "hops": 0, "confidence": 210}], [], "surrender", 517)
	var ord7 := tsim.submit_defense(7, "demand_ordeal", {"might": 95, "vigor": 95, "pious": 80})
	var d7: Dictionary = tsim.resolve_trial(7).get("docket", {})

	tsim.record_crime(8, {"deed_kind": "Theft", "faction_id": "harrow_watch", "hops": 0, "confidence": 225, "traced": true, "bounty_delta": 100, "tick": 518})
	tsim.begin_trial(8, "harrow_watch", honest_judge, [{"witness_id": 209, "hops": 0, "confidence": 225}], [{"item_id": "stolen_boots", "label": "Stolen Boots", "weight": 8.0}], "arrested", 519)
	var d8: Dictionary = tsim.resolve_trial(8).get("docket", {})
	_check("CC2",
		String(d5["verdict"]) == "fined" and String(d8["verdict"]) == "stocks_pillory"
		and String(d6["verdict"]) == "exiled_outlaw" and bool(d6["post_wanted"])
		and bool(ord7["ok"]) and String(d7["verdict"]) == "acquitted",
		"All 5 verdicts & 6 defense verbs verified: fined, stocks_pillory, gaol_sentence, exiled_outlaw, acquitted")

	tsim.record_crime(1, {"deed_kind": "Theft", "faction_id": "harrow_watch", "hops": 1, "confidence": 140, "traced": true, "bounty_delta": 90, "witness_ids": [301], "tick": 520})
	tsim.begin_trial(1, "harrow_watch", honest_judge, [
		{"witness_id": 301, "name": "Tavern Gossip", "hops": 1, "confidence": 140, "distortion": 55, "credibility": 0.8},
	], [{"item_id": "muddy_cloak", "label": "Muddy Cloak", "weight": 8.0}], "surrender", 525)
	var ch1 := tsim.submit_defense(1, "challenge_witness", {"witness_id": 301, "speech": 65.0})
	var pat1 := tsim.submit_defense(1, "invoke_faction_patron", {"patron_faction": "merchant_guild", "patron_standing": 75, "patron_rank": 3, "influence": 0.9})
	var d1: Dictionary = tsim.resolve_trial(1).get("docket", {})
	_check("CC2", bool(ch1["ok"]) and bool(ch1["succeeded"]) and bool(pat1["ok"]) and bool(pat1["succeeded"]) and String(d1["verdict"]) == "acquitted" and int(d1["post_bounty_cp"]) == 0,
		"Discredited hearsay (hops=1) + faction patron acquits cleanly")

	tsim.record_crime(2, {"deed_kind": "Theft", "faction_id": "harrow_watch", "hops": 0, "confidence": 220, "traced": true, "bounty_delta": 100, "witness_ids": [401], "tick": 530})
	tsim.begin_trial(2, "harrow_watch", honest_judge, [
		{"witness_id": 401, "name": "Stallkeeper", "hops": 0, "confidence": 220, "credibility": 1.0},
	], [{"item_id": "marked_coin", "label": "Marked Purse", "weight": 10.0}], "surrender", 535)
	var br_hon := tsim.submit_defense(2, "bribe_magistrate", {"coin_offered": 120})
	var dh: Dictionary = tsim.resolve_trial(2).get("docket", {})

	tsim.record_crime(3, {"deed_kind": "Theft", "faction_id": "harrow_watch", "hops": 0, "confidence": 220, "traced": true, "bounty_delta": 100, "witness_ids": [401], "tick": 530})
	tsim.begin_trial(3, "harrow_watch", greedy_judge, [
		{"witness_id": 401, "name": "Stallkeeper", "hops": 0, "confidence": 220, "credibility": 1.0},
	], [{"item_id": "marked_coin", "label": "Marked Purse", "weight": 10.0}], "surrender", 535)
	var br_grd := tsim.submit_defense(3, "bribe_magistrate", {"coin_offered": 120})
	var dg: Dictionary = tsim.resolve_trial(3).get("docket", {})
	_check("CC2",
		bool(br_hon["ok"]) and not bool(br_hon["succeeded"]) and bool(br_hon["bribery_charge"]) and bool(dh["bribery_charge"])
		and bool(br_grd["ok"]) and bool(br_grd["succeeded"]) and bool(br_grd["bribe_accepted"]) and String(dg["verdict"]) == "acquitted"
		and float(dh["final_score"]) > float(dg["final_score"]) + 45.0,
		"Bribe divergence: Honest judge BACKFIRED (bribery_charge) vs Greedy judge ACCEPTED (acquitted)")

	var neg_clean := tsim.begin_trial(4, "harrow_watch", honest_judge, [], [], "surrender", 540)
	var neg_verb := tsim.submit_defense(4, "bribe_magistrate", {"coin_offered": 50})
	var neg_bad_judge := tsim.begin_trial(4, "harrow_watch", {"judge_id": 1, "honest": 999}, [], [], "arrested", 540)
	_check("CC2", not bool(neg_clean["ok"]) and String(neg_clean["error"]) == "no_active_charges" and not bool(neg_verb["ok"]) and not bool(neg_bad_judge["ok"]),
		"Negative controls: clean zero-bounty slot, inactive defense & invalid judge trait rejected")

	var t_reg := TrialSim.new(data, 7799)
	var th_pre := t_reg.state_hash()
	var bad_wids := t_reg.record_crime(77, {"deed_kind": "Theft", "witness_ids": "not_array"})
	var bad_empty := t_reg.record_crime(77, {"deed_kind": "", "faction_id": "", "bounty_delta": 50})
	t_reg.ensure_slot(0, 500, 10)
	t_reg.record_crime(0, {"deed_kind": "Theft", "faction_id": "town_A", "hops": 0, "confidence": 220, "bounty_delta": 100, "tick": 1})
	var bad_ov := t_reg.record_crime(0, {"deed_kind": "Theft", "faction_id": "town_A", "bounty_delta": RealmRng.INT64_MAX})
	t_reg.record_crime(0, {"deed_kind": "Theft", "faction_id": "town_B", "hops": 0, "confidence": 220, "bounty_delta": 120, "tick": 2})
	var bad_cul := t_reg.begin_trial(0, "town_A", {"judge_id": 1, "name": "J", "culture_id": "mars_fake"}, [], [], "arrested", 3)
	var bad_wit := t_reg.begin_trial(0, "town_A", honest_judge, [{"witness_id": -2, "hops": -1, "confidence": 999, "credibility": -1.0}], [], "arrested", 3)
	var bad_cross := t_reg.begin_trial(0, "town_C", honest_judge, [], [], "surrender", 3)
	var ok_a := t_reg.begin_trial(0, "town_A", honest_judge, [{"witness_id": 10, "hops": 0, "confidence": 220}], [], "surrender", 4)
	var al1 := t_reg.submit_defense(0, "argue_alibi", {"speech": 70.0, "wits": 70.0, "corroborated": true})
	var al2 := t_reg.submit_defense(0, "argue_alibi", {"speech": 70.0, "wits": 70.0, "corroborated": true})
	var ch_w1 := t_reg.submit_defense(0, "challenge_witness", {"witness_id": 10, "speech": 70.0})
	var ch_w2 := t_reg.submit_defense(0, "challenge_witness", {"witness_id": 10, "speech": 70.0})
	var pat_oob := t_reg.submit_defense(0, "invoke_faction_patron", {"patron_standing": 9999, "patron_rank": 99, "influence": 5.0})
	var rv_a := t_reg.resolve_trial(0)
	var rv_a2 := t_reg.resolve_trial(0)
	var st_a := t_reg.get_slot_status(0)
	var zero_mut := (not bool(bad_wids["ok"])) and (not bool(bad_empty["ok"])) and (th_pre != "")
	_check("CC2",
		zero_mut and not bool(bad_ov["ok"])
		and not bool(bad_cul["ok"]) and not bool(bad_wit["ok"]) and not bool(bad_cross["ok"])
		and bool(ok_a["ok"]) and bool(al1["ok"]) and not bool(al2["ok"])
		and bool(ch_w1["ok"]) and not bool(ch_w2["ok"]) and not bool(pat_oob["ok"])
		and bool(rv_a["ok"]) and not bool(rv_a2["ok"])
		and int(st_a["bounty_cp"]) == 120 and bool(st_a["wanted"]),
		"Trial hardening regressions passed (overflow/spam/double-verdict guards + cross-jurisdiction bounty preserved)")

	_metrics["cc2"] = {
		"convict": String(d0["verdict"]),
		"patron": String(d1["verdict"]),
		"honest_bribe": String(dh["verdict"]),
		"greedy_bribe": String(dg["verdict"]),
	}


# ==============================================================================
# Gate CC3: Disguise & Identity Recognition Proof
# ==============================================================================
func _gate_cc3_disguise_and_recognition() -> void:
	print("-- Gate CC3: Disguise & Identity Recognition Proof --")
	var dsim := DisguiseSim.new(7703)
	dsim.ensure_slot(0)
	dsim.set_wanted_profile(0, true, 180, 0.60, 0, [509])

	var ordinary_guard := {
		"npc_id": 501, "role": "guard", "faction": "town_watch", "rank": 1,
		"distance_m": 8.0, "familiarity": 0.05, "is_eyewitness": false, "spoke_to_npc": false, "light_level": 0.85,
	}
	var eyewitness_npc := {
		"npc_id": 509, "role": "merchant", "faction": "merchant_guild", "rank": 0,
		"distance_m": 2.0, "familiarity": 0.80, "is_eyewitness": true, "spoke_to_npc": false, "light_level": 0.85,
	}

	var r_naked := dsim.evaluate_recognition(0, ordinary_guard, 100)
	var cn: Dictionary = r_naked.get("check", {})
	_check("CC3", bool(r_naked["ok"]) and bool(cn["recognized"]) and String(cn["reason"]) == "no_disguise",
		"Unmasked wanted Slot 0 spotted immediately by ordinary guard (score=%.3f)" % float(cn.get("recognition_score", 0.0)))

	var eq_r := dsim.equip_disguise(0, {
		"garb_faction": "town_watch", "garb_culture": "hearthfolk", "garb_role": "guard",
		"hood_mask_cover": 0.55, "badge_kind": "stolen", "badge_quality": 0.85,
		"integrity": 0.95, "voice_accent_match": 0.90, "soot_or_marks": 0.0,
	})
	var townsfolk_npc := {
		"npc_id": 502, "role": "townsfolk", "faction": "hearthfolk", "rank": 0,
		"distance_m": 7.0, "familiarity": 0.0, "is_eyewitness": false, "spoke_to_npc": false, "light_level": 0.85,
	}
	var r_town := dsim.evaluate_recognition(0, townsfolk_npc, 108)
	var r_clean := dsim.evaluate_recognition(0, ordinary_guard, 110)
	var ctwn: Dictionary = r_town.get("check", {})
	var cc: Dictionary = r_clean.get("check", {})
	_check("CC3", bool(eq_r["ok"]) and bool(r_town["ok"]) and not bool(ctwn["recognized"]) and bool(r_clean["ok"]) and not bool(cc["recognized"]) and not bool(cc["disguise_blown"]),
		"Clean disguise passes townsfolk (%.3f) & ordinary guard (%.3f)" % [float(ctwn["recognition_score"]), float(cc["recognition_score"])])

	var r_eye := dsim.evaluate_recognition(0, eyewitness_npc, 120)
	var ce: Dictionary = r_eye.get("check", {})
	_check("CC3", bool(r_eye["ok"]) and bool(ce["recognized"]) and bool(ce["disguise_blown"]) and bool(ce["wanted_active"]) and String(ce["reason"]) == "eyewitness_pierced",
		"Close-up eyewitness pierces disguise & restores wanted (score=%.3f)" % float(ce["recognition_score"]))

	dsim.equip_disguise(0, {
		"garb_faction": "town_watch", "garb_culture": "hearthfolk", "garb_role": "guard",
		"hood_mask_cover": 0.55, "badge_kind": "stolen", "badge_quality": 0.85,
		"integrity": 0.95, "voice_accent_match": 0.90, "soot_or_marks": 0.0,
	})
	dsim.damage_disguise(0, 0.77)
	var close_guard := ordinary_guard.duplicate(true)
	close_guard["distance_m"] = 3.0
	var r_torn := dsim.evaluate_recognition(0, close_guard, 130)
	var ct: Dictionary = r_torn.get("check", {})
	_check("CC3", bool(r_torn["ok"]) and bool(ct["recognized"]) and bool(ct["disguise_blown"]) and String(ct["reason"]) == "torn_disguise",
		"Torn disguise (integrity=%.2f) pierced by guard (score=%.3f)" % [float(ct["disguise_integrity"]), float(ct["recognition_score"])])

	var d_reg := DisguiseSim.new(7798)
	var dh_pre := d_reg.state_hash()
	var df1 := d_reg.damage_disguise(55, 0.2)
	var df2 := d_reg.clear_disguise(55)
	var df3 := d_reg.set_wanted_profile(55, true, 100, -0.5)
	var df4 := d_reg.set_wanted_profile(55, true, 100, 5.0)
	var df5 := d_reg.equip_disguise(55, {"garb_faction": "", "garb_role": "", "integrity": 0.8})
	var df6 := d_reg.evaluate_recognition(55, {"npc_id": 1, "distance_m": -2.0}, 10)
	var df_bad_b := d_reg.equip_disguise(0, {"badge_kind": "magic_pass", "integrity": 0.9})
	var df_nan := d_reg.equip_disguise(0, {"integrity": NAN})
	var d_zero_mut := (d_reg.state_hash() == dh_pre)
	_check("CC3",
		not bool(df1["ok"]) and not bool(df2["ok"]) and not bool(df3["ok"]) and not bool(df4["ok"])
		and not bool(df5["ok"]) and not bool(df6["ok"]) and not bool(df_bad_b["ok"]) and not bool(df_nan["ok"]) and d_zero_mut,
		"Disguise negative controls & zero mutate-on-fail regressions passed")

	_metrics["cc3"] = {
		"naked": float(cn["recognition_score"]),
		"clean": float(cc["recognition_score"]),
		"eyewitness": float(ce["recognition_score"]),
		"torn": float(ct["recognition_score"]),
	}


# ==============================================================================
# Gate CC4: Crime Organisations & The Fence Proof
# ==============================================================================
func _gate_cc4_crime_organisations_and_fence() -> void:
	print("-- Gate CC4: Crime Organisations & The Fence Proof --")
	var usim := UnderworldSim.new(7704)
	usim.ensure_slot(0, 250)
	usim.ensure_slot(1, 250)

	usim.register_item(0, {
		"item_id": "heirloom_chalice_01", "name": "Alder Silver Chalice",
		"base_value_cp": 200, "stolen": true, "stolen_from": "Lord Alder", "notoriety": 0.40,
		"history": ["stolen:Lord Alder"],
	})
	usim.register_item(0, {
		"item_id": "heirloom_signet_02", "name": "Gilded Signet Ring",
		"base_value_cp": 180, "stolen": true, "stolen_from": "Countess Mora", "notoriety": 0.50,
		"history": ["stolen:Countess Mora"],
	})

	var rej := usim.sell_to_legal_merchant(0, "heirloom_chalice_01", "merchant_alric", 100)
	_check("CC4", not bool(rej["ok"]) and String(rej["error"]) == "stolen_goods_rejected" and not usim.get_item(0, "heirloom_chalice_01").is_empty(),
		"Legal merchant strictly rejected stolen heirloom")

	usim.set_standing(0, "thieves_guild", 10)
	usim.set_syndicate_heat("thieves_guild", 0.15)
	var q_low_st := usim.quote_fence(0, "thieves_guild", "heirloom_chalice_01")
	usim.set_standing(0, "thieves_guild", 70)
	var q_high_st := usim.quote_fence(0, "thieves_guild", "heirloom_chalice_01")
	usim.set_syndicate_heat("thieves_guild", 0.65)
	var q_high_heat := usim.quote_fence(0, "thieves_guild", "heirloom_chalice_01")
	usim.set_syndicate_heat("thieves_guild", 0.20)
	var fence_sale := usim.sell_to_fence(0, "thieves_guild", "heirloom_chalice_01", 110)
	_check("CC4",
		int(q_high_st["buy_payout_cp"]) > int(q_low_st["buy_payout_cp"])
		and int(q_high_st["buy_payout_cp"]) > int(q_high_heat["buy_payout_cp"])
		and bool(fence_sale["ok"]) and int(fence_sale["payout_cp"]) > 0 and usim.get_item(0, "heirloom_chalice_01").is_empty(),
		"Fence payout scaling & purchase verified (%d < %d > %d; sold for %d cp)" % [
			int(q_low_st["buy_payout_cp"]), int(q_high_st["buy_payout_cp"]), int(q_high_heat["buy_payout_cp"]), int(fence_sale["payout_cp"]),
		])

	var l_start := usim.start_launder_item(0, "thieves_guild", "heirloom_signet_02", 120)
	var l_early := usim.collect_laundered_item(0, "thieves_guild", "heirloom_signet_02", 140)
	var l_done := usim.collect_laundered_item(0, "thieves_guild", "heirloom_signet_02", 190)
	var li: Dictionary = l_done.get("item", {})
	var ph: Dictionary = li.get("provenance_hidden", {})
	var legal_after := usim.sell_to_legal_merchant(0, "heirloom_signet_02", "merchant_alric", 200)
	_check("CC4",
		bool(l_start["ok"]) and not bool(l_early["ok"]) and String(l_early["error"]) == "launder_in_progress"
		and bool(l_done["ok"]) and not bool(li["stolen"]) and bool(li["laundered"])
		and String(ph.get("original_stolen_from", "")) == "Countess Mora" and bool(ph.get("stamp_removed", false))
		and bool(legal_after["ok"]) and int(legal_after["payout_cp"]) > int(l_start["fee_cp"]),
		"Fence laundering removes stamp after cooldown, preserves hidden provenance, and passes legal merchant (+%d cp)" % int(legal_after["payout_cp"]))

	usim.register_item(0, {"item_id": "hot_gem_03", "name": "Hot Ruby", "base_value_cp": 150, "stolen": true})
	usim.set_syndicate_heat("thieves_guild", 0.90)
	var neg_lock := usim.sell_to_fence(0, "thieves_guild", "hot_gem_03", 210)
	var neg_lock_launder := usim.start_launder_item(0, "thieves_guild", "hot_gem_03", 210)
	usim.set_syndicate_heat("thieves_guild", 0.20)
	var neg_unowned := usim.sell_to_fence(1, "thieves_guild", "hot_gem_03", 215)
	_check("CC4",
		not bool(neg_lock["ok"]) and String(neg_lock["error"]) == "fence_lockdown_high_heat"
		and not bool(neg_lock_launder["ok"]) and String(neg_lock_launder["error"]) == "fence_lockdown_high_heat"
		and not bool(neg_unowned["ok"]) and String(neg_unowned["error"]) == "item_not_owned",
		"Underworld negative controls: lockdown heat (>=0.85) & unowned item rejected")

	var u_reg := UnderworldSim.new(7797)
	var uh_pre := u_reg.state_hash()
	var u_bad_tk := u_reg.register_item(88, {"item_id": "x", "base_value_cp": 100, "stolen_tick": {}})
	var u_zero_mut := (u_reg.state_hash() == uh_pre)
	u_reg.ensure_slot(0, 500)
	u_reg.ensure_slot(1, 500)
	u_reg.advance_ticks(100)
	var u_tk_ov := u_reg.advance_ticks(RealmRng.INT64_MAX - 50)
	u_reg.register_item(0, {"item_id": "ring_x", "name": "Ring X", "base_value_cp": 100, "stolen": true})
	var u_neg_t := u_reg.start_launder_item(0, "thieves_guild", "ring_x", -500)
	var u_l_ok := u_reg.start_launder_item(0, "thieves_guild", "ring_x", 10)
	var u_dup_q := u_reg.register_item(0, {"item_id": "ring_x", "name": "Dup", "base_value_cp": 50, "stolen": false})
	var u_col_s1 := u_reg.collect_laundered_item(1, "thieves_guild", "ring_x", 100)
	var u_col_ok := u_reg.collect_laundered_item(0, "thieves_guild", "ring_x", 100)
	var u_col_dup := u_reg.collect_laundered_item(0, "thieves_guild", "ring_x", 110)
	var u_relaund := u_reg.start_launder_item(0, "thieves_guild", "ring_x", 120)
	var u_f_ok := u_reg.sell_to_fence(0, "thieves_guild", "ring_x", 130)
	var u_f_dup := u_reg.sell_to_fence(0, "thieves_guild", "ring_x", 140)
	_check("CC4",
		not bool(u_bad_tk["ok"]) and u_zero_mut and not bool(u_tk_ov["ok"]) and u_reg.current_tick == 100
		and not bool(u_neg_t["ok"]) and bool(u_l_ok["ok"]) and not bool(u_dup_q["ok"])
		and not bool(u_col_s1["ok"]) and bool(u_col_ok["ok"]) and not bool(u_col_dup["ok"])
		and not bool(u_relaund["ok"]) and bool(u_f_ok["ok"]) and not bool(u_f_dup["ok"]),
		"Underworld hardening regressions passed (zero mutate-on-fail, neg-tick, launder-queue collision, overflow guards)")

	_metrics["cc4"] = {
		"fence_payout": int(fence_sale["payout_cp"]),
		"legal_post_launder": int(legal_after["payout_cp"]),
	}


# ==============================================================================
# Gate CC5: 2-Player Isolation & Static Lint
# ==============================================================================
func _gate_cc5_multiplayer_isolation_and_lint(data: CcData) -> void:
	print("-- Gate CC5: 2-Player Slot Isolation & Static Lint --")
	var sess := CcSession.new(data, 7705)
	sess.join_slot(0, "Aric Fenborn", 400, "fenfolk")
	sess.join_slot(1, "Bera Ironhand", 400, "hearthfolk")
	var s1_hash_before := sess.slot_hash(1)
	var s1_craft_before := sess.craft.slot_hash(1)

	sess.craft.start_forge_session(0, {"material_id": "ferrous.bloom", "base_id": "wpn.blade.arming", "station_id": "st.forge", "heat_source_id": "hs.charcoal", "quench_id": "water", "temper_id": "blue", "target_strikes": 3}, 10)
	sess.craft.step_forge(0, 7.0, "heat")
	sess.craft.hammer_strike(0, 0.50)
	sess.craft.hammer_strike(0, 0.49)
	sess.craft.hammer_strike(0, 0.51)
	sess.craft.quench_and_finish(0)

	sess.craft.start_cook_session(0, {"template_id": "dish.roast", "method_id": "cook.roast", "station_id": "st.hearth", "heat_source_id": "hs.wood_fire", "ingredients": [{"id": "meat.game", "share": 0.75}, {"id": "salt", "share": 0.25}]}, 20)
	sess.craft.step_cook(0, 14.0, 0.65)
	sess.craft.stir_pot(0)
	sess.craft.pull_dish(0)

	sess.trials.record_crime(0, {"deed_kind": "Theft", "faction_id": "harrow_watch", "hops": 0, "confidence": 230, "bounty_delta": 120, "tick": 30})
	sess.trials.begin_trial(0, "harrow_watch", {"judge_id": 1, "name": "Judge Odo", "culture_id": "hearthfolk", "honest": 50, "cruel": 20, "greedy": 0, "lawful": 60}, [{"witness_id": 11, "hops": 0, "confidence": 230}], [], "surrender", 35)
	sess.trials.submit_defense(0, "plead_guilty", {})
	sess.trials.resolve_trial(0)

	sess.disguise.set_wanted_profile(0, true, 90, 0.4, 0, [])
	sess.disguise.equip_disguise(0, {"garb_faction": "merchant_guild", "garb_role": "merchant", "hood_mask_cover": 0.5, "integrity": 0.9})
	sess.disguise.evaluate_recognition(0, {"npc_id": 21, "role": "guard", "faction": "town_watch", "rank": 1, "distance_m": 8.0}, 40)

	sess.underworld.register_item(0, {"item_id": "loot_0", "name": "Stolen Brooch", "base_value_cp": 140, "stolen": true})
	sess.underworld.sell_to_fence(0, "thieves_guild", "loot_0", 45)
	var ac0 := sess.underworld.accept_contract(0, "thieves_guild", "Lift Toll Keys", 80, 15)
	sess.underworld.complete_contract(0, int((ac0["contract"] as Dictionary)["contract_id"]))

	var s1_hash_after := sess.slot_hash(1)
	var s1_craft_after := sess.craft.slot_hash(1)
	var s0_hash_mid := sess.slot_hash(0)

	sess.craft.start_forge_session(1, {"material_id": "cuprous.bronze", "base_id": "wpn.blade.arming", "station_id": "st.forge", "heat_source_id": "hs.wood_fire", "quench_id": "oil", "temper_id": "none", "target_strikes": 2}, 50)
	sess.craft.step_forge(1, 5.5, "heat")
	sess.craft.hammer_strike(1, 0.50)
	sess.craft.hammer_strike(1, 0.50)
	sess.craft.quench_and_finish(1)
	sess.disguise.equip_disguise(1, {"garb_faction": "clergy", "garb_role": "pilgrim", "hood_mask_cover": 0.7, "integrity": 0.95})
	sess.underworld.register_item(1, {"item_id": "smug_1", "name": "Smuggled Silk", "base_value_cp": 160, "stolen": true})
	sess.underworld.sell_to_fence(1, "smugglers_ring", "smug_1", 55)
	var s0_hash_after := sess.slot_hash(0)
	var dup_join := sess.join_slot(0, "Duplicate", 100)
	_check("CC5",
		s1_hash_before == s1_hash_after and s1_craft_before == s1_craft_after
		and s0_hash_mid == s0_hash_after and not bool(dup_join["ok"]),
		"Bidirectional 2-player isolation exact (Slot 1 untouched during Slot 0 ops & vice versa)")

	var bad_cul_join := sess.join_slot(2, "Invalid", 100, "martian_invalid")
	var s0_pre_leave := sess.slot_hash(0)
	var lv1 := sess.leave_slot(1)
	var lv1_dup := sess.leave_slot(1)
	var s0_post_leave := sess.slot_hash(0)
	_check("CC5",
		not bool(bad_cul_join["ok"]) and bool(lv1["ok"]) and not bool(lv1_dup["ok"])
		and not sess.is_slot_active(1) and sess.is_slot_active(0) and s0_pre_leave == s0_post_leave,
		"Departed slot & unknown culture validation verified")

	var crime_root := ProjectSettings.globalize_path("res://crime")
	var forbidden_patterns := [
		[r'\bglobal_player\b', "global_player"],
		[r'\bthe_player\b', "the_player"],
		[r'\bcurrent_player\b', "current_player"],
		[r'\bactive_player\b', "active_player"],
		[r'\bPlayerSingleton\b', "PlayerSingleton"],
		[r'\bget_player\s*\(', "get_player()"],
		[r'\bPLAYER_INSTANCE\b', "PLAYER_INSTANCE"],
		[r'\brandf\s*\(', "randf()"],
		[r'\brandi\s*\(', "randi()"],
		[r'\brandfn\s*\(', "randfn()"],
		[r'\brandf_range\s*\(', "randf_range()"],
		[r'\brandi_range\s*\(', "randi_range()"],
		[r'\brandomize\s*\(', "randomize()"],
		[r'\bRandomNumberGenerator\b', "RandomNumberGenerator"],
		[r'\bvar_to_bytes\b', "var_to_bytes"],
		[r'\bstore_var\b', "store_var"],
		[r'\bcc_rng\.gd\b', "forked cc_rng.gd"],
		[r'\bprogression_rng\.gd\b', "forked progression_rng.gd"],
		[r'\bM7DataRoot\b', "forked M7DataRoot"],
	]
	var hits := _lint_tree(crime_root, forbidden_patterns)
	_check("CC5", hits.is_empty(),
		"Static lint across game/crime/**: %d hits (0 singletons, 0 raw RNG, 0 binary blob calls, 0 forked core helpers)" % hits.size())

	_metrics["cc5"] = {
		"slot0_hash": s0_hash_after,
		"slot1_hash": s1_hash_after,
		"lint_hits": hits.size(),
	}


# ==============================================================================
# Gate CC6: Lossless $i64 JSON Save/Load & Adversarial Hardening
# ==============================================================================
func _gate_cc6_save_load_and_hardening(data: CcData) -> void:
	print("-- Gate CC6: Lossless $i64 JSON Save/Load & Adversarial Hardening --")
	var sess := CcSession.new(data, 0x7fedcba987654321)
	sess.join_slot(0, "Aric Fenborn", 450, "fenfolk", 72057594037927937)
	sess.join_slot(1, "Bera Ironhand", 350, "hearthfolk", 72057594037927938)
	sess.current_tick = 0x70123456789abc00
	sess.underworld.current_tick = 0x70123456789abc00

	sess.craft.start_forge_session(0, {"material_id": "ferrous.steel", "base_id": "wpn.blade.long", "station_id": "st.forge", "heat_source_id": "hs.charcoal", "quench_id": "brine", "temper_id": "blue", "target_strikes": 4}, sess.current_tick)
	sess.craft.step_forge(0, 7.5, "heat")
	sess.craft.hammer_strike(0, 0.50)
	sess.craft.hammer_strike(0, 0.49)
	sess.craft.hammer_strike(0, 0.52)
	sess.craft.hammer_strike(0, 0.50)
	var forged_r := sess.craft.quench_and_finish(0)
	var forged_item_id := int((forged_r["item"] as Dictionary)["item_id"])
	var forged_craft_key := int((forged_r["item"] as Dictionary)["craft_key"])

	sess.craft.start_forge_session(1, {"material_id": "ferrous.bog", "base_id": "wpn.blade.arming", "station_id": "st.bloomery", "heat_source_id": "hs.peat", "quench_id": "oil", "temper_id": "straw", "target_strikes": 3}, sess.current_tick + 5)
	sess.craft.step_forge(1, 6.0, "heat")
	sess.craft.hammer_strike(1, 0.48)

	sess.craft.start_cook_session(0, {"template_id": "dish.stew", "method_id": "cook.boil", "station_id": "st.kitchen", "heat_source_id": "hs.wood_fire", "eater_culture": "fenfolk", "ingredients": [{"id": "fish.fatty", "share": 0.6}, {"id": "root_veg", "share": 0.4}]}, sess.current_tick + 10)
	sess.craft.step_cook(0, 14.0, 0.65)
	sess.craft.stir_pot(0)
	sess.craft.pull_dish(0)

	sess.trials.record_crime(0, {"deed_kind": "Theft", "faction_id": "harrow_watch", "hops": 0, "confidence": 230, "bounty_delta": 110, "tick": sess.current_tick + 15})
	sess.trials.begin_trial(0, "harrow_watch", {"judge_id": 72057594037928007, "name": "Magistrate Ren", "culture_id": "hearthfolk", "honest": 70, "cruel": 15, "greedy": -20, "lawful": 65}, [{"witness_id": 72057594037928088, "hops": 1, "confidence": 130, "distortion": 50}], [], "surrender", sess.current_tick + 20)
	sess.trials.submit_defense(0, "challenge_witness", {"witness_id": 72057594037928088, "speech": 70.0})
	sess.trials.resolve_trial(0)

	sess.disguise.set_wanted_profile(0, true, 120, 0.50, 0, [72057594037928509])
	sess.disguise.equip_disguise(0, {"garb_faction": "town_watch", "garb_role": "guard", "hood_mask_cover": 0.55, "badge_kind": "stolen", "badge_quality": 0.85, "integrity": 0.95})
	sess.disguise.evaluate_recognition(0, {"npc_id": 72057594037928501, "role": "guard", "faction": "town_watch", "rank": 1, "distance_m": 8.0}, sess.current_tick + 25)

	sess.underworld.register_item(0, {"item_id": "relic_01", "name": "Stolen Relic", "base_value_cp": 220, "stolen": true, "stolen_from": "Abbot Hal"})
	sess.underworld.start_launder_item(0, "thieves_guild", "relic_01", sess.current_tick + 30)

	var h_before := sess.state_hash()
	var s0_before := sess.slot_hash(0)
	var s1_before := sess.slot_hash(1)
	var raw_json := sess.save_json()
	var no_legacy_hex := (raw_json.find("_hex\"") == -1) and (raw_json.find("\"$i64\"") != -1)

	var reload_r := CcSession.load_json(data, raw_json)
	var rel: CcSession = reload_r.get("session", null)
	var rel_forged: Dictionary = ((rel.craft.completed_forges_by_slot[0] as Array)[0] as Dictionary) if rel != null else {}
	var rt_ok := (
		no_legacy_hex and bool(reload_r["ok"]) and rel != null
		and rel.world_seed == sess.world_seed and rel.current_tick == sess.current_tick
		and typeof(rel_forged.get("item_id")) == TYPE_INT and int(rel_forged.get("item_id", 0)) == forged_item_id
		and typeof(rel_forged.get("craft_key")) == TYPE_INT and int(rel_forged.get("craft_key", 0)) == forged_craft_key
		and rel.state_hash() == h_before and rel.slot_hash(0) == s0_before and rel.slot_hash(1) == s1_before
	)
	_check("CC6", rt_ok,
		"Lossless $i64 JSON save/load bit-identical (0 legacy *_hex keys; >2^53 seed/tick/item_id/craft_key exact TYPE_INT)")

	for s_obj: CcSession in [sess, rel]:
		s_obj.craft.hammer_strike(1, 0.50)
		s_obj.craft.hammer_strike(1, 0.50)
		s_obj.craft.quench_and_finish(1)
		s_obj.underworld.collect_laundered_item(0, "thieves_guild", "relic_01", sess.current_tick + 100)
		s_obj.underworld.sell_to_legal_merchant(0, "relic_01", "merchant_alric", sess.current_tick + 105)
	_check("CC6", sess.state_hash() == rel.state_hash(),
		"Post-load continuation bit-identical (%s)" % sess.state_hash().substr(0, 16))

	# Adversarial malformed / tampered / NaN / Inf / resigned corrupt snapshots
	var bad_json := CcSession.load_json(data, "{not valid json!!!")
	var empty_json := CcSession.load_json(data, "")
	var arr_json := CcSession.load_json(data, "[1, 2, 3]")

	var tampered := sess.save_snapshot()
	tampered["state_hash"] = "0".repeat(64)
	var bad_chk := CcSession.load_snapshot(data, tampered)

	var bad_ver := sess.save_snapshot()
	bad_ver["schema_version"] = 99
	var bad_ver_r := CcSession.load_snapshot(data, bad_ver)

	var nan_snap := sess.save_snapshot()
	nan_snap["crim_shared"]["underworld"]["syndicates_by_id"]["thieves_guild"]["heat"] = NAN
	var bad_nan := CcSession.load_snapshot(data, nan_snap)

	var inf_snap := sess.save_snapshot()
	inf_snap["crim_slots"]["0"]["disguise"]["disguise"]["integrity"] = INF
	var bad_inf := CcSession.load_snapshot(data, inf_snap)

	var resign_fn := func(snap_d: Dictionary) -> Dictionary:
		var cp := snap_d.duplicate(true)
		cp.erase("state_hash")
		cp["state_hash"] = RealmRng.hash_variant(cp)
		return cp

	var b_snap := sess.save_snapshot()
	var corrupt_cases: Array[Dictionary] = []

	var c1 := b_snap.duplicate(true); c1["crim_slots"]["0"]["underworld"]["coin_cp"] = -50; corrupt_cases.append(c1)
	var c2 := b_snap.duplicate(true); c2["crim_shared"]["underworld"]["syndicates_by_id"]["thieves_guild"]["heat"] = -0.3; corrupt_cases.append(c2)
	var c3 := b_snap.duplicate(true); c3["crim_slots"]["-2"] = c3["crim_slots"]["0"].duplicate(true); corrupt_cases.append(c3)
	var c4 := b_snap.duplicate(true); c4["ldgr"]["slots"]["0"]["forge_session"] = {"material_id": "fake.mat", "target_strikes": 0, "strikes": "bad"}; corrupt_cases.append(c4)
	var c5 := b_snap.duplicate(true); c5["ldgr"]["slots"]["0"]["cook_session"] = {"slot": 0, "template_id": "fake.dish"}; corrupt_cases.append(c5)
	var c6 := b_snap.duplicate(true); c6["ldgr"]["slots"]["0"]["completed_forges"] = [{"item_id": 123, "craft_key": 456, "owner_slot": 9, "quality_u8": 100, "material_id": "ferrous.steel"}]; corrupt_cases.append(c6)
	var c7 := b_snap.duplicate(true); c7["crim_slots"]["0"]["trials"]["active_trial"] = {}; corrupt_cases.append(c7)
	var c8 := b_snap.duplicate(true); c8["crim_slots"]["0"]["trials"]["crimes"] = ["not_a_dict"]; corrupt_cases.append(c8)
	var c9 := b_snap.duplicate(true); c9["crim_slots"]["0"]["trials"]["trial_history"] = [{"verdict": "beheaded"}]; corrupt_cases.append(c9)
	var c10 := b_snap.duplicate(true); c10["crim_slots"]["0"]["trials"]["reputation"] = 99999; corrupt_cases.append(c10)
	var c11 := b_snap.duplicate(true); c11["crim_slots"]["0"]["disguise"]["disguise"] = {"integrity": 0.5, "badge_kind": "magic_pass"}; corrupt_cases.append(c11)
	var c12 := b_snap.duplicate(true); c12["crim_slots"]["0"]["disguise"]["wanted"] = {"bounty_cp": 100, "eyewitness_ids": "bad"}; corrupt_cases.append(c12)
	var c13 := b_snap.duplicate(true); c13["crim_slots"]["0"]["underworld"]["items"] = {"x": "not_a_dict"}; corrupt_cases.append(c13)
	var c14 := b_snap.duplicate(true); c14["crim_slots"]["0"]["underworld"]["standing"] = {"thieves_guild": -999}; corrupt_cases.append(c14)
	var c15 := b_snap.duplicate(true); c15["crim_shared"]["underworld"]["syndicates_by_id"]["thieves_guild"] = {"heat": 0.2}; corrupt_cases.append(c15)
	var c16 := b_snap.duplicate(true); c16["crim_slots"]["0"]["meta"] = {"slot": "bad", "name": 123, "culture": []}; corrupt_cases.append(c16)
	var c17 := b_snap.duplicate(true); c17["ldgr"]["world_seed"] = 12345; corrupt_cases.append(c17)
	var c18 := b_snap.duplicate(true); c18["crim_shared"]["trials"]["schema_version"] = 99; corrupt_cases.append(c18)

	var resigned_rejected := 0
	for cc_case: Dictionary in corrupt_cases:
		if not bool(CcSession.load_snapshot(data, resign_fn.call(cc_case))["ok"]):
			resigned_rejected += 1

	var r_full := RealmRng.draw_int_range(1, 1, RealmRng.STREAM_CRF_VARIANCE, 1, 0, RealmRng.INT64_MIN, RealmRng.INT64_MAX)
	var bell_ok := RealmRng.draw_bell(1, 1, RealmRng.STREAM_CRF_VARIANCE, 1, NAN, 0) == 0.0 and RealmRng.draw_bell(1, 1, RealmRng.STREAM_CRF_VARIANCE, 1, INF, 0) == 0.0
	_check("CC6",
		not bool(bad_json["ok"]) and not bool(empty_json["ok"]) and not bool(arr_json["ok"])
		and not bool(bad_chk["ok"]) and String(bad_chk["error"]) == "checksum_mismatch"
		and not bool(bad_ver_r["ok"]) and not bool(bad_nan["ok"]) and not bool(bad_inf["ok"])
		and resigned_rejected == corrupt_cases.size()
		and r_full >= RealmRng.INT64_MIN and bell_ok,
		"Adversarial hardening passed (7 core attacks + %d/%d resigned corrupt snapshots rejected cleanly)" % [resigned_rejected, corrupt_cases.size()])

	_metrics["cc6"] = {
		"pre_hash": h_before,
		"cont_hash": sess.state_hash(),
		"resigned_rejected": resigned_rejected,
	}


# ==============================================================================
# Gate CC7: SaveGame CRIM+LDGR .rlmsav, Live Chronicle, CommandBus & NoticeFeed
# ==============================================================================
func _gate_cc7_savegame_chronicle_commands_and_notices(data: CcData) -> void:
	print("-- Gate CC7: SaveGame Format-3 CRIM+LDGR .rlmsav, Live Chronicle DLL, CommandBus & NoticeFeed --")
	var direct_path := "user://test_step5_crim_ldgr_direct.rlmsav"
	var session_path := "user://test_step5_crim_ldgr_session.rlmsav"
	_cleanup_save_files([direct_path, session_path])

	# 7A. Direct Format-3 SaveGame CRIM (mixed) + LDGR (slot) disk round-trip
	var cs := CcSession.new(data, 0x7fedcba987654321)
	cs.current_tick = 0x70123456789abc10
	cs.underworld.current_tick = cs.current_tick
	cs.join_slot(0, "Aric", 500, "fenfolk", 72057594037927941)
	cs.join_slot(1, "Bera", 500, "hearthfolk", 72057594037927942)
	cs.craft.start_forge_session(0, {"material_id": "ferrous.steel", "base_id": "wpn.blade.arming", "station_id": "st.forge", "heat_source_id": "hs.charcoal", "quench_id": "oil", "temper_id": "straw", "target_strikes": 3}, cs.current_tick)
	cs.craft.step_forge(0, 7.5, "heat")
	cs.craft.hammer_strike(0, 0.50)
	cs.craft.hammer_strike(0, 0.51)
	cs.craft.hammer_strike(0, 0.49)
	cs.craft.quench_and_finish(0)
	cs.trials.record_crime(0, {"deed_kind": "Theft", "faction_id": "crown_watch", "hops": 0, "confidence": 230, "bounty_delta": 100, "tick": cs.current_tick})
	cs.disguise.equip_disguise(0, {"garb_faction": "crown_watch", "garb_role": "guard", "hood_mask_cover": 0.6, "integrity": 0.9})
	cs.underworld.register_item(0, {"item_id": "chalice_direct", "name": "Silver Chalice", "base_value_cp": 200, "stolen": true})
	cs.underworld.start_launder_item(0, "thieves_guild", "chalice_direct", cs.current_tick)

	var ldgr_chunk := cs.to_ldgr_chunk()
	var crim_chunk := cs.to_crim_chunk()
	var hdr := {
		"world_seed": cs.world_seed,
		"tick": cs.current_tick,
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "step5-test",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": 2,
	}
	var pslt := SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0, 1]))
	var built := SaveGame.build_envelope(hdr, [SaveGame.make_chunk("KNOB", PackedByteArray([1])), pslt, ldgr_chunk, crim_chunk])
	var wrote := SaveGame.atomic_write(direct_path, built["bytes"] as PackedByteArray, false)
	var loaded := SaveGame.load_file_with_recovery(direct_path)
	var cbt: Dictionary = loaded.get("envelope", {}).get("chunks_by_tag", {})
	var cs_restored := CcSession.new(data, 1)
	var fr := cs_restored.from_chunks(cbt.get("CRIM", {}), cbt.get("LDGR", {}))
	var crim_secs: Dictionary = (cbt.get("CRIM", {}) as Dictionary).get("decoded_sections", {})
	var ldgr_secs: Dictionary = (cbt.get("LDGR", {}) as Dictionary).get("decoded_sections", {})
	var direct_ok := bool(built["ok"]) and bool(wrote["ok"]) and bool(loaded["ok"]) \
		and cbt.has("CRIM") and cbt.has("LDGR") \
		and crim_secs.has("0") and crim_secs.has("1") and crim_secs.has("255") \
		and ldgr_secs.has("0") and ldgr_secs.has("1") and not ldgr_secs.has("255") \
		and bool(fr["ok"]) and cs_restored.state_hash() == cs.state_hash() \
		and cs_restored.slot_hash(0) == cs.slot_hash(0) and cs_restored.slot_hash(1) == cs.slot_hash(1) \
		and cs_restored.world_seed == cs.world_seed and cs_restored.current_tick == cs.current_tick
	_check("CC7", direct_ok,
		"SaveGame Format-3 .rlmsav CRIM (0,1,255) + LDGR (0,1) chunks round-trip exact (hash=%s)" % cs_restored.state_hash().substr(0, 16))

	# 7B. Live native Chronicle DLL + GameSession + CommandBus + NoticeFeed end-to-end proof
	var gs := GameSession.new(11, "world-step5-crime")
	var cw := gs.create_world(11, "old_empire", {"world.size": "small"})
	var cc := CcSession.new(data, 11)
	cc.register_with_session(gs)
	var bind_r := cc.bind_chronicle(gs.chronicle)

	var realms: Array = bind_r.get("realms", [])
	var settlements: Array = bind_r.get("settlements", [])
	var notables: Array = bind_r.get("notables", [])
	var real_setl_id := int((settlements[0] as Dictionary)["id"]) if not settlements.is_empty() else 0
	var real_realm_id := int((realms[0] as Dictionary)["id"]) if not realms.is_empty() else 0
	var judge_notable: Dictionary = notables[0] if notables.size() >= 1 else {}
	var witness_notable: Dictionary = notables[1] if notables.size() >= 2 else judge_notable
	var judge_spec := CcSession.make_judge_from_chronicle(judge_notable, "hearthfolk")
	var witness_spec := CcSession.make_witness_from_chronicle(witness_notable, 0, 235, 0, 1.0)
	var obs_spec := CcSession.make_observer_from_chronicle(witness_notable, {
		"role": "merchant", "faction": "crown_watch", "rank": 2,
		"distance_m": 2.0, "familiarity": 0.90, "is_eyewitness": true,
		"settlement_id": real_setl_id,
	})

	var bind_ok := bool(cw["ok"]) and bool(bind_r["ok"]) \
		and real_setl_id > RealmRng.MAX_JSON_SAFE_INT \
		and real_realm_id > RealmRng.MAX_JSON_SAFE_INT \
		and int(judge_spec["judge_id"]) > RealmRng.MAX_JSON_SAFE_INT \
		and int(witness_spec["witness_id"]) > RealmRng.MAX_JSON_SAFE_INT \
		and int((cc.underworld.syndicates_by_id["thieves_guild"] as Dictionary)["settlement_id"]) == real_setl_id \
		and int((cc.underworld.syndicates_by_id["thieves_guild"] as Dictionary)["chronicle_faction_id"]) == real_realm_id
	_check("CC7", bind_ok,
		"Live Chronicle DLL bound cleanly: real >2^53 realm=%d, settlement=%d, judge=%d, witness=%d" % [
			real_realm_id, real_setl_id, int(judge_spec["judge_id"]), int(witness_spec["witness_id"]),
		])

	var p0_id := int(judge_spec["judge_id"]) + 1000
	var s0 := gs.join_slot(p0_id, real_setl_id, 0)
	var s1 := gs.join_slot(p0_id + 1, real_setl_id, 1)

	# Wire CommandBus to CcSession.execute_command
	var cmd_results: Array[Dictionary] = []
	gs.bus.sim_sink = func(cmd: GameCommand) -> void:
		cmd_results.append(cc.execute_command(cmd))
	var seq_arr: Array[int] = [0]
	var bus_errs: Array[String] = []
	var submit_s0 := func(op: StringName, args: Dictionary) -> void:
		seq_arr[0] = seq_arr[0] + 1
		var err := gs.bus.submit(GameCommand.make(p0_id, op, args, 0, seq_arr[0]))
		if err != "":
			bus_errs.append(err)

	# Built-in `craft` op -> forging + dynamically registered forge ops
	submit_s0.call(&"craft", {
		"recipe": "wpn.blade.arming",
		"material_id": "ferrous.steel",
		"station_id": "st.forge",
		"heat_source_id": "hs.charcoal",
		"quench_id": "oil",
		"temper_id": "straw",
		"target_strikes": 3,
	})
	submit_s0.call(&"forge_step", {"dt_s": 7.5, "action": "heat"})
	submit_s0.call(&"forge_strike", {"gauge_pos_override": 0.50})
	submit_s0.call(&"forge_strike", {"gauge_pos_override": 0.51})
	submit_s0.call(&"forge_strike", {"gauge_pos_override": 0.49})
	submit_s0.call(&"forge_quench", {})

	# Built-in `craft` op -> cooking + cook ops
	submit_s0.call(&"craft", {
		"recipe": "cook:dish.stew",
		"method_id": "cook.boil",
		"station_id": "st.kitchen",
		"heat_source_id": "hs.wood_fire",
		"eater_culture": "hearthfolk",
		"ingredients": [{"id": "meat.game", "share": 0.6}, {"id": "root_veg", "share": 0.4}],
	})
	submit_s0.call(&"cook_step", {"dt_s": 13.0, "heat_level": 0.65})
	submit_s0.call(&"cook_stir", {})
	submit_s0.call(&"cook_pull", {})

	# Crime + Chronicle Judge/Witness Trial via registered ops (emits BountyPosted, Trial, Verdict!)
	cc.trials.record_crime(0, {
		"deed_kind": "Theft",
		"faction_id": "crown_watch",
		"hops": 0,
		"confidence": 235,
		"bounty_delta": 120,
		"witness_ids": [int(witness_spec["witness_id"])],
		"tick": cc.current_tick,
	})
	submit_s0.call(&"trial_begin", {
		"jurisdiction": "crown_watch",
		"judge": judge_spec,
		"witnesses": [witness_spec],
		"evidence": [{"item_id": "stolen_seal", "label": "Stolen Seal", "weight": 10.0}],
		"arrest_mode": "surrender",
	})
	submit_s0.call(&"trial_plea", {"verb": "plead_guilty", "args": {}})
	submit_s0.call(&"trial_resolve", {})
	gs.bus.flush()

	# Built-in `pay` op to settle a fresh bounty cleanly (emits Pardon!)
	cc.trials.record_crime(0, {"deed_kind": "Theft", "faction_id": "crown_watch", "hops": 0, "confidence": 200, "bounty_delta": 40, "tick": cc.current_tick})
	submit_s0.call(&"pay", {"to": "bounty", "amount": 40, "jurisdiction": "crown_watch"})

	# Disguise blown by real Chronicle eyewitness (emits live `now` toast via deed.Accuse!)
	cc.disguise.set_wanted_profile(0, true, 160, 0.65, 0, [int(witness_spec["witness_id"])], real_setl_id, cc.current_tick)
	submit_s0.call(&"disguise_equip", {
		"garb_faction": "crown_watch", "garb_role": "guard",
		"hood_mask_cover": 0.45, "integrity": 0.85,
	})
	submit_s0.call(&"disguise_check", {"observer": obs_spec})

	# Underworld contract + rank promotion (emits event.OfficeGranted!) + Fence + built-in `sell`!
	cc.underworld.register_item(0, {"item_id": "fence_gem", "name": "Stolen Garnet", "base_value_cp": 160, "stolen": true})
	cc.underworld.register_item(0, {"item_id": "clean_ingot", "name": "Clean Silver Bar", "base_value_cp": 120, "stolen": false})
	submit_s0.call(&"fence_sell", {"syndicate_id": "thieves_guild", "item_id": "fence_gem"})
	submit_s0.call(&"sell", {"item": "clean_ingot", "merchant_id": "merchant_alric"})
	submit_s0.call(&"underworld_contract_accept", {"syndicate_id": "thieves_guild", "title": "Steal Harbor Ledger", "reward_cp": 90, "standing_gain": 15})
	gs.bus.flush()

	var cid_u := int(((cc.underworld.contracts_by_slot[0] as Array)[0] as Dictionary)["contract_id"])
	submit_s0.call(&"underworld_contract_complete", {"contract_id": cid_u})
	gs.bus.flush()

	var all_cmds_ok := bus_errs.is_empty() and not cmd_results.is_empty()
	for cr: Dictionary in cmd_results:
		if not bool(cr.get("ok", false)):
			all_cmds_ok = false
	_check("CC7", s0 == 0 and s1 == 1 and all_cmds_ok and (cc.craft.completed_forges_by_slot[0] as Array).size() == 1 and (cc.craft.completed_cooks_by_slot[0] as Array).size() == 1,
		"CommandBus dispatch (%d commands: built-in craft/pay/sell + registered crime/craft ops) succeeded on Chronicle entities (bus_errs=%d)" % [
			cmd_results.size(), bus_errs.size(),
		])

	# Verify per-slot NoticeFeed surfacing (Slot 0 got notices + live disguise-blown toast; Slot 1 untouched!)
	var cap_setl_id := cc.trials.settlement_for_jurisdiction("crown_watch")
	var s0_toasts := gs.notice_feed.get_toasts(0) + gs.notice_feed.get_pending_toasts(0)
	var s0_board := gs.notice_feed.get_notice_board(0, real_setl_id)
	var s0_board_cap := gs.notice_feed.get_notice_board(0, cap_setl_id) if cap_setl_id != real_setl_id else []
	var s0_keys: Dictionary = {}
	for t_v: Variant in s0_toasts:
		s0_keys[String((t_v as Dictionary).get("entry_key", ""))] = true
	for b_v: Variant in (s0_board + s0_board_cap):
		s0_keys[String((b_v as Dictionary).get("entry_key", ""))] = true
	var s1_empty := gs.notice_feed.get_toasts(1).is_empty() \
		and gs.notice_feed.get_pending_toasts(1).is_empty() \
		and gs.notice_feed.get_notice_board(1, real_setl_id).is_empty() \
		and gs.notice_feed.get_notice_board(1, cap_setl_id).is_empty()
	var notices_ok := s0_keys.has("event.BountyPosted") \
		and s0_keys.has("event.Trial") \
		and s0_keys.has("event.Verdict") \
		and s0_keys.has("event.Pardon") \
		and s0_keys.has("deed.Accuse") \
		and s0_keys.has("event.OfficeGranted") \
		and s1_empty
	_check("CC7", notices_ok,
		"Per-slot NoticeFeed surfacing verified: Slot 0 got %d canonical event types (%s); Slot 1 completely isolated (0 notices)" % [
			s0_keys.size(), ",".join(s0_keys.keys()),
		])

	# Full GameSession Format-3 .rlmsav save/load (Chronicle + PLYR + LDGR + CRIM)
	var pre_cc_hash := cc.state_hash()
	var pre_ldgr_hash := cc.craft.state_hash()
	var pre_s0 := cc.slot_hash(0)
	var pre_s1 := cc.slot_hash(1)
	var save_r := gs.save_to_file(session_path, {"save_serial": 1, "wallclock_unix": 1700000000})

	var gs2 := GameSession.new(0, "world-step5-crime-load")
	var cc2 := CcSession.new(data, 0)
	cc2.register_with_session(gs2)
	var load_r := gs2.load_from_file(session_path)
	var loaded_docket: Dictionary = ((cc2.trials.trial_history_by_slot[0] as Array)[0] as Dictionary) if not (cc2.trials.trial_history_by_slot.get(0, []) as Array).is_empty() else {}
	var gs_rt_ok := bool(save_r["ok"]) and bool(load_r["ok"]) \
		and cc2.state_hash() == pre_cc_hash \
		and cc2.craft.state_hash() == pre_ldgr_hash \
		and cc2.slot_hash(0) == pre_s0 and cc2.slot_hash(1) == pre_s1 \
		and typeof(loaded_docket.get("judge_id")) == TYPE_INT and int(loaded_docket.get("judge_id", 0)) == int(judge_spec["judge_id"]) \
		and gs2.notice_feed.get_notice_board(0, real_setl_id).size() == s0_board.size() \
		and gs2.notice_feed.get_notice_board(1, real_setl_id).is_empty()
	_check("CC7", gs_rt_ok,
		"GameSession Format-3 .rlmsav round-trip (Chronicle + PLYR + LDGR + CRIM) bit-identical (hash=%s, real Chronicle judge_id=%d preserved!)" % [
			cc2.state_hash().substr(0, 16), int(judge_spec["judge_id"]),
		])

	_cleanup_save_files([direct_path, session_path])

	_metrics["cc7_integration"] = {
		"direct_hash": cs_restored.state_hash(),
		"session_hash": cc2.state_hash(),
		"ldgr_hash": cc2.craft.state_hash(),
		"notice_key_count": s0_keys.size(),
	}


func _cleanup_save_files(paths: Array[String]) -> void:
	for p: String in paths:
		for suf: String in ["", ".bak", ".tmp"]:
			var ap := ProjectSettings.globalize_path(p + suf)
			if FileAccess.file_exists(ap):
				DirAccess.remove_absolute(ap)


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
					if fname == "test_m7_craft_crime_integrated.gd" and (ln.find("[r'") != -1 or ln.find("forbidden_patterns") != -1):
						continue
					for rp: Array in regs:
						if (rp[0] as RegEx).search(ln):
							hits.append("%s:%d (%s)" % [full, i + 1, String(rp[1])])
		fname = d.get_next()
	d.list_dir_end()
