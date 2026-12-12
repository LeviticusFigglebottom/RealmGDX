extends SceneTree
## M5 Track 5 Automated Headless Gate Suite (Gates Q1-Q5 + Negative Controls + Static Lints).
## Run:
##   Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m5_quests_director --import
##   Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m5_quests_director --script res://tests/test_m5_quests_director.gd
## Outputs:
##   spikes/m5_quests_director/results/m5_quests_director_gates.json

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/quest_rng.gd")
const _Catalog = preload("res://quests/m5_quest_catalog.gd")
const _BeatEngine = preload("res://quests/m5_beat_engine.gd")
const _Director = preload("res://quests/density_director.gd")

var _passed := 0
var _failed := 0
var _gate_results: Array[Dictionary] = []
var _metrics: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=========================================================================")
	print("REALM M5 TRACK 5 — 12 SITUATION KINDS, 40 BEAT TEMPLATES & DENSITY DIRECTOR")
	print("=========================================================================")

	var miss := _DataRoot.missing_error()
	if not miss.is_empty():
		_check("Q0", false, miss)
		_finish()
		return

	var catalog := _Catalog.new()
	catalog.load_all()

	_gate_q1_catalog_and_templates(catalog)
	_gate_q2_multi_resolution_playthroughs(catalog)
	_gate_q3_density_director_pacing(catalog)
	_gate_q4_multiplayer_isolation_and_lint(catalog)
	_gate_q5_save_load_and_adversarial(catalog)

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
		"suite": "m5_quests_director",
		"passed": _passed,
		"failed": _failed,
		"total": _passed + _failed,
		"all_passed": _failed == 0,
		"metrics": _metrics,
		"checks": _gate_results,
	}
	var out_hash := _Rng.to_hex64(_Rng.hash_variant(summary))
	summary["suite_hash"] = out_hash

	var out_path := ProjectSettings.globalize_path("res://results/m5_quests_director_gates.json")
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(summary, "  ", true) + "\n")
		f.close()

	print("-------------------------------------------------------------------------")
	print("M5_QUESTS_DIRECTOR SUMMARY: %d/%d PASS (failed=%d) SUITE_HASH=%s" % [
		_passed, _passed + _failed, _failed, out_hash
	])
	print("=========================================================================")
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ GATE Q1
func _gate_q1_catalog_and_templates(catalog: _Catalog) -> void:
	print("-- Gate Q1: All 12 Situation Kinds & All 40 Beat Templates (+ Negative Controls) --")
	var val := catalog.validate_catalog()
	var kinds_ok := bool(val["ok"]) \
		and int(val["core_12_count"]) == 12 \
		and int(val["total_situation_kinds"]) == 14 \
		and int(val["story_template_count"]) == 31 \
		and int(val["dark_template_count"]) == 9 \
		and int(val["total_template_count"]) == 40 \
		and int(val["clock_ladder_count"]) == 4 \
		and int(val["approach_count"]) == 22 \
		and int(val["director_nudge_count"]) >= 6
	_check("Q1", kinds_ok,
		"Catalog validated: %d core v1 kinds (%d total), %d story + %d dark = %d beat templates (%d beats), %d ladders, %d approaches, %d consequences, %d director nudges" % [
			int(val["core_12_count"]), int(val["total_situation_kinds"]),
			int(val["story_template_count"]), int(val["dark_template_count"]), int(val["total_template_count"]),
			int(val["total_beats"]), int(val["clock_ladder_count"]), int(val["approach_count"]),
			int(val["consequence_count"]), int(val["director_nudge_count"])
		])

	# Materialize ALL 12 core kinds (+ 2 ext = 14) across seeds 1..5
	var world_ctx := {
		"settlement_names": {1001: "Draidor", 1002: "Belorgard", 1003: "Wilarwyn", 1004: "Uliias", 1005: "Beloias"},
		"notables_by_id": {},
		"notables_by_settlement": {},
	}
	var all_14_kinds: Array[String] = []
	all_14_kinds.append_array(_Catalog.CORE_12_SITUATION_KINDS)
	all_14_kinds.append_array(_Catalog.EXTENDED_SITUATION_KINDS)

	var kind_quests_tested := 0
	var kind_token_leaks: Array[String] = []
	var kind_doc_leaks: Array[String] = []
	var kind_missing: Array[String] = []
	for seed_i in range(1, 6):
		var eng := _BeatEngine.new(catalog, seed_i)
		eng.configure_knobs({"twist_rate": 0.6, "dark_events": 1.0, "gore_tier": "low"})
		for ki in all_14_kinds.size():
			var sk := all_14_kinds[ki]
			var sid := 100000 + seed_i * 100 + ki
			var q := eng.materialize_quest({
				"id": sid,
				"kind_token": sk,
				"place": 1001 + (ki % 5),
				"state_token": "open",
				"created": 1440 * 30,
				"stakes": 0.65,
			}, world_ctx, 1440 * 32)
			if q.is_empty():
				kind_missing.append("%s@seed%d" % [sk, seed_i])
				continue
			kind_quests_tested += 1
			var surf := _Catalog.validate_quest_surface(q)
			if not bool(surf["ok"]):
				for tl in surf["token_leaks"]:
					kind_token_leaks.append("%s@s%d:%s" % [sk, seed_i, tl])
				for dl in surf["doc_leaks"]:
					kind_doc_leaks.append("%s@s%d:%s" % [sk, seed_i, dl])
				for ms in surf["missing"]:
					kind_missing.append("%s@s%d:%s" % [sk, seed_i, ms])

	_check("Q1", kind_quests_tested == 70 and kind_token_leaks.is_empty() and kind_doc_leaks.is_empty() and kind_missing.is_empty(),
		"All 14 Situation kinds (12 core + fire + opportunity) x seeds 1..5 materialized cleanly (%d/70): 0 token leaks, 0 dev-doc leaks, 0 missing fields" % kind_quests_tested)

	# Exhaustive sweep over ALL 40/40 beat templates (31 story + 9 dark) across gore tiers off/low/full & seeds 1..5
	var tpl_tested := 0
	var tpl_token_leaks: Array[String] = []
	var tpl_doc_leaks: Array[String] = []
	var gore_diff_count := 0
	for tid: String in catalog.all_template_ids():
		var tpl: Dictionary = catalog.get_template(tid)
		var applies: Array = tpl.get("applies_to", ["shortage"])
		var target_kind := String(applies[0])
		var off_text := ""
		var full_text := ""
		for g_tier: String in ["off", "low", "full"]:
			for seed_i in range(1, 6):
				var eng := _BeatEngine.new(catalog, seed_i)
				eng.configure_knobs({"twist_rate": 0.0, "dark_events": 1.5, "gore_tier": g_tier})
				var sid := 200000 + tpl_tested + seed_i
				var q := eng.materialize_quest({
					"id": sid,
					"kind_token": target_kind,
					"place": 1002,
					"state_token": "open",
					"created": 1440 * 40,
				}, world_ctx, 1440 * 41, {"forced_template_id": tid})
				if q.is_empty():
					tpl_doc_leaks.append("empty:%s" % tid)
					continue
				tpl_tested += 1
				var surf := _Catalog.validate_quest_surface(q)
				if not bool(surf["ok"]):
					for tl in surf["token_leaks"]:
						tpl_token_leaks.append("%s:%s" % [tid, tl])
					for dl in surf["doc_leaks"]:
						tpl_doc_leaks.append("%s:%s" % [tid, dl])
				if seed_i == 1 and bool(tpl.get("_is_dark", false)):
					var joined := ""
					for b in q["beats"]:
						joined += String((b as Dictionary).get("text", "")) + "|"
					if g_tier == "off":
						off_text = joined
					elif g_tier == "full":
						full_text = joined
		if bool(tpl.get("_is_dark", false)) and off_text != full_text:
			gore_diff_count += 1

	_check("Q1", tpl_tested == 40 * 3 * 5 and tpl_token_leaks.is_empty() and tpl_doc_leaks.is_empty() and gore_diff_count >= 7,
		"Exhaustive 40/40 template sweep (31 story + 9 dark x 3 gore tiers x 5 seeds = %d materializations): 0 token leaks, 0 dev-doc leaks, %d/9 dark templates vary gore copy off vs full" % [
			tpl_tested, gore_diff_count
		])

	# Live Chronicle GDExtension DLL check
	var has_chronicle := ClassDB.class_exists("Chronicle") and ClassDB.class_exists("ChronicleView")
	var live_setl_ok := false
	var live_hash := ""
	if has_chronicle:
		var ch: Object = ClassDB.instantiate("Chronicle")
		ch.set_threads(4)
		var created := bool(ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path()))
		if created:
			ch.run_years(2)
			live_hash = String(ch.state_hash())
			var live_dir := _Director.new(catalog, 1)
			var sync_res := live_dir.sync_valley_from_chronicle(ch, 5)
			live_setl_ok = bool(sync_res["ok"]) and int(sync_res["settlements_loaded"]) == 5
	_check("Q1", has_chronicle and live_setl_ok,
		"Live Chronicle GDExtension DLL bridge verified (Chronicle + ChronicleView loaded, 5 live old_empire Y2 settlements synced, H=%s)" % live_hash)

	# Negative controls: catch synthetic token leaks, dev-doc & grammar leaks, and unknown Situation kinds
	var neg_tok := _Catalog.find_unresolved_tokens("Bring #missing_good# to {bad_town} for $giver.")
	var neg_doc := _Catalog.find_dev_doc_leaks("MatterSim burns the Site during plot_forming (template lying_giver) via POL_Justice.")
	var neg_gram := _Catalog.find_dev_doc_leaks("Master Factor Hal found the a tin ring near the the barn Before the Day 5  with a a map.")
	var neg_eng := _BeatEngine.new(catalog, 1)
	var neg_unknown := neg_eng.materialize_quest({"id": 999, "kind_token": "alien_invasion", "place": 1001}, world_ctx, 1440)
	var neg_surf := _Catalog.validate_quest_surface({
		"surfaces": {"title": "Broken #token#", "objective": "Inspect Site via MatterSim", "giver_stance": "x", "giver_offer": "x", "giver_thanks": "x", "giver_moot": "x", "ambient_rumour": "x", "ambient_bark": "x", "journal_full": "x", "journal_light": "x", "journal_none": "x"},
		"beats": [], "complications": [], "resolution_options": [],
	})
	_check("Q1", neg_tok.size() == 3 and neg_doc.size() >= 4 and neg_gram.size() >= 6 and neg_unknown.is_empty() and not bool(neg_surf["ok"]),
		"Negative controls: caught 3 synthetic token leaks (%s), %d dev-doc leaks, %d grammar leaks, unknown kind rejected, surface validator tripped" % [
			", ".join(neg_tok), neg_doc.size(), neg_gram.size()
		])

	_metrics["catalog"] = {
		"core_12_kinds": int(val["core_12_count"]),
		"total_situation_kinds": int(val["total_situation_kinds"]),
		"story_templates": int(val["story_template_count"]),
		"dark_templates": int(val["dark_template_count"]),
		"total_templates": int(val["total_template_count"]),
		"total_beats": int(val["total_beats"]),
		"sweep_materializations": kind_quests_tested + tpl_tested,
		"live_chronicle_hash": live_hash,
	}


# ------------------------------------------------------------------ GATE Q2
func _gate_q2_multi_resolution_playthroughs(catalog: _Catalog) -> void:
	print("-- Gate Q2: 3+ Distinct Multi-Resolution Quest Playthroughs (+ Organic MOOT & Immutability) --")
	var dir := _Director.new(catalog, 42)
	dir.configure({"dark_events": 1.5, "twist_rate": 1.0, "complication_rate": 1.0})
	dir.join_player(0, 1001, "Aldric of Draidor")

	# Playthrough 1: succession -> Diplomatic / Mediated resolution
	var sp1 := dir.try_spawn_situation("succession", 1001, "the_last_heir", "third_party_opposes")
	var q1_id := String((sp1["quest"] as Dictionary)["quest_id"])
	dir.accept_quest(0, q1_id)
	var b1a := dir.advance_quest_beat(0, q1_id)
	var b1b := dir.advance_quest_beat(0, q1_id)
	var r1 := dir.resolve_quest_branch(0, q1_id, "broker_accord")
	var q1_done := dir.beat_engine.get_quest(q1_id)

	# Playthrough 2: siege -> Violent / Combat resolution
	var sp2 := dir.try_spawn_situation("siege", 1002, "siege_supply", "inside_man")
	var q2_id := String((sp2["quest"] as Dictionary)["quest_id"])
	dir.accept_quest(0, q2_id)
	dir.advance_quest_beat(0, q2_id)
	dir.advance_quest_beat(0, q2_id)
	var r2 := dir.resolve_quest_branch(0, q2_id, "lead_dawn_sally")
	var q2_done := dir.beat_engine.get_quest(q2_id)

	# Playthrough 3: plot_forming (dark template!) -> Dark / Deceptive Betrayal resolution
	var sp3 := dir.try_spawn_situation("plot_forming", 1003, "the_quiet_cult", "the_informant")
	var q3_id := String((sp3["quest"] as Dictionary)["quest_id"])
	dir.accept_quest(0, q3_id)
	dir.advance_quest_beat(0, q3_id)
	dir.advance_quest_beat(0, q3_id)
	var r3 := dir.resolve_quest_branch(0, q3_id, "join_plot_dark")
	var q3_done := dir.beat_engine.get_quest(q3_id)

	# Playthrough 4: lost_item -> Organic MOOT resolution (world solves before player finishes)
	var sp4 := dir.try_spawn_situation("lost_item", 1004, "relic_chain", "cursed_item")
	var q4_id := String((sp4["quest"] as Dictionary)["quest_id"])
	dir.accept_quest(0, q4_id)
	dir.advance_quest_beat(0, q4_id)
	var r4 := dir.resolve_quest_moot(q4_id, "the Uliias watch", "The watch seized the stolen heirloom behind the tavern before you arrived.")
	var q4_done := dir.beat_engine.get_quest(q4_id)

	var p4_ok := bool(r1["ok"]) and bool(r2["ok"]) and bool(r3["ok"]) and bool(r4["ok"]) \
		and String(q1_done["state"]) == "resolved" and String((q1_done["resolution"] as Dictionary)["category"]) == "diplomatic" \
		and String(q2_done["state"]) == "resolved" and String((q2_done["resolution"] as Dictionary)["category"]) == "violent" \
		and String(q3_done["state"]) == "resolved" and String((q3_done["resolution"] as Dictionary)["category"]) == "dark" and bool(q3_done["is_dark"]) \
		and String(q4_done["state"]) == "moot" and not bool(q4_done["player_linked"]) \
		and bool(b1a["ok"]) and bool(b1b["ok"]) \
		and not (q1_done["active_complication"] as Dictionary).is_empty() \
		and not (q2_done["active_complication"] as Dictionary).is_empty() \
		and not (q3_done["active_complication"] as Dictionary).is_empty()

	var distinct_hashes: Dictionary = {}
	for qd: Dictionary in [q1_done, q2_done, q3_done, q4_done]:
		distinct_hashes[String(qd["branch_hash"])] = true
	_check("Q2", p4_ok and distinct_hashes.size() == 4,
		"4 distinct generated M5 quests played end-to-end (succession/diplomatic, siege/violent, plot_forming/dark, lost_item/moot) with complications & 4 unique branch hashes")

	# Same-seed multi-branch divergence proof: identical succession quest branched 3 ways
	var branch_outcomes: Array[Dictionary] = []
	var branch_hashes: Dictionary = {}
	var branch_lines: Dictionary = {}
	for choice_id: String in ["broker_accord", "press_claim_steel", "forge_codicil_dark"]:
		var b_dir := _Director.new(catalog, 77)
		b_dir.configure({"dark_events": 1.0, "twist_rate": 0.5})
		b_dir.join_player(0, 1001, "Sera")
		var sp := b_dir.try_spawn_situation("succession", 1001, "the_last_heir", "third_party_opposes")
		var qid := String((sp["quest"] as Dictionary)["quest_id"])
		b_dir.accept_quest(0, qid)
		b_dir.advance_quest_beat(0, qid)
		var res := b_dir.resolve_quest_branch(0, qid, choice_id)
		var rpay: Dictionary = res["resolution"]
		branch_hashes[String(res["branch_hash"])] = true
		branch_lines[String(rpay["chronicle_line"])] = true
		branch_outcomes.append(rpay)

	var diff_rewards := int(branch_outcomes[0]["coin_reward"]) != int(branch_outcomes[2]["coin_reward"]) \
		and float(branch_outcomes[0]["fame_delta"]) > float(branch_outcomes[2]["fame_delta"]) \
		and float(branch_outcomes[2]["infamy_delta"]) > float(branch_outcomes[0]["infamy_delta"]) \
		and int(branch_outcomes[0]["reputation_delta"]) > 0 and int(branch_outcomes[2]["reputation_delta"]) < 0
	_check("Q2", branch_hashes.size() == 3 and branch_lines.size() == 3 and diff_rewards,
		"Same-seed quest branching proof: diplomatic vs violent vs dark produce 3 distinct branch hashes, chronicle lines, rewards & fame/infamy/rep deltas")

	# Surface validation across all 4 completed/moot quests
	var all_clean := true
	for qd: Dictionary in [q1_done, q2_done, q3_done, q4_done]:
		if not bool(_Catalog.validate_quest_surface(qd)["ok"]):
			all_clean = false
	_check("Q2", all_clean, "All 4 resolved/moot playthroughs pass strict surface audit (0 token leaks, 0 dev-doc leaks)")

	# Terminal-state immutability negative control
	var pre_hash1 := String(q1_done["branch_hash"])
	var pre_hash4 := String(q4_done["branch_hash"])
	var re_res := dir.resolve_quest_branch(0, q1_id, "press_claim_steel")
	var re_adv := dir.advance_quest_beat(0, q1_id)
	var re_moot := dir.resolve_quest_moot(q1_id, "late watch", "Should not overwrite")
	var re_res_moot := dir.resolve_quest_branch(0, q4_id, "buy_or_persuade")
	var post_hash1 := String(dir.beat_engine.get_quest(q1_id)["branch_hash"])
	var post_hash4 := String(dir.beat_engine.get_quest(q4_id)["branch_hash"])
	_check("Q2", (not bool(re_res["ok"])) and (not bool(re_adv["ok"])) and (not bool(re_moot["ok"])) and (not bool(re_res_moot["ok"])) and pre_hash1 == post_hash1 and pre_hash4 == post_hash4,
		"Terminal-state immutability: re-resolving, advancing, or mooting terminal quests rejected cleanly with unchanged branch hashes")

	_metrics["playthroughs"] = [
		{"kind": "succession", "category": "diplomatic", "choice": "broker_accord", "branch_hash": pre_hash1, "coin": int((q1_done["resolution"] as Dictionary)["coin_reward"])},
		{"kind": "siege", "category": "violent", "choice": "lead_dawn_sally", "branch_hash": String(q2_done["branch_hash"]), "coin": int((q2_done["resolution"] as Dictionary)["coin_reward"])},
		{"kind": "plot_forming", "category": "dark", "choice": "join_plot_dark", "branch_hash": String(q3_done["branch_hash"]), "coin": int((q3_done["resolution"] as Dictionary)["coin_reward"])},
		{"kind": "lost_item", "category": "moot", "choice": "moot", "branch_hash": pre_hash4, "coin": 0},
	]


# ------------------------------------------------------------------ GATE Q3
func _gate_q3_density_director_pacing(catalog: _Catalog) -> void:
	print("-- Gate Q3: 120-Day Situation Density Director Pacing Proof (+ Bypass Negative Control) --")
	# 1. Normal 120-day valley simulation (Calm Days 1..60 + Crisis Days 61..120)
	var dir_norm := _Director.new(catalog, 101)
	dir_norm.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 1.0, "gore_tier": "low"})
	dir_norm.join_player(0, 1001, "Aldric")
	dir_norm.join_player(1, 1004, "Maren")
	var rep_norm := dir_norm.simulate_valley_days(120, 61)

	var caps_hold := int(rep_norm["max_concurrent"]) <= int(rep_norm["valley_cap"]) \
		and int(rep_norm["max_per_settlement"]) <= int(rep_norm["settlement_cap"]) \
		and int(rep_norm["cap_violations"]) == 0 \
		and int(rep_norm["cooldown_violations"]) == 0
	_check("Q3", caps_hold,
		"120-day valley pacing caps & cooldowns held: max_concurrent=%d/%d, max_per_settlement=%d/%d, cap_violations=0, cooldown_violations=0 (total_spawned=%d)" % [
			int(rep_norm["max_concurrent"]), int(rep_norm["valley_cap"]),
			int(rep_norm["max_per_settlement"]), int(rep_norm["settlement_cap"]),
			int(rep_norm["total_spawned"])
		])

	var crisis_responsive := float(rep_norm["crisis_avg_active"]) > float(rep_norm["calm_avg_active"])
	var diversity_ok := int(rep_norm["distinct_core_kinds"]) == 12 \
		and float(rep_norm["normalized_entropy"]) >= 0.85 \
		and float(rep_norm["max_kind_share"]) <= 0.22
	_check("Q3", crisis_responsive and diversity_ok,
		"Crisis responsiveness & kind diversity verified: calm_avg=%.2f < crisis_avg=%.2f (<= cap 6), distinct_kinds=%d/12, entropy=%.2f bits (%.1f%% of max), max_kind_share=%.1f%%" % [
			float(rep_norm["calm_avg_active"]), float(rep_norm["crisis_avg_active"]),
			int(rep_norm["distinct_core_kinds"]), float(rep_norm["entropy_bits"]),
			float(rep_norm["normalized_entropy"]) * 100.0, float(rep_norm["max_kind_share"]) * 100.0
		])

	# 2. Dark tone knob proof: darkness=0 -> 0 dark templates; darkness=2.0 -> active dark templates
	var dir_zero := _Director.new(catalog, 101)
	dir_zero.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 0.0})
	dir_zero.join_player(0, 1001, "Aldric")
	var rep_zero := dir_zero.simulate_valley_days(120, 61)

	var dir_high := _Director.new(catalog, 101)
	dir_high.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 2.0})
	dir_high.join_player(0, 1001, "Aldric")
	var rep_high := dir_high.simulate_valley_days(120, 61)

	_check("Q3", int(rep_zero["dark_spawned"]) == 0 and int(rep_high["dark_spawned"]) > 0 and float(rep_high["dark_rate"]) >= float(rep_norm["dark_rate"]) and float(rep_high["dark_rate"]) <= 0.65,
		"Dark-template tone knob scaling: dark_events=0.0 -> %d dark (0.0%%), dark_events=1.0 -> %d (%.1f%%), dark_events=2.0 -> %d (%.1f%%)" % [
			int(rep_zero["dark_spawned"]),
			int(rep_norm["dark_spawned"]), float(rep_norm["dark_rate"]) * 100.0,
			int(rep_high["dark_spawned"]), float(rep_high["dark_rate"]) * 100.0
		])

	# 3. SIM_CONTRACT §14.4: content.gore is display-only (off vs full produces 100% identical sim_pacing_hash!)
	var dir_goff := _Director.new(catalog, 101)
	dir_goff.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "dark_events": 1.5, "gore_tier": "off"})
	dir_goff.join_player(0, 1001, "Aldric")
	dir_goff.simulate_valley_days(60, 31)

	var dir_gfull := _Director.new(catalog, 101)
	dir_gfull.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "dark_events": 1.5, "gore_tier": "full"})
	dir_gfull.join_player(0, 1001, "Aldric")
	dir_gfull.simulate_valley_days(60, 31)
	_check("Q3", dir_goff.sim_pacing_hash() == dir_gfull.sim_pacing_hash(),
		"SIM_CONTRACT §14.4 gore invariance: gore=off and gore=full yield bit-identical sim_pacing_hash (%s)" % dir_goff.sim_pacing_hash())

	# 4. Quiet-period Director nudge proof (QST_Director stream)
	var dir_quiet := _Director.new(catalog, 303)
	dir_quiet.configure({"density": 0.15, "director_strength": "insistent", "valley_concurrent_cap": 6})
	dir_quiet.join_player(0, 1001, "Aldric")
	var rep_quiet := dir_quiet.simulate_valley_days(40, 41)
	_check("Q3", int(rep_quiet["total_nudges"]) > 0,
		"Quiet-period Director nudges fired deterministically on QST_Director (%d nudges over 40 quiet days: %s)" % [
			int(rep_quiet["total_nudges"]), str(rep_quiet["nudge_counts"])
		])

	# 5. Negative Control Q3: director_bypass=true violates concurrent caps & cooldowns!
	var dir_bypass := _Director.new(catalog, 101)
	dir_bypass.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 1.0, "director_bypass": true})
	dir_bypass.join_player(0, 1001, "Aldric")
	dir_bypass.join_player(1, 1004, "Maren")
	var rep_bypass := dir_bypass.simulate_valley_days(120, 61)
	_check("Q3", int(rep_bypass["max_concurrent"]) > int(rep_bypass["valley_cap"]) and int(rep_bypass["cap_violations"]) > 0 and int(rep_bypass["cooldown_violations"]) > 0,
		"Negative control (director_bypass=true) caught: max_concurrent=%d > cap %d, cap_violations=%d, cooldown_violations=%d" % [
			int(rep_bypass["max_concurrent"]), int(rep_bypass["valley_cap"]),
			int(rep_bypass["cap_violations"]), int(rep_bypass["cooldown_violations"])
		])

	_metrics["director_120d"] = {
		"max_concurrent": int(rep_norm["max_concurrent"]),
		"valley_cap": int(rep_norm["valley_cap"]),
		"max_per_settlement": int(rep_norm["max_per_settlement"]),
		"calm_avg_active": snappedf(float(rep_norm["calm_avg_active"]), 0.01),
		"crisis_avg_active": snappedf(float(rep_norm["crisis_avg_active"]), 0.01),
		"total_spawned": int(rep_norm["total_spawned"]),
		"distinct_core_kinds": int(rep_norm["distinct_core_kinds"]),
		"entropy_bits": snappedf(float(rep_norm["entropy_bits"]), 0.001),
		"normalized_entropy": snappedf(float(rep_norm["normalized_entropy"]), 0.001),
		"dark_zero_count": int(rep_zero["dark_spawned"]),
		"dark_norm_count": int(rep_norm["dark_spawned"]),
		"dark_high_count": int(rep_high["dark_spawned"]),
		"bypass_max_concurrent": int(rep_bypass["max_concurrent"]),
		"bypass_cap_violations": int(rep_bypass["cap_violations"]),
		"quiet_nudges": int(rep_quiet["total_nudges"]),
		"norm_state_hash": String(rep_norm["state_hash"]),
	}


# ------------------------------------------------------------------ GATE Q4
func _gate_q4_multiplayer_isolation_and_lint(catalog: _Catalog) -> void:
	print("-- Gate Q4: 2-Player Isolation (MULTIPLAYER_READY.md) & Static Lint --")
	var dir := _Director.new(catalog, 202)
	dir.join_player(0, 1001, "Aldric")
	dir.join_player(1, 1004, "Maren")

	var qa_id := String((dir.try_spawn_situation("shortage", 1001, "hidden_culprit")["quest"] as Dictionary)["quest_id"])
	var qb_id := String((dir.try_spawn_situation("heresy", 1004, "false_accusation")["quest"] as Dictionary)["quest_id"])
	var qc_id := String((dir.try_spawn_situation("threat", 1002, "sympathetic_target")["quest"] as Dictionary)["quest_id"])

	# Forward isolation: Slot 0 works on qa_id while Slot 1 stays 100% untouched
	var s1_before := dir.slot_hash(1)
	dir.accept_quest(0, qa_id)
	dir.advance_quest_beat(0, qa_id)
	dir.resolve_quest_branch(0, qa_id, "deliver_relief")
	var s1_after := dir.slot_hash(1)
	_check("Q4", s1_before == s1_after,
		"Forward isolation: Slot 0 accept/beat/resolve leaves Slot 1 hash 100%% unchanged (%s)" % s1_after)

	# Reverse isolation: Slot 1 works on qb_id while Slot 0 stays 100% untouched
	var s0_before := dir.slot_hash(0)
	dir.accept_quest(1, qb_id)
	dir.advance_quest_beat(1, qb_id)
	dir.resolve_quest_branch(1, qb_id, "broker_tolerance")
	var s0_after := dir.slot_hash(0)
	_check("Q4", s0_before == s0_after,
		"Reverse isolation: Slot 1 accept/beat/resolve leaves Slot 0 hash 100%% unchanged (%s)" % s0_after)

	# Shared-world resolution: both Slot 0 & Slot 1 subscribe to qc_id; Slot 0 resolves -> Slot 1 transitions cleanly to MOOT
	dir.accept_quest(0, qc_id)
	dir.accept_quest(1, qc_id)
	var s1_coin_before := int(dir.get_slot_state(1)["coin"])
	var r_shared := dir.resolve_quest_branch(0, qc_id, "slay_captain")
	var s0_entry: Dictionary = (dir.get_slot_state(0)["accepted_quests"] as Dictionary)[qc_id]
	var s1_entry: Dictionary = (dir.get_slot_state(1)["accepted_quests"] as Dictionary)[qc_id]
	var shared_ok := bool(r_shared["ok"]) \
		and String(s0_entry["status"]) == "resolved" and bool(s0_entry["player_linked"]) and int(s0_entry["resolved_by_slot"]) == 0 \
		and String(s1_entry["status"]) == "moot" and not bool(s1_entry["player_linked"]) and int(s1_entry["resolved_by_slot"]) == 0 \
		and int(dir.get_slot_state(1)["coin"]) == s1_coin_before
	_check("Q4", shared_ok,
		"Shared-world resolution: acting Slot 0 completes with reward/credit while non-acting subscriber Slot 1 transitions cleanly to MOOT")

	# Departed slot rejection
	var qd_id := String((dir.try_spawn_situation("debt", 1003, "old_debt_old_wound")["quest"] as Dictionary)["quest_id"])
	var left := dir.leave_player(1)
	var rej_acc := dir.accept_quest(1, qd_id)
	var rej_foc := dir.set_player_focus(1, 1005)
	_check("Q4", bool(left["ok"]) and (not bool(rej_acc["ok"])) and (not bool(rej_foc["ok"])),
		"Departed Slot 1 cleanly rejected on subsequent accept_quest & set_player_focus")

	# Static regex lint across ALL .gd scripts in spikes/m5_quests_director/
	var spike_root := ProjectSettings.globalize_path("res://")
	var singleton_patterns := [
		[r'\bglobal_player\b', "global_player"],
		[r'\bthe_player\b', "the_player"],
		[r'\bcurrent_player\b', "current_player"],
		[r'\bactive_player\b', "active_player"],
		[r'\bPlayerSingleton\b', "PlayerSingleton"],
		[r'\bget_player\s*\(', "get_player()"],
		[r'\bPLAYER_INSTANCE\b', "PLAYER_INSTANCE"],
	]
	var rng_patterns := [
		[r'\brandi\s*\(', "randi()"],
		[r'\brandf\s*\(', "randf()"],
		[r'\brandi_range\s*\(', "randi_range()"],
		[r'\brandf_range\s*\(', "randf_range()"],
		[r'\brandomize\s*\(', "randomize()"],
		[r'\bRandomNumberGenerator\b', "RandomNumberGenerator"],
	]
	var single_hits := _lint_tree(spike_root, singleton_patterns)
	var rng_hits := _lint_tree(spike_root, rng_patterns)
	_check("Q4", single_hits.is_empty(),
		"Static lint (MULTIPLAYER_READY.md): %d player-singleton hits across spikes/m5_quests_director/**" % single_hits.size())
	_check("Q4", rng_hits.is_empty(),
		"Static lint (SIM_CONTRACT §4): %d unseeded global RNG hits across spikes/m5_quests_director/**" % rng_hits.size())


# ------------------------------------------------------------------ GATE Q5
func _gate_q5_save_load_and_adversarial(catalog: _Catalog) -> void:
	print("-- Gate Q5: Deterministic Save/Load Round-Trip & Adversarial Input Hardening --")
	var dir_a := _Director.new(catalog, 555)
	dir_a.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "dark_events": 1.2, "twist_rate": 0.5})
	dir_a.join_player(0, 1001, "Aldric")
	dir_a.join_player(1, 1003, "Hilda")
	dir_a.simulate_valley_days(45, 30)

	# Accept & resolve one active quest for Slot 0, accept another for Slot 1 mid-run
	var act := dir_a.beat_engine.get_quests_by_state("active")
	if act.size() >= 2:
		var q0_id := String(act[0]["quest_id"])
		var q1_id := String(act[1]["quest_id"])
		dir_a.accept_quest(0, q0_id)
		dir_a.advance_quest_beat(0, q0_id)
		var first_choice := String(((act[0]["resolution_options"] as Array)[0] as Dictionary)["choice_id"])
		dir_a.resolve_quest_branch(0, q0_id, first_choice)
		dir_a.accept_quest(1, q1_id)

	var pre_state_hash := dir_a.state_hash()
	var pre_pacing_hash := dir_a.sim_pacing_hash()
	var pre_s0_hash := dir_a.slot_hash(0)
	var pre_s1_hash := dir_a.slot_hash(1)
	var saved_json := dir_a.save_json()

	var dir_b := _Director.new(catalog, 9999)
	var load_res := dir_b.load_json(saved_json)
	var rt_state_eq := dir_b.state_hash() == pre_state_hash
	var rt_pace_eq := dir_b.sim_pacing_hash() == pre_pacing_hash
	var rt_s0_eq := dir_b.slot_hash(0) == pre_s0_hash
	var rt_s1_eq := dir_b.slot_hash(1) == pre_s1_hash
	var roundtrip_ok := bool(load_res["ok"]) and rt_state_eq and rt_pace_eq and rt_s0_eq and rt_s1_eq
	if not roundtrip_ok:
		print("    [Q5 DIAG] load_res=%s state=%s(%s vs %s) pace=%s s0=%s s1=%s" % [
			str(load_res), str(rt_state_eq), dir_b.state_hash(), pre_state_hash,
			str(rt_pace_eq), str(rt_s0_eq), str(rt_s1_eq)
		])

	# Advance BOTH original and restored directors +15 days -> must remain 100% bit-identical!
	for _d in 15:
		dir_a.step_day()
		dir_b.step_day()
	var future_parity := dir_a.state_hash() == dir_b.state_hash() and dir_a.sim_pacing_hash() == dir_b.sim_pacing_hash()
	if not future_parity:
		print("    [Q5 DIAG] future_parity FAILED: a=%s b=%s pace_a=%s pace_b=%s" % [
			dir_a.state_hash(), dir_b.state_hash(), dir_a.sim_pacing_hash(), dir_b.sim_pacing_hash()
		])
	_check("Q5", roundtrip_ok and future_parity,
		"Mid-run Save/Load round-trip bit-identical (H=%s, s0=%s, s1=%s) + 15-day forward parity exact (H+15d=%s)" % [
			pre_state_hash, pre_s0_hash, pre_s1_hash, dir_a.state_hash()
		])

	# Adversarial input hardening (must reject cleanly with 0 script errors & 0 state mutation)
	var guard_hash_before := dir_b.state_hash()
	var r_mal_json := dir_b.load_json("{corrupt_json!!!")
	var r_empty := dir_b.load_json("")
	var tampered := saved_json.replace(pre_state_hash, "0000000000000000")
	var r_tamper := dir_b.load_json(tampered)
	var r_bad_fmt := dir_b.from_dict({"format": "wrong", "version": 99})

	# Craft checksummed payload with non-Dictionary slot entry & negative slot key
	var bad_slot_snap: Dictionary = JSON.parse_string(saved_json)
	bad_slot_snap.erase("state_hash_hex")
	(bad_slot_snap["player_slots"] as Dictionary)["0"] = "NOT_A_DICT"
	bad_slot_snap["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(bad_slot_snap))
	var r_bad_slot := dir_b.from_dict(bad_slot_snap)

	var neg_slot_snap: Dictionary = JSON.parse_string(saved_json)
	neg_slot_snap.erase("state_hash_hex")
	(neg_slot_snap["player_slots"] as Dictionary)["-5"] = {"player_slot": -5, "accepted_quests": {}}
	neg_slot_snap["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(neg_slot_snap))
	var r_neg_slot_snap := dir_b.from_dict(neg_slot_snap)

	var bad_eng := _BeatEngine.new(catalog, 1)
	var r_bad_eng := bad_eng.from_dict({"format": "realm-m5-beat-engine", "version": 1, "quests": {"q_1": "BAD"}})

	var r_neg_join := dir_b.join_player(-1, 1001)
	var r_dup_join := dir_b.join_player(0, 1001)
	var r_bad_setl := dir_b.join_player(2, 999999)
	var r_bad_stress := dir_b.set_world_stress({"famine": -0.5})
	var r_nan_cfg := dir_b.configure({"density": NAN})
	var act_b := dir_b.beat_engine.get_quests_by_state("active")
	var r_bad_choice := {"ok": false}
	if not act_b.is_empty():
		var test_qid := String(act_b[0]["quest_id"])
		dir_b.join_player(3, 1001, "Probe")
		dir_b.accept_quest(3, test_qid)
		r_bad_choice = dir_b.resolve_quest_branch(3, test_qid, "nonexistent_choice_xyz")
		dir_b.leave_player(3)

	var adv_ok := (not bool(r_mal_json["ok"])) \
		and (not bool(r_empty["ok"])) \
		and (not bool(r_tamper["ok"])) and String(r_tamper.get("error", "")).find("checksum") != -1 \
		and (not bool(r_bad_fmt["ok"])) \
		and (not bool(r_bad_slot["ok"])) \
		and (not bool(r_neg_slot_snap["ok"])) \
		and (not r_bad_eng) \
		and (not bool(r_neg_join["ok"])) \
		and (not bool(r_dup_join["ok"])) \
		and (not bool(r_bad_setl["ok"])) \
		and (not bool(r_bad_stress["ok"])) \
		and (not bool(r_nan_cfg["ok"])) \
		and (not bool(r_bad_choice["ok"])) \
		and dir_b.slot_hash(0) == dir_a.slot_hash(0)
	_check("Q5", adv_ok,
		"Adversarial hardening (13 attack vectors): malformed JSON, tampered checksum, bad format, non-Dict/negative slot snapshots, negative/dup/unknown slot joins, NaN knob, negative stress & invalid choice all rejected cleanly (guard_pre=%s)" % guard_hash_before)

	# Regression Q5.3: Lossless signed int64 (> 9e15 & negative int64) JSON round-trip fidelity
	var hex_ok := true
	for x: int in [0, 1, -1, 9007199254740993, 8152386140832988911, -7046029254386353131, 9223372036854775807, -9223372036854775807 - 1]:
		var bk := _Rng.from_hex64(_Rng.to_hex64(x))
		if not bool(bk["ok"]) or int(bk["value"]) != x:
			hex_ok = false
	var int64_rt_ok := hex_ok
	for s64: int in [8152386140832988911, -7046029254386353131]:
		var d64_a := _Director.new(catalog, s64)
		d64_a.next_situation_id = 9007199254740997
		var huge_slot := 9007199254741234
		d64_a.join_player(huge_slot, 1001, "Highborn")
		var sp64 := d64_a.try_spawn_situation("succession", 1001, "the_last_heir")
		var q64_id := String((sp64["quest"] as Dictionary)["quest_id"])
		d64_a.accept_quest(huge_slot, q64_id)
		d64_a.resolve_quest_branch(huge_slot, q64_id, "broker_accord")
		var h64_pre := d64_a.state_hash()
		var sh64_pre := d64_a.slot_hash(huge_slot)
		var d64_b := _Director.new(catalog, 1)
		var lr64 := d64_b.load_json(d64_a.save_json())
		if not bool(lr64["ok"]) or d64_b.world_seed != s64 or d64_b.beat_engine.world_seed != s64 or d64_b.next_situation_id != d64_a.next_situation_id or d64_b.state_hash() != h64_pre or d64_b.slot_hash(huge_slot) != sh64_pre:
			int64_rt_ok = false
	_check("Q5", int64_rt_ok,
		"Lossless int64 (> 9e15 & negative) JSON round-trip: hex64 edge values, world_seed, next_situation_id & huge player_slot preserved bit-identically")

	# Regression Q5.4: Config atomicity, strict numeric types, negative/unknown spawn IDs, 0-cap/0-settlements, RNG NaN/Inf safety
	var atom_eng := _BeatEngine.new(catalog, 7)
	var orig_cs := atom_eng.clock_speed
	var r_eng_part := atom_eng.configure_knobs({"clock_speed": 2.5, "twist_rate": NAN})
	var atom_dir := _Director.new(catalog, 7)
	var atom_pre := atom_dir.state_hash()
	var r_dir_part := atom_dir.configure({"valley_concurrent_cap": 12, "dark_events": 2.5, "clock_speed": NAN})
	var r_str_dens := atom_dir.configure({"density": "abc"})
	var r_cap0_cfg := atom_dir.configure({"valley_concurrent_cap": 0})
	var r_str_stress := atom_dir.set_world_stress({"famine": "bad"})
	var r_neg_setl_sp := atom_dir.try_spawn_situation("shortage", -5)
	var nsid_pre := atom_dir.next_situation_id
	var r_bad_tpl_sp := atom_dir.try_spawn_situation("feud", 1001, "nonexistent_tpl_xyz")
	var r_bad_tw_sp := atom_dir.try_spawn_situation("debt", 1001, "old_debt_old_wound", "nonexistent_twist_xyz")
	var nsid_unleaked := atom_dir.next_situation_id == nsid_pre
	var r_bad_st_mat := atom_eng.materialize_quest({"id": 77, "kind_token": "shortage", "place": 1001, "state_token": "bogus"}, {"settlement_names": {1001: "Draidor"}}, 1440)
	var r_nan_st_mat := atom_eng.materialize_quest({"id": 78, "kind_token": "shortage", "place": 1001, "stakes": NAN}, {"settlement_names": {1001: "Draidor"}}, 1440)
	var q_ok_tick := atom_eng.materialize_quest({"id": 79, "kind_token": "shortage", "place": 1001}, {"settlement_names": {1001: "Draidor"}}, 1440)
	var r_nan_tick := atom_eng.tick_quest(String(q_ok_tick["quest_id"]), 1440 * 2, NAN)
	var dir_zero_setl := _Director.new(catalog, 55)
	dir_zero_setl._settlements.clear()
	var sp_zero_setl := dir_zero_setl.try_spawn_situation()
	var rep_zero_setl := dir_zero_setl.simulate_valley_days(5, 3)
	var rng_safe := _Rng.draw_bell(1, 1, _Rng.STREAM_QST_BEAT, 1, NAN, 0) == 0.0 and _Rng.draw_bell(1, 1, _Rng.STREAM_QST_BEAT, 1, INF, 0) == 0.0
	for k in 25:
		if _Rng.pick_weighted_index([NAN, 10.0, INF], 1, k, _Rng.STREAM_QST_BEAT, k, 0) != 1:
			rng_safe = false
	var edge_ok := (not bool(r_eng_part["ok"])) and atom_eng.clock_speed == orig_cs \
		and (not bool(r_dir_part["ok"])) and atom_dir.state_hash() == atom_pre \
		and (not bool(r_str_dens["ok"])) and (not bool(r_cap0_cfg["ok"])) and (not bool(r_str_stress["ok"])) \
		and (not bool(r_neg_setl_sp["ok"])) and (not bool(r_bad_tpl_sp["ok"])) and (not bool(r_bad_tw_sp["ok"])) and nsid_unleaked \
		and r_bad_st_mat.is_empty() and r_nan_st_mat.is_empty() and (not bool(r_nan_tick["ok"])) \
		and (not bool(sp_zero_setl["ok"])) and String(sp_zero_setl.get("blocked_by", "")) == "no_settlements" and int(rep_zero_setl["total_spawned"]) == 0 \
		and rng_safe
	_check("Q5", edge_ok,
		"Edge-case hardening: atomic configure/stress, strict numeric typing, negative/unknown spawn IDs (0 ID leak), 0-settlements sim & NaN/Inf RNG safety all verified")

	# Regression Q5.5: Deep crafted valid-checksum from_dict() schema validation
	var resign := func(d: Dictionary) -> Dictionary:
		d.erase("state_hash_hex")
		d["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(d))
		return d
	var deep_guard_pre := dir_b.state_hash()
	var deep_ok := true
	for mut in [
		["valley_concurrent_cap", 0], ["gore_tier", "bogus"], ["dark_events_knob", -5.0],
		["last_kind_spawn_day", "NOT_A_DICT"], ["nudge_counts", "NOT_A_DICT"], ["recent_kind_history", ["BAD"]],
	]:
		var dd: Dictionary = JSON.parse_string(saved_json)
		dd[String(mut[0])] = mut[1]
		if bool(dir_b.from_dict(resign.call(dd))["ok"]):
			deep_ok = false
	var d_bad_exp: Dictionary = JSON.parse_string(saved_json)
	((d_bad_exp["player_slots"] as Dictionary)["0"] as Dictionary)["exposed_quests"] = "BAD"
	if bool(dir_b.from_dict(resign.call(d_bad_exp))["ok"]):
		deep_ok = false
	var valid_ed := dir_b.beat_engine.to_dict()
	var first_qid := String((valid_ed["quests"] as Dictionary).keys()[0])
	var test_be := _BeatEngine.new(catalog, 1)
	for bmut in [["current_beat_idx", -5], ["resolution_options", "BAD"], ["surfaces", "BAD"], ["situation_kind", "unknown_kind"]]:
		var ed_copy := valid_ed.duplicate(true)
		((ed_copy["quests"] as Dictionary)[first_qid] as Dictionary)[String(bmut[0])] = bmut[1]
		if test_be.from_dict(ed_copy):
			deep_ok = false
	deep_ok = deep_ok and dir_b.state_hash() == deep_guard_pre
	_check("Q5", deep_ok,
		"Deep checksummed from_dict() hardening: 11 crafted schema/range/type corruptions rejected cleanly with 0 crashes & 0 state mutation")

	_metrics["save_load"] = {
		"mid_run_hash": pre_state_hash,
		"forward_15d_hash": dir_a.state_hash(),
		"slot0_hash": pre_s0_hash,
		"slot1_hash": pre_s1_hash,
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
					if fname == "test_m5_quests_director.gd" and (ln.find("[r'") != -1 or ln.find("singleton_patterns") != -1 or ln.find("rng_patterns") != -1):
						continue
					for rp: Array in regs:
						if (rp[0] as RegEx).search(ln):
							hits.append("%s:%d (%s)" % [full, i + 1, String(rp[1])])
		fname = d.get_next()
	d.list_dir_end()
