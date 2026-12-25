extends SceneTree
## M7 Track 2 — Crafting (`simple` Mode Forging & Cooking), Court Trials, Disguise & Identity Recognition,
## Crime Organisations & The Fence Automated Headless Gate Suite (`CC1`..`CC6`).
## Run:
##   godot --headless --import --path spikes/m7_craft_crime
##   godot --headless --path spikes/m7_craft_crime --script res://tests/test_m7_craft_crime.gd
## Exit code = number of failed checks (0 = PASS).

const SINGLETON_PATTERNS := [
	[r'static var (the_)?player\b', "a static player variable"],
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

const UNSEEDED_RNG_PATTERNS := [
	[r'\brandf\s*\(', "raw randf()"],
	[r'\brandi\s*\(', "raw randi()"],
	[r'\brandfn\s*\(', "raw randfn()"],
	[r'\brandf_range\s*\(', "raw randf_range()"],
	[r'\brandi_range\s*\(', "raw randi_range()"],
	[r'\brandomize\s*\(', "raw randomize()"],
	[r'\bRandomNumberGenerator\b', "RandomNumberGenerator instead of counter-based CcRng"],
]

var checks: Array[Dictionary] = []
var metrics: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func check(gate: String, ok: bool, msg: String) -> void:
	checks.append({gate = gate, ok = ok, msg = msg})
	print(("  [PASS] " if ok else "  [FAIL] ") + "[%s] %s" % [gate, msg])


func _run() -> void:
	print("=== M7 TRACK 2: CRAFTING (SIMPLE MODE), TRIALS, DISGUISE & UNDERWORLD GATES ===")
	var t0 := Time.get_ticks_msec()

	var data := CcData.new()
	var integ := data.validate_integrity()
	check("DATA", bool(integ.ok), "Loaded real repo data/crafting + combat + cultures + dialogue JSONs (%s)" % JSON.stringify(integ.counts))

	_gate_cc1_simple_forging_and_cooking(data)
	_gate_cc2_court_trials(data)
	_gate_cc3_disguise_and_recognition()
	_gate_cc4_crime_organisations_and_fence()
	_gate_cc5_multiplayer_isolation_and_lint(data)
	var master_hash_hex := _gate_cc6_save_load_and_hardening(data)

	var fails := 0
	for c: Dictionary in checks:
		if not bool(c.ok):
			fails += 1
	var elapsed := Time.get_ticks_msec() - t0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))
	var out_f := FileAccess.open("res://results/m7_craft_crime_gates.json", FileAccess.WRITE)
	if out_f:
		out_f.store_string(JSON.stringify({
			total = checks.size(),
			passed = checks.size() - fails,
			failed = fails,
			elapsed_ms = elapsed,
			master_hash_hex = master_hash_hex,
			metrics = metrics,
			checks = checks,
		}, "  ") + "\n")
	print("M7_CRAFT_CRIME_HASH=%s" % master_hash_hex)
	print("M7 CRAFT & CRIME GATES: %s (%d/%d passed, %d ms)" % [
		"PASS" if fails == 0 else "FAIL", checks.size() - fails, checks.size(), elapsed])
	quit(fails)


# ==============================================================================
# Gate CC1: simple-Mode Forging (Hammer Timing & Heat Window) & Cooking Proof
# ==============================================================================
func _gate_cc1_simple_forging_and_cooking(data: CcData) -> void:
	print("-- Gate CC1: simple-Mode Forging & Cooking Proof (+ Negative Controls) --")
	var sim := SimpleCraftSim.new(data, 7701)

	# 1A. Perfect-timed forging inside [work_c_lo, work_c_hi] with reheat cycle & oil quench
	var s_good := sim.start_forge_session(0, {
		material_id = "ferrous.steel",
		base_id = "wpn.blade.arming",
		station_id = "st.forge",
		heat_source_id = "hs.charcoal",
		quench_id = "oil",
		temper_id = "straw",
		bellows = true,
		skill = 55.0,
		tool_q = 0.65,
		target_strikes = 5,
	}, 100)
	var h1 := sim.step_forge(0, 7.5, "heat")   # Heat steel into [850, 1150] C window
	var st1 := sim.hammer_strike(0, 0.50)      # perfect
	var st2 := sim.hammer_strike(0, 0.52)      # perfect
	var st3 := sim.hammer_strike(0, 0.46)      # perfect
	# Cool on anvil then reheat to keep inside work window!
	sim.step_forge(0, 6.0, "anvil")
	var rh := sim.step_forge(0, 5.0, "reheat")
	var st4 := sim.hammer_strike(0, 0.54)      # perfect
	var st5 := sim.hammer_strike(0, 0.48)      # perfect
	var fin_good := sim.quench_and_finish(0, "oil", "straw")

	# 1B. Mistimed / cold forging (strikes below 850 C + missed/grazed gauge)
	var s_cold := sim.start_forge_session(1, {
		material_id = "ferrous.steel",
		base_id = "wpn.blade.arming",
		station_id = "st.forge",
		heat_source_id = "hs.charcoal",
		quench_id = "oil",
		temper_id = "straw",
		bellows = true,
		skill = 55.0,
		tool_q = 0.65,
		target_strikes = 5,
	}, 100)
	sim.step_forge(1, 2.0, "heat")             # Under-heated (~470 C < 850 C!)
	var cs1 := sim.hammer_strike(1, 0.08)      # miss + cold
	var cs2 := sim.hammer_strike(1, 0.92)      # miss + cold
	var cs3 := sim.hammer_strike(1, 0.22)      # graze + cold
	var cs4 := sim.hammer_strike(1, 0.85)      # miss + cold
	var cs5 := sim.hammer_strike(1, 0.12)      # miss + cold
	var fin_cold := sim.quench_and_finish(1, "oil", "straw")

	var gi: Dictionary = fin_good.get("item", {})
	var ci: Dictionary = fin_cold.get("item", {})
	var forge_mono := (
		bool(s_good.ok) and bool(s_cold.ok) and bool(h1.in_heat_window) and bool(rh.in_heat_window)
		and bool(fin_good.ok) and bool(fin_cold.ok)
		and String(st1.strike.grade) == "perfect" and String(cs1.strike.grade) == "miss" and String(cs3.strike.grade) == "graze"
		and int(gi.strikes_in_window) == 5 and int(ci.strikes_in_window) == 0 and int(gi.reheat_count) == 1
		and float(gi.hammer_precision_score) > float(ci.hammer_precision_score) + 0.65
		and int(gi.quality_u8) > int(ci.quality_u8) + 40
		and float(gi.hardness) > float(ci.hardness)
		and int(gi.durability_hits) > int(ci.durability_hits) + 80
		and float(gi.light_damage) > float(ci.light_damage)
	)
	check("CC1", forge_mono,
		"Forging simple mode monotonic: warm/perfect (prec=%.3f, q=%d %s, hard=%.3f, dmg=%.1f, dur=%d, reheats=%d) > cold/miss (prec=%.3f, q=%d %s, hard=%.3f, dmg=%.1f, dur=%d)" % [
			float(gi.get("hammer_precision_score", 0.0)), int(gi.get("quality_u8", 0)), String(gi.get("band", "")),
			float(gi.get("hardness", 0.0)), float(gi.get("light_damage", 0.0)), int(gi.get("durability_hits", 0)), int(gi.get("reheat_count", 0)),
			float(ci.get("hammer_precision_score", 0.0)), int(ci.get("quality_u8", 0)), String(ci.get("band", "")),
			float(ci.get("hardness", 0.0)), float(ci.get("light_damage", 0.0)), int(ci.get("durability_hits", 0))])

	# 1C. Quench progression check across all 5 requested media (air < tallow < oil < water < brine on hardness)
	var q_hard := {}
	for qm: String in ["air", "tallow", "oil", "water", "brine"]:
		sim.start_forge_session(2, {
			material_id = "ferrous.steel", base_id = "wpn.blade.arming",
			station_id = "st.forge", heat_source_id = "hs.charcoal",
			quench_id = qm, temper_id = "none", bellows = true, skill = 60.0, tool_q = 0.6, target_strikes = 3,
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
	check("CC1", quench_ok, "Quench severity hardness ordering: air(%.3f) < tallow(%.3f) < oil(%.3f) < water(%.3f) < brine(%.3f)" % [
		float(q_hard["air"]), float(q_hard["tallow"]), float(q_hard["oil"]), float(q_hard["water"]), float(q_hard["brine"])])

	# 1D. Cooking simple mode: early pull -> underdone (no buffs, raw tox), sweet spot + stir -> done (buffs!), late -> burnt (char, high bitter, no buffs)
	var cook_spec := {
		template_id = "dish.stew",
		method_id = "cook.boil",
		station_id = "st.kitchen",
		heat_source_id = "hs.wood_fire",
		eater_culture = "clanfolk",
		skill = 60.0,
		ingredients = [
			{id = "meat.game", share = 0.50},
			{id = "root_veg", share = 0.30},
			{id = "spice.hot", share = 0.20},
		],
	}
	# Early pull -> underdone
	sim.start_cook_session(0, cook_spec, 200)
	sim.step_cook(0, 3.0, 0.65)
	var pull_under := sim.pull_dish(0, 20.0, "crock")
	var du: Dictionary = pull_under.get("dish", {})

	# Sweet spot + stir -> done with buffs!
	sim.start_cook_session(0, cook_spec, 210)
	sim.step_cook(0, 7.0, 0.65)
	var stir_r := sim.stir_pot(0)
	sim.step_cook(0, 8.0, 0.65)
	var pull_done := sim.pull_dish(0, 20.0, "crock")
	var dd: Dictionary = pull_done.get("dish", {})

	# Late pull (unstirred high heat) -> burnt!
	sim.start_cook_session(0, cook_spec, 220)
	for _k in 6:
		sim.step_cook(0, 6.0, 1.0)
	var pull_burnt := sim.pull_dish(0, 20.0, "crock")
	var db: Dictionary = pull_burnt.get("dish", {})

	var done_buff_ids: Array[String] = []
	for b_v: Variant in (dd.get("buffs", []) as Array):
		done_buff_ids.append(String((b_v as Dictionary).id))
	var cook_ok := (
		bool(pull_under.ok) and bool(pull_done.ok) and bool(stir_r.ok) and bool(pull_burnt.ok)
		and String(du.doneness) == "underdone" and (du.buffs as Array).is_empty()
		and String(dd.doneness) == "done" and done_buff_ids.has("buff.fed") and done_buff_ids.has("buff.warming")
		and String(db.doneness) == "burnt" and bool(db.charred) and (db.buffs as Array).is_empty()
		and float(dd.nutrition) > float(db.nutrition)
		and float((db.flavours as Dictionary).bitter) > float((dd.flavours as Dictionary).bitter) + 0.30
		and float(du.toxicity) > float(dd.toxicity)
		and int(dd.quality_u8) > int(du.quality_u8) and int(dd.quality_u8) > int(db.quality_u8)
	)
	check("CC1", cook_ok,
		"Cooking simple mode timing: underdone(q=%d, tox=%.2f, buffs=%d) < done(q=%d, nutr=%.2f, buffs=%s) > burnt(q=%d, nutr=%.2f, bit=%.2f, char=%s)" % [
			int(du.get("quality_u8", 0)), float(du.get("toxicity", 0.0)), (du.get("buffs", []) as Array).size(),
			int(dd.get("quality_u8", 0)), float(dd.get("nutrition", 0.0)), "+".join(done_buff_ids),
			int(db.get("quality_u8", 0)), float(db.get("nutrition", 0.0)), float((db.get("flavours", {}) as Dictionary).get("bitter", 0.0)), str(db.get("charred", false))])

	# 1E. Live oscillating hammer gauge grades all 4 tiers (perfect, good, graze, miss) deterministically
	var g_perf := SimpleCraftSim.evaluate_timing_gauge(0.50)
	var g_good := SimpleCraftSim.evaluate_timing_gauge(0.61)
	var g_graze := SimpleCraftSim.evaluate_timing_gauge(0.74)
	var g_miss := SimpleCraftSim.evaluate_timing_gauge(0.92)
	check("CC1",
		String(g_perf.grade) == "perfect" and String(g_good.grade) == "good"
		and String(g_graze.grade) == "graze" and String(g_miss.grade) == "miss"
		and float(g_perf.timing_score) > float(g_good.timing_score)
		and float(g_good.timing_score) > float(g_graze.timing_score)
		and float(g_graze.timing_score) > float(g_miss.timing_score),
		"Hammer timing gauge strict grade ordering: perfect(%.2f) > good(%.2f) > graze(%.2f) > miss(%.2f)" % [
			float(g_perf.timing_score), float(g_good.timing_score), float(g_graze.timing_score), float(g_miss.timing_score)])

	# 1F. Negative controls: invalid slot, unknown material, illegal station+heat, strike outside active session, NaN gauge, unknown ingredient
	var neg_slot := sim.start_forge_session(-1, {material_id = "ferrous.steel"}, 100)
	var neg_mat := sim.start_forge_session(0, {material_id = "mythril.fake"}, 100)
	var neg_nonmetal := sim.start_forge_session(0, {material_id = "wood.oak"}, 100)
	var neg_pair := sim.start_forge_session(0, {material_id = "ferrous.bog", station_id = "st.forge", heat_source_id = "hs.peat"}, 100)
	var neg_strike := sim.hammer_strike(99, 0.5)
	var neg_quench := sim.quench_and_finish(99, "oil", "straw")
	var neg_ing := sim.start_cook_session(0, {template_id = "dish.stew", method_id = "cook.boil", station_id = "st.kitchen", heat_source_id = "hs.wood_fire", ingredients = ["fake.root"]}, 100)
	var neg_pull := sim.pull_dish(99)
	var neg_ok := (
		not bool(neg_slot.ok) and not bool(neg_mat.ok) and not bool(neg_nonmetal.ok) and not bool(neg_pair.ok)
		and not bool(neg_strike.ok) and not bool(neg_quench.ok) and not bool(neg_ing.ok) and not bool(neg_pull.ok)
	)
	check("CC1", neg_ok, "Negative controls rejected cleanly (bad slot/material/non-metal/illegal st.forge+hs.peat/strike without session/bad ingredient)")

	# 1G. Skeptical regression checks: NaN gauge/spoilage, negative override (-0.5), double-quench/pull, bellows=false guard, tiny share NaN guard, cook window inversion
	var g_nan := SimpleCraftSim.evaluate_timing_gauge(NAN)
	var gp_nan := SimpleCraftSim.gauge_pos_at(NAN)
	var sp_bad := (
		bool(sim.compute_spoilage(NAN, 1.0).ok) or bool(sim.compute_spoilage(0.0, 1.0).ok)
		or bool(sim.compute_spoilage(2.0, -1.0).ok) or bool(sim.compute_spoilage(2.0, 1.0, 500.0).ok)
	)
	sim.start_forge_session(9, {material_id = "ferrous.steel", bellows = false}, 150)
	sim.step_forge(9, 7.0, "heat")
	var neg_bel := sim.step_forge(9, 2.0, "bellows")
	var neg_ov := sim.hammer_strike(9, -0.5)
	var ok_st := sim.hammer_strike(9, 0.50)
	var ok_q := sim.quench_and_finish(9)
	var dbl_q := sim.quench_and_finish(9)
	var after_st := sim.hammer_strike(9, 0.50)

	sim.start_cook_session(9, {template_id = "dish.stew", method_id = "cook.ferment", station_id = "st.kitchen", heat_source_id = "hs.wood_fire"}, 160)
	var tiny_sh := sim.add_cook_ingredient(9, "root_veg", 0.00001)
	var ferm_add := sim.add_cook_ingredient(9, "meat.game", 1.0)
	var ferm_sess := sim.get_cook_session(9)
	var bad_amb := sim.pull_dish(9, 500.0, "open")
	var ok_pull := sim.pull_dish(9, 20.0, "open")
	var dbl_pull := sim.pull_dish(9, 20.0, "open")
	var cc1_reg := (
		not is_nan(float(g_nan.timing_score)) and not is_nan(gp_nan) and not sp_bad
		and not bool(neg_bel.ok) and not bool(neg_ov.ok) and bool(ok_st.ok) and bool(ok_q.ok)
		and not bool(dbl_q.ok) and not bool(after_st.ok)
		and not bool(tiny_sh.ok) and bool(ferm_add.ok)
		and float(ferm_sess.cook_lo_c) <= float(ferm_sess.cook_hi_c)
		and not bool(bad_amb.ok) and bool(ok_pull.ok) and not bool(dbl_pull.ok)
	)
	check("CC1", cc1_reg, "Crafting hardening regressions passed (NaN gauge/spoilage, neg override, bellows=false, double-quench/pull, tiny-share NaN guard, non-inverted cook window)")

	metrics["forge_warm_q"] = int(gi.quality_u8)
	metrics["forge_cold_q"] = int(ci.quality_u8)
	metrics["forge_warm_dur"] = int(gi.durability_hits)
	metrics["forge_cold_dur"] = int(ci.durability_hits)
	metrics["cook_done_q"] = int(dd.quality_u8)
	metrics["cook_burnt_q"] = int(db.quality_u8)


# ==============================================================================
# Gate CC2: Court Trials System Proof (+ Negative Controls)
# ==============================================================================
func _gate_cc2_court_trials(data: CcData) -> void:
	print("-- Gate CC2: Court Trials Proof (Witnesses, Patron, Honest vs Greedy Bribe + Neg Controls) --")
	var tsim := TrialSim.new(data, 7702)
	tsim.ensure_slot(0, 500, 10)
	tsim.ensure_slot(1, 500, 10)
	tsim.ensure_slot(2, 500, 10)
	tsim.ensure_slot(3, 500, 10)
	tsim.ensure_slot(4, 500, 10) # Clean zero-bounty control slot!

	var honest_judge := {judge_id = 101, name = "Magistrate Aldwin", culture_id = "hearthfolk", honest = 80, cruel = 25, greedy = -40, lawful = 70}
	var greedy_judge := {judge_id = 102, name = "Magistrate Vane", culture_id = "imperial", honest = -55, cruel = 10, greedy = 85, lawful = -20}

	# 2A. Strong direct eyewitness (hops=0) + physical evidence convicts cleanly to gaol_sentence (and extreme arson+murder -> exiled_outlaw!)
	tsim.record_crime(0, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 0, confidence = 240, traced = true, bounty_delta = 140, witness_ids = [201, 202], tick = 500})
	var bt0 := tsim.begin_trial(0, "harrow_watch", honest_judge, [
		{witness_id = 201, name = "Watchman Hal", hops = 0, confidence = 240, credibility = 1.0},
		{witness_id = 202, name = "Baker Maren", hops = 0, confidence = 220, credibility = 1.0},
	], [{item_id = "stolen_silver_cup", label = "Stolen Silver Cup", weight = 12.0}], "arrested", 510)
	var rv0 := tsim.resolve_trial(0)
	var d0: Dictionary = rv0.get("docket", {})
	check("CC2", bool(bt0.ok) and bool(rv0.ok) and String(d0.verdict) == "gaol_sentence" and int(d0.gaol_days) >= 3 and int(d0.post_bounty_cp) == 0 and not bool(d0.post_wanted),
		"Strong hops=0 eyewitnesses + evidence convict cleanly to gaol_sentence (score=%.1f, gaol=%d d, post_bounty=%d, rep=%d)" % [
			float(d0.get("final_score", 0.0)), int(d0.get("gaol_days", 0)), int(d0.get("post_bounty_cp", -1)), int(d0.get("post_reputation", 0))])

	# 2A-extra. Exercise remaining verdicts & defense verbs (plead_guilty -> fined, argue_alibi, demand_ordeal, extreme arson -> exiled_outlaw)
	tsim.ensure_slot(5, 500, 10)
	tsim.record_crime(5, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 0, confidence = 200, traced = true, bounty_delta = 80, tick = 512})
	tsim.begin_trial(5, "harrow_watch", honest_judge, [{witness_id = 205, hops = 0, confidence = 200}], [], "surrender", 513)
	tsim.submit_defense(5, "argue_alibi", {speech = 60.0, wits = 60.0, corroborated = false})
	tsim.submit_defense(5, "plead_guilty", {})
	var rv5 := tsim.resolve_trial(5)
	var d5: Dictionary = rv5.get("docket", {})

	tsim.ensure_slot(6, 500, 10)
	tsim.record_crime(6, {deed_kind = "Arson", faction_id = "harrow_watch", hops = 0, confidence = 250, traced = true, bounty_delta = 300, tick = 514})
	tsim.begin_trial(6, "harrow_watch", honest_judge, [
		{witness_id = 206, hops = 0, confidence = 250, credibility = 1.2},
		{witness_id = 207, hops = 0, confidence = 240, credibility = 1.1},
	], [{item_id = "oil_torch", label = "Pitch Torch", weight = 20.0}], "arrested", 515)
	var rv6 := tsim.resolve_trial(6)
	var d6: Dictionary = rv6.get("docket", {})

	tsim.ensure_slot(7, 500, 10)
	tsim.record_crime(7, {deed_kind = "Assault", faction_id = "harrow_watch", hops = 0, confidence = 210, traced = true, bounty_delta = 90, tick = 516})
	tsim.begin_trial(7, "harrow_watch", honest_judge, [{witness_id = 208, hops = 0, confidence = 210}], [], "surrender", 517)
	var ord7 := tsim.submit_defense(7, "demand_ordeal", {might = 95, vigor = 95, pious = 80})
	var rv7 := tsim.resolve_trial(7)
	var d7: Dictionary = rv7.get("docket", {})
	tsim.ensure_slot(8, 500, 10)
	tsim.record_crime(8, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 0, confidence = 225, traced = true, bounty_delta = 100, tick = 518})
	tsim.begin_trial(8, "harrow_watch", honest_judge, [{witness_id = 209, hops = 0, confidence = 225}], [{item_id = "stolen_boots", label = "Stolen Boots", weight = 8.0}], "arrested", 519)
	var rv8 := tsim.resolve_trial(8)
	var d8: Dictionary = rv8.get("docket", {})
	check("CC2",
		String(d5.verdict) == "fined" and String(d8.verdict) == "stocks_pillory"
		and String(d6.verdict) == "exiled_outlaw" and bool(d6.post_wanted)
		and bool(ord7.ok) and String(d7.verdict) == "acquitted",
		"All 5 verdicts & 6 verbs verified: plead+alibi->%s, theft->%s, arson->%s (wanted=%s), demand_ordeal->%s" % [
			String(d5.verdict), String(d8.verdict), String(d6.verdict), str(d6.post_wanted), String(d7.verdict)])

	# 2B. Discrediting hearsay witness (hops=1) + invoking faction patron reduces/acquits cleanly!
	tsim.record_crime(1, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 1, confidence = 140, traced = true, bounty_delta = 90, witness_ids = [301], tick = 520})
	tsim.begin_trial(1, "harrow_watch", honest_judge, [
		{witness_id = 301, name = "Tavern Gossip", hops = 1, confidence = 140, distortion = 55, credibility = 0.8},
	], [{item_id = "muddy_cloak", label = "Muddy Cloak", weight = 8.0}], "surrender", 525)
	var ch1 := tsim.submit_defense(1, "challenge_witness", {witness_id = 301, speech = 65.0})
	var pat1 := tsim.submit_defense(1, "invoke_faction_patron", {patron_faction = "merchant_guild", patron_standing = 75, patron_rank = 3, influence = 0.9})
	var rv1 := tsim.resolve_trial(1)
	var d1: Dictionary = rv1.get("docket", {})
	check("CC2", bool(ch1.ok) and bool(ch1.succeeded) and bool(pat1.ok) and bool(pat1.succeeded) and bool(rv1.ok) and String(d1.verdict) == "acquitted" and int(d1.post_bounty_cp) == 0,
		"Discredited hearsay (hops=1) + faction patron acquits cleanly: verdict=%s (score=%.1f, rep=%d)" % [
			String(d1.get("verdict", "")), float(d1.get("final_score", 0.0)), int(d1.get("post_reputation", 0))])

	# 2C. Bribing an HONEST judge backfires with bribery_charge (+bounty & harsher verdict), while bribing a GREEDY judge shifts verdict to acquitted!
	tsim.record_crime(2, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 0, confidence = 220, traced = true, bounty_delta = 100, witness_ids = [401], tick = 530})
	tsim.begin_trial(2, "harrow_watch", honest_judge, [
		{witness_id = 401, name = "Stallkeeper", hops = 0, confidence = 220, credibility = 1.0},
	], [{item_id = "marked_coin", label = "Marked Purse", weight = 10.0}], "surrender", 535)
	var br_hon := tsim.submit_defense(2, "bribe_magistrate", {coin_offered = 120})
	var rv_hon := tsim.resolve_trial(2)
	var dh: Dictionary = rv_hon.get("docket", {})

	tsim.record_crime(3, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 0, confidence = 220, traced = true, bounty_delta = 100, witness_ids = [401], tick = 530})
	tsim.begin_trial(3, "harrow_watch", greedy_judge, [
		{witness_id = 401, name = "Stallkeeper", hops = 0, confidence = 220, credibility = 1.0},
	], [{item_id = "marked_coin", label = "Marked Purse", weight = 10.0}], "surrender", 535)
	var br_grd := tsim.submit_defense(3, "bribe_magistrate", {coin_offered = 120})
	var rv_grd := tsim.resolve_trial(3)
	var dg: Dictionary = rv_grd.get("docket", {})

	check("CC2",
		bool(br_hon.ok) and not bool(br_hon.succeeded) and bool(br_hon.bribery_charge) and bool(dh.bribery_charge)
		and bool(br_grd.ok) and bool(br_grd.succeeded) and bool(br_grd.bribe_accepted) and String(dg.verdict) == "acquitted"
		and float(dh.final_score) > float(dg.final_score) + 45.0,
		"Bribe divergence: Honest judge BACKFIRED (bribery_charge=%s, verdict=%s, score=%.1f) vs Greedy judge ACCEPTED (verdict=%s, score=%.1f, paid=%d cp)" % [
			str(dh.get("bribery_charge", false)), String(dh.get("verdict", "")), float(dh.get("final_score", 0.0)),
			String(dg.get("verdict", "")), float(dg.get("final_score", 0.0)), int(dg.get("bribe_paid_cp", 0))])

	# 2D. Negative control: trial on clean zero-bounty Slot 4 rejected cleanly + invalid defense verb rejected
	var neg_clean := tsim.begin_trial(4, "harrow_watch", honest_judge, [], [], "surrender", 540)
	var neg_verb := tsim.submit_defense(4, "bribe_magistrate", {coin_offered = 50})
	var neg_bad_judge := tsim.begin_trial(4, "harrow_watch", {judge_id = 1, honest = 999}, [], [], "arrested", 540)
	check("CC2", not bool(neg_clean.ok) and String(neg_clean.error) == "no_active_charges" and not bool(neg_verb.ok) and not bool(neg_bad_judge.ok),
		"Negative controls: clean zero-bounty slot rejected (%s), inactive defense & invalid judge trait rejected" % String(neg_clean.error))

	# 2E. Skeptical regression checks: wrong-typed witness_ids, zero mutate-on-fail, bounty overflow, verb spam, double-verdict, cross-jurisdiction preservation
	var t_reg := TrialSim.new(data, 7799)
	var th_pre := t_reg.state_hash()
	var bad_wids := t_reg.record_crime(77, {deed_kind = "Theft", witness_ids = "not_array"})
	var bad_empty := t_reg.record_crime(77, {deed_kind = "", faction_id = "", bounty_delta = 50})
	var bad_ov := t_reg.record_crime(77, {deed_kind = "Theft", faction_id = "town_A", bounty_delta = CcRng.INT64_MAX})
	var zero_mut := (t_reg.state_hash() == th_pre)

	t_reg.ensure_slot(0, 500, 10)
	t_reg.record_crime(0, {deed_kind = "Theft", faction_id = "town_A", hops = 0, confidence = 220, bounty_delta = 100, tick = 1})
	t_reg.record_crime(0, {deed_kind = "Theft", faction_id = "town_B", hops = 0, confidence = 220, bounty_delta = 120, tick = 2})
	var bad_cul := t_reg.begin_trial(0, "town_A", {judge_id = 1, name = "J", culture_id = "mars_fake"}, [], [], "arrested", 3)
	var bad_wit := t_reg.begin_trial(0, "town_A", honest_judge, [{witness_id = -2, hops = -1, confidence = 999, credibility = -1.0}], [], "arrested", 3)
	var bad_cross := t_reg.begin_trial(0, "town_C", honest_judge, [], [], "surrender", 3)
	var ok_a := t_reg.begin_trial(0, "town_A", honest_judge, [{witness_id = 10, hops = 0, confidence = 220}], [], "surrender", 4)
	var al1 := t_reg.submit_defense(0, "argue_alibi", {speech = 70.0, wits = 70.0, corroborated = true})
	var al2 := t_reg.submit_defense(0, "argue_alibi", {speech = 70.0, wits = 70.0, corroborated = true})
	var ch_w1 := t_reg.submit_defense(0, "challenge_witness", {witness_id = 10, speech = 70.0})
	var ch_w2 := t_reg.submit_defense(0, "challenge_witness", {witness_id = 10, speech = 70.0})
	var pat_oob := t_reg.submit_defense(0, "invoke_faction_patron", {patron_standing = 9999, patron_rank = 99, influence = 5.0})
	var rv_a := t_reg.resolve_trial(0)
	var rv_a2 := t_reg.resolve_trial(0)
	var st_a := t_reg.get_slot_status(0)
	var cc2_reg := (
		not bool(bad_wids.ok) and not bool(bad_empty.ok) and not bool(bad_ov.ok) and zero_mut
		and not bool(bad_cul.ok) and not bool(bad_wit.ok) and not bool(bad_cross.ok)
		and bool(ok_a.ok) and bool(al1.ok) and not bool(al2.ok)
		and bool(ch_w1.ok) and not bool(ch_w2.ok) and not bool(pat_oob.ok)
		and bool(rv_a.ok) and not bool(rv_a2.ok)
		and int(st_a.bounty_cp) == 120 and bool(st_a.wanted)
	)
	check("CC2", cc2_reg, "Trial hardening regressions passed (zero-crash bad witness_ids, zero mutate-on-fail, overflow/spam/double-verdict guards, cross-jurisdiction bounty preserved)")

	metrics["trial_convict_verdict"] = String(d0.verdict)
	metrics["trial_patron_verdict"] = String(d1.verdict)
	metrics["trial_honest_bribe_verdict"] = String(dh.verdict)
	metrics["trial_greedy_bribe_verdict"] = String(dg.verdict)


# ==============================================================================
# Gate CC3: Disguise & Identity Recognition Proof (+ Negative Controls)
# ==============================================================================
func _gate_cc3_disguise_and_recognition() -> void:
	print("-- Gate CC3: Disguise & Identity Recognition Proof (+ Negative Controls) --")
	var dsim := DisguiseSim.new(7703)
	dsim.ensure_slot(0)
	dsim.set_wanted_profile(0, true, 180, 0.60, 0, [509])

	var ordinary_guard := {
		npc_id = 501, role = "guard", faction = "town_watch", rank = 1,
		distance_m = 8.0, familiarity = 0.05, is_eyewitness = false, spoke_to_npc = false, light_level = 0.85,
	}
	var eyewitness_npc := {
		npc_id = 509, role = "merchant", faction = "merchant_guild", rank = 0,
		distance_m = 2.0, familiarity = 0.80, is_eyewitness = true, spoke_to_npc = false, light_level = 0.85,
	}

	# 3A. Wanted Slot 0 WITHOUT disguise -> spotted immediately!
	var r_naked := dsim.evaluate_recognition(0, ordinary_guard, 100)
	var cn: Dictionary = r_naked.get("check", {})
	check("CC3", bool(r_naked.ok) and bool(cn.recognized) and String(cn.reason) == "no_disguise",
		"Unmasked wanted Slot 0 spotted immediately by ordinary guard (score=%.3f >= %.2f, reason=%s)" % [
			float(cn.get("recognition_score", 0.0)), DisguiseSim.RECOGNITION_THRESHOLD, String(cn.get("reason", ""))])

	# 3B. Wanted Slot 0 equips clean faction disguise -> passes ordinary townsfolk & ordinary guard cleanly!
	var eq_r := dsim.equip_disguise(0, {
		garb_faction = "town_watch", garb_culture = "hearthfolk", garb_role = "guard",
		hood_mask_cover = 0.55, badge_kind = "stolen", badge_quality = 0.85,
		integrity = 0.95, voice_accent_match = 0.90, soot_or_marks = 0.0,
	})
	var townsfolk_npc := {
		npc_id = 502, role = "townsfolk", faction = "hearthfolk", rank = 0,
		distance_m = 7.0, familiarity = 0.0, is_eyewitness = false, spoke_to_npc = false, light_level = 0.85,
	}
	var r_town := dsim.evaluate_recognition(0, townsfolk_npc, 108)
	var r_clean := dsim.evaluate_recognition(0, ordinary_guard, 110)
	var ctwn: Dictionary = r_town.get("check", {})
	var cc: Dictionary = r_clean.get("check", {})
	check("CC3", bool(eq_r.ok) and bool(r_town.ok) and not bool(ctwn.recognized) and bool(r_clean.ok) and not bool(cc.recognized) and not bool(cc.disguise_blown),
		"Clean town_watch disguise passes townsfolk (score=%.3f) & ordinary guard (score=%.3f < %.2f, concealment=%.3f, blown=%s)" % [
			float(ctwn.get("recognition_score", 0.0)), float(cc.get("recognition_score", 0.0)), DisguiseSim.RECOGNITION_THRESHOLD, float(cc.get("concealment", 0.0)), str(cc.get("disguise_blown", true))])

	# 3C. Close-up familiar eyewitness pierces the disguise & restores wanted!
	var r_eye := dsim.evaluate_recognition(0, eyewitness_npc, 120)
	var ce: Dictionary = r_eye.get("check", {})
	check("CC3", bool(r_eye.ok) and bool(ce.recognized) and bool(ce.disguise_blown) and bool(ce.wanted_active) and String(ce.reason) == "eyewitness_pierced",
		"Close-up eyewitness pierces disguise & restores wanted (score=%.3f >= %.2f, blown=%s, reason=%s)" % [
			float(ce.get("recognition_score", 0.0)), DisguiseSim.RECOGNITION_THRESHOLD, str(ce.get("disguise_blown", false)), String(ce.get("reason", ""))])

	# 3D. Fresh disguise torn to integrity 0.18 -> pierced even by ordinary guard!
	dsim.equip_disguise(0, {
		garb_faction = "town_watch", garb_culture = "hearthfolk", garb_role = "guard",
		hood_mask_cover = 0.55, badge_kind = "stolen", badge_quality = 0.85,
		integrity = 0.95, voice_accent_match = 0.90, soot_or_marks = 0.0,
	})
	dsim.damage_disguise(0, 0.77) # drops integrity to 0.18
	var close_guard := ordinary_guard.duplicate(true)
	close_guard["distance_m"] = 3.0
	var r_torn := dsim.evaluate_recognition(0, close_guard, 130)
	var ct: Dictionary = r_torn.get("check", {})
	check("CC3", bool(r_torn.ok) and bool(ct.recognized) and bool(ct.disguise_blown) and String(ct.reason) == "torn_disguise",
		"Torn disguise (integrity=%.2f) pierced by guard (score=%.3f >= %.2f, blown=%s, reason=%s)" % [
			float(ct.get("disguise_integrity", 1.0)), float(ct.get("recognition_score", 0.0)), DisguiseSim.RECOGNITION_THRESHOLD, str(ct.get("disguise_blown", false)), String(ct.get("reason", ""))])

	# 3E. Negative controls: invalid badge kind, NaN integrity, negative slot
	var neg_b := dsim.equip_disguise(0, {badge_kind = "magic_pass", integrity = 0.9})
	var neg_nan := dsim.equip_disguise(0, {integrity = NAN})
	var neg_s := dsim.evaluate_recognition(-1, ordinary_guard, 130)
	check("CC3", not bool(neg_b.ok) and not bool(neg_nan.ok) and not bool(neg_s.ok),
		"Disguise negative controls rejected cleanly (bad badge, NaN integrity, negative slot)")

	# 3F. Skeptical regression checks: zero mutate-on-fail across unjoined slots, notoriety bounds, empty garb strings, damage bounds
	var d_reg := DisguiseSim.new(7798)
	var dh_pre := d_reg.state_hash()
	var df1 := d_reg.damage_disguise(55, 0.2)
	var df2 := d_reg.clear_disguise(55)
	var df3 := d_reg.set_wanted_profile(55, true, 100, -0.5)
	var df4 := d_reg.set_wanted_profile(55, true, 100, 5.0)
	var df5 := d_reg.equip_disguise(55, {garb_faction = "", garb_role = "", integrity = 0.8})
	var df6 := d_reg.evaluate_recognition(55, {npc_id = 1, distance_m = -2.0}, 10)
	var d_zero_mut := (d_reg.state_hash() == dh_pre)
	d_reg.equip_disguise(0, {garb_faction = "town_watch", garb_role = "guard", integrity = 0.9})
	var df7 := d_reg.damage_disguise(0, 0.0)
	var df8 := d_reg.damage_disguise(0, 1.5)
	check("CC3",
		not bool(df1.ok) and not bool(df2.ok) and not bool(df3.ok) and not bool(df4.ok)
		and not bool(df5.ok) and not bool(df6.ok) and d_zero_mut and not bool(df7.ok) and not bool(df8.ok),
		"Disguise hardening regressions passed (zero mutate-on-fail on unjoined slot, notoriety/garb/damage bounds enforced)")

	metrics["disguise_naked_score"] = float(cn.recognition_score)
	metrics["disguise_clean_score"] = float(cc.recognition_score)
	metrics["disguise_eyewitness_score"] = float(ce.recognition_score)
	metrics["disguise_torn_score"] = float(ct.recognition_score)


# ==============================================================================
# Gate CC4: Crime Organisations & The Fence Proof (+ Negative Controls)
# ==============================================================================
func _gate_cc4_crime_organisations_and_fence() -> void:
	print("-- Gate CC4: Crime Organisations & The Fence Proof (+ Negative Controls) --")
	var usim := UnderworldSim.new(7704)
	usim.ensure_slot(0, 250)
	usim.ensure_slot(1, 250)

	# Register stolen heirloom #1 (to fence) and stolen heirloom #2 (to launder then sell legally!)
	usim.register_item(0, {
		item_id = "heirloom_chalice_01", name = "Alder Silver Chalice",
		base_value_cp = 200, stolen = true, stolen_from = "Lord Alder", notoriety = 0.40,
		history = ["stolen:Lord Alder"],
	})
	usim.register_item(0, {
		item_id = "heirloom_signet_02", name = "Gilded Signet Ring",
		base_value_cp = 180, stolen = true, stolen_from = "Countess Mora", notoriety = 0.50,
		history = ["stolen:Countess Mora"],
	})

	# 4A. Legitimate merchant STRICTLY REJECTS stolen=true heirloom!
	var rej := usim.sell_to_legal_merchant(0, "heirloom_chalice_01", "merchant_alric", 100)
	check("CC4", not bool(rej.ok) and String(rej.error) == "stolen_goods_rejected" and not usim.get_item(0, "heirloom_chalice_01").is_empty(),
		"Legal merchant rejected stolen heirloom cleanly (error=%s, item retained by Slot 0)" % String(rej.error))

	# 4B. Fence payout scales monotonically with guild standing & town heat!
	usim.set_standing(0, "thieves_guild", 10)
	usim.set_syndicate_heat("thieves_guild", 0.15)
	var q_low_st := usim.quote_fence(0, "thieves_guild", "heirloom_chalice_01")

	usim.set_standing(0, "thieves_guild", 70)
	var q_high_st := usim.quote_fence(0, "thieves_guild", "heirloom_chalice_01")

	usim.set_syndicate_heat("thieves_guild", 0.65)
	var q_high_heat := usim.quote_fence(0, "thieves_guild", "heirloom_chalice_01")

	# Reset to cool heat and sell heirloom #1 to The Fence!
	usim.set_syndicate_heat("thieves_guild", 0.20)
	var fence_sale := usim.sell_to_fence(0, "thieves_guild", "heirloom_chalice_01", 110)
	check("CC4",
		int(q_high_st.buy_payout_cp) > int(q_low_st.buy_payout_cp)
		and int(q_high_st.buy_payout_cp) > int(q_high_heat.buy_payout_cp)
		and bool(fence_sale.ok) and int(fence_sale.payout_cp) > 0 and usim.get_item(0, "heirloom_chalice_01").is_empty(),
		"Fence scaling & purchase: low_stand=%d cp < high_stand=%d cp > high_heat=%d cp; sold heirloom for %d cp (standing=%d, rank=%d)" % [
			int(q_low_st.buy_payout_cp), int(q_high_st.buy_payout_cp), int(q_high_heat.buy_payout_cp),
			int(fence_sale.get("payout_cp", 0)), int(fence_sale.get("standing", 0)), int(fence_sale.get("rank", 0))])

	# 4C. Laundering / Reforging Stamp Removal: clears stolen flag after cooldown, preserves hidden provenance, legal merchant NOW accepts!
	var l_start := usim.start_launder_item(0, "thieves_guild", "heirloom_signet_02", 120)
	var l_early := usim.collect_laundered_item(0, "thieves_guild", "heirloom_signet_02", 140) # cooldown not finished!
	var l_done := usim.collect_laundered_item(0, "thieves_guild", "heirloom_signet_02", 190)
	var li: Dictionary = l_done.get("item", {})
	var ph: Dictionary = li.get("provenance_hidden", {})
	var legal_after := usim.sell_to_legal_merchant(0, "heirloom_signet_02", "merchant_alric", 200)
	check("CC4",
		bool(l_start.ok) and not bool(l_early.ok) and String(l_early.error) == "launder_in_progress"
		and bool(l_done.ok) and not bool(li.stolen) and bool(li.laundered)
		and String(ph.get("original_stolen_from", "")) == "Countess Mora" and bool(ph.get("stamp_removed", false))
		and bool(legal_after.ok) and int(legal_after.payout_cp) > int(l_start.fee_cp),
		"Fence laundering: fee=%d cp, early collect blocked, cleared stolen=false (hidden provenance=%s), legal merchant paid %d cp!" % [
			int(l_start.get("fee_cp", 0)), String(ph.get("original_stolen_from", "")), int(legal_after.get("payout_cp", 0))])

	# 4D. Negative controls: Fence refuses during town heat lockdown (>= 0.85) & rejects unowned item!
	usim.register_item(0, {item_id = "hot_gem_03", name = "Hot Ruby", base_value_cp = 150, stolen = true})
	usim.set_syndicate_heat("thieves_guild", 0.90) # exceeds 0.85 lockdown cap!
	var neg_lock := usim.sell_to_fence(0, "thieves_guild", "hot_gem_03", 210)
	var neg_lock_launder := usim.start_launder_item(0, "thieves_guild", "hot_gem_03", 210)
	usim.set_syndicate_heat("thieves_guild", 0.20)
	var neg_unowned := usim.sell_to_fence(1, "thieves_guild", "hot_gem_03", 215) # Slot 1 does not own Slot 0's item!
	check("CC4",
		not bool(neg_lock.ok) and String(neg_lock.error) == "fence_lockdown_high_heat"
		and not bool(neg_lock_launder.ok) and String(neg_lock_launder.error) == "fence_lockdown_high_heat"
		and not bool(neg_unowned.ok) and String(neg_unowned.error) == "item_not_owned",
		"Underworld negative controls: lockdown heat (0.90 >= 0.85) blocks fence & launder; unowned Slot 1 item rejected")

	# 4E. Skeptical regression checks: wrong-typed stolen_tick, zero mutate-on-fail, negative tick=-500 bypass, launder-queue ID collision, double-collect/fence, int64 overflow
	var u_reg := UnderworldSim.new(7797)
	var uh_pre := u_reg.state_hash()
	var u_bad_tk := u_reg.register_item(88, {item_id = "x", base_value_cp = 100, stolen_tick = {}})
	var u_bad_ov := u_reg.register_item(88, {item_id = "y", base_value_cp = CcRng.INT64_MAX})
	var u_zero_mut := (u_reg.state_hash() == uh_pre)
	u_reg.ensure_slot(0, 500)
	u_reg.ensure_slot(1, 500)
	u_reg.advance_ticks(100)
	var u_tk_ov := u_reg.advance_ticks(CcRng.INT64_MAX - 50)
	u_reg.register_item(0, {item_id = "ring_x", name = "Ring X", base_value_cp = 100, stolen = true})
	var u_neg_t := u_reg.start_launder_item(0, "thieves_guild", "ring_x", -500)
	var u_l_ok := u_reg.start_launder_item(0, "thieves_guild", "ring_x", 10)
	var u_dup_q := u_reg.register_item(0, {item_id = "ring_x", name = "Dup", base_value_cp = 50, stolen = false})
	var u_col_s1 := u_reg.collect_laundered_item(1, "thieves_guild", "ring_x", 100)
	var u_col_ok := u_reg.collect_laundered_item(0, "thieves_guild", "ring_x", 100)
	var u_col_dup := u_reg.collect_laundered_item(0, "thieves_guild", "ring_x", 110)
	var u_relaund := u_reg.start_launder_item(0, "thieves_guild", "ring_x", 120)
	var u_f_ok := u_reg.sell_to_fence(0, "thieves_guild", "ring_x", 130)
	var u_f_dup := u_reg.sell_to_fence(0, "thieves_guild", "ring_x", 140)
	check("CC4",
		not bool(u_bad_tk.ok) and not bool(u_bad_ov.ok) and u_zero_mut and not bool(u_tk_ov.ok) and u_reg.current_tick == 100
		and not bool(u_neg_t.ok) and bool(u_l_ok.ok) and not bool(u_dup_q.ok)
		and not bool(u_col_s1.ok) and bool(u_col_ok.ok) and not bool(u_col_dup.ok)
		and not bool(u_relaund.ok) and bool(u_f_ok.ok) and not bool(u_f_dup.ok),
		"Underworld hardening regressions passed (zero-crash bad stolen_tick, neg-tick bypass, launder-queue collision, lifecycle & int64 overflow guards)")

	metrics["fence_payout_low_stand"] = int(q_low_st.buy_payout_cp)
	metrics["fence_payout_high_stand"] = int(q_high_st.buy_payout_cp)
	metrics["fence_payout_high_heat"] = int(q_high_heat.buy_payout_cp)
	metrics["launder_fee_cp"] = int(l_start.fee_cp)
	metrics["legal_post_launder_cp"] = int(legal_after.payout_cp)


# ==============================================================================
# Gate CC5: 2-Player Isolation (MULTIPLAYER_READY.md) & Static Regex Lint
# ==============================================================================
func _gate_cc5_multiplayer_isolation_and_lint(data: CcData) -> void:
	print("-- Gate CC5: 2-Player Slot Isolation & Static Singleton/RNG Lint --")
	var sess := CcSession.new(data, 7705)
	sess.join_slot(0, "Aric Fenborn", 400, "fenfolk")
	sess.join_slot(1, "Bera Ironhand", 400, "hearthfolk")
	var s1_hash_before := sess.slot_hash(1)

	# Drive ALL 4 systems heavily on Slot 0 ONLY!
	sess.craft.start_forge_session(0, {material_id = "ferrous.bloom", base_id = "wpn.blade.arming", station_id = "st.forge", heat_source_id = "hs.charcoal", quench_id = "water", temper_id = "blue", target_strikes = 3}, 10)
	sess.craft.step_forge(0, 7.0, "heat")
	sess.craft.hammer_strike(0, 0.50)
	sess.craft.hammer_strike(0, 0.49)
	sess.craft.hammer_strike(0, 0.51)
	sess.craft.quench_and_finish(0)

	sess.craft.start_cook_session(0, {template_id = "dish.roast", method_id = "cook.roast", station_id = "st.hearth", heat_source_id = "hs.wood_fire", ingredients = [{id = "meat.game", share = 0.75}, {id = "salt", share = 0.25}]}, 20)
	sess.craft.step_cook(0, 14.0, 0.65)
	sess.craft.stir_pot(0)
	sess.craft.pull_dish(0)

	sess.trials.record_crime(0, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 0, confidence = 230, bounty_delta = 120, tick = 30})
	sess.trials.begin_trial(0, "harrow_watch", {judge_id = 1, name = "Judge Odo", culture_id = "hearthfolk", honest = 50, cruel = 20, greedy = 0, lawful = 60}, [{witness_id = 11, hops = 0, confidence = 230}], [], "surrender", 35)
	sess.trials.submit_defense(0, "plead_guilty", {})
	sess.trials.resolve_trial(0)

	sess.disguise.set_wanted_profile(0, true, 90, 0.4, 0, [])
	sess.disguise.equip_disguise(0, {garb_faction = "merchant_guild", garb_role = "merchant", hood_mask_cover = 0.5, integrity = 0.9})
	sess.disguise.evaluate_recognition(0, {npc_id = 21, role = "guard", faction = "town_watch", rank = 1, distance_m = 8.0}, 40)

	sess.underworld.register_item(0, {item_id = "loot_0", name = "Stolen Brooch", base_value_cp = 140, stolen = true})
	sess.underworld.sell_to_fence(0, "thieves_guild", "loot_0", 45)
	var ac0 := sess.underworld.accept_contract(0, "thieves_guild", "Lift Toll Keys", 80, 15)
	sess.underworld.complete_contract(0, int(ac0.contract.contract_id))

	var s1_hash_after := sess.slot_hash(1)
	var s0_hash_mid := sess.slot_hash(0)
	# Reverse isolation: Slot 1 drives all 4 systems while Slot 0 stays 100% untouched!
	sess.craft.start_forge_session(1, {material_id = "cuprous.bronze", base_id = "wpn.blade.arming", station_id = "st.forge", heat_source_id = "hs.wood_fire", quench_id = "oil", temper_id = "none", target_strikes = 2}, 50)
	sess.craft.step_forge(1, 5.5, "heat")
	sess.craft.hammer_strike(1, 0.50)
	sess.craft.hammer_strike(1, 0.50)
	sess.craft.quench_and_finish(1)
	sess.disguise.equip_disguise(1, {garb_faction = "clergy", garb_role = "pilgrim", hood_mask_cover = 0.7, integrity = 0.95})
	sess.underworld.register_item(1, {item_id = "smug_1", name = "Smuggled Silk", base_value_cp = 160, stolen = true})
	sess.underworld.sell_to_fence(1, "smugglers_ring", "smug_1", 55)
	var s0_hash_after := sess.slot_hash(0)
	var dup_join := sess.join_slot(0, "Duplicate", 100)
	check("CC5", s1_hash_before == s1_hash_after and s0_hash_mid == s0_hash_after and not bool(dup_join.ok),
		"Bidirectional 2-player isolation: Slot 1 untouched during Slot 0 ops (%s), Slot 0 untouched during Slot 1 ops (%s)" % [
			CcRng.to_hex64(s1_hash_after), CcRng.to_hex64(s0_hash_after)])

	# Departed slot & unknown culture isolation regression
	var bad_cul_join := sess.join_slot(2, "Invalid", 100, "martian_invalid")
	var s0_pre_leave := sess.slot_hash(0)
	var lv1 := sess.leave_slot(1)
	var lv1_dup := sess.leave_slot(1)
	var s0_post_leave := sess.slot_hash(0)
	check("CC5",
		not bool(bad_cul_join.ok) and bool(lv1.ok) and not bool(lv1_dup.ok)
		and not sess.is_slot_active(1) and sess.is_slot_active(0) and s0_pre_leave == s0_post_leave,
		"Departed slot & culture validation: Slot 1 departed cleanly (double-leave rejected), unknown culture rejected, Slot 0 untouched")

	# Static regex lint across core/, craft/, crime/, tools/ (0 singletons & 0 unseeded RNG calls!)
	var scan_dirs := ["core", "craft", "crime", "tools"]
	var singleton_hits: Array[String] = []
	var rng_hits: Array[String] = []
	var files_scanned := 0
	for rel_dir: String in scan_dirs:
		var abs_dir := ProjectSettings.globalize_path("res://" + rel_dir)
		var da := DirAccess.open(abs_dir)
		if da == null:
			continue
		da.list_dir_begin()
		var fname := da.get_next()
		while fname != "":
			if not da.current_is_dir() and fname.ends_with(".gd"):
				files_scanned += 1
				var fpath := abs_dir.path_join(fname)
				var src := FileAccess.open(fpath, FileAccess.READ).get_as_text()
				for pat: Array in SINGLETON_PATTERNS:
					var rx := RegEx.new()
					rx.compile(String(pat[0]))
					if rx.search(src) != null:
						singleton_hits.append("%s/%s: %s" % [rel_dir, fname, String(pat[1])])
				for pat: Array in UNSEEDED_RNG_PATTERNS:
					var rx := RegEx.new()
					rx.compile(String(pat[0]))
					if rx.search(src) != null:
						rng_hits.append("%s/%s: %s" % [rel_dir, fname, String(pat[1])])
			fname = da.get_next()
		da.list_dir_end()
	check("CC5", files_scanned >= 7 and singleton_hits.is_empty() and rng_hits.is_empty(),
		"Static lint across %d GDScript files: %d player-singleton hits, %d unseeded RNG hits" % [
			files_scanned, singleton_hits.size(), rng_hits.size()])


# ==============================================================================
# Gate CC6: Deterministic Save/Load & Adversarial Hardening
# ==============================================================================
func _gate_cc6_save_load_and_hardening(data: CcData) -> String:
	print("-- Gate CC6: Deterministic JSON Save/Load (hex64 + Checksum) & Adversarial Hardening --")
	var sess := CcSession.new(data, 20261212)
	sess.join_slot(0, "Aric Fenborn", 450, "fenfolk")
	sess.join_slot(1, "Bera Ironhand", 350, "hearthfolk")
	sess.current_tick = 600

	# Populate rich cross-system state across both slots (including active mid-forge & launder jobs)
	sess.craft.start_forge_session(0, {material_id = "ferrous.steel", base_id = "wpn.blade.long", station_id = "st.forge", heat_source_id = "hs.charcoal", quench_id = "brine", temper_id = "blue", target_strikes = 4}, 600)
	sess.craft.step_forge(0, 7.5, "heat")
	sess.craft.hammer_strike(0, 0.50)
	sess.craft.hammer_strike(0, 0.49)
	sess.craft.hammer_strike(0, 0.52)
	sess.craft.hammer_strike(0, 0.50)
	sess.craft.quench_and_finish(0)

	# Keep an active forge session on Slot 1 to test mid-session persistence!
	sess.craft.start_forge_session(1, {material_id = "ferrous.bog", base_id = "wpn.blade.arming", station_id = "st.bloomery", heat_source_id = "hs.peat", quench_id = "oil", temper_id = "straw", target_strikes = 3}, 605)
	sess.craft.step_forge(1, 6.0, "heat")
	sess.craft.hammer_strike(1, 0.48)

	sess.craft.start_cook_session(0, {template_id = "dish.stew", method_id = "cook.boil", station_id = "st.kitchen", heat_source_id = "hs.wood_fire", eater_culture = "fenfolk", ingredients = [{id = "fish.fatty", share = 0.6}, {id = "root_veg", share = 0.4}]}, 610)
	sess.craft.step_cook(0, 14.0, 0.65)
	sess.craft.stir_pot(0)
	sess.craft.pull_dish(0)

	sess.trials.record_crime(0, {deed_kind = "Theft", faction_id = "harrow_watch", hops = 0, confidence = 230, bounty_delta = 110, tick = 615})
	sess.trials.begin_trial(0, "harrow_watch", {judge_id = 7, name = "Magistrate Ren", culture_id = "hearthfolk", honest = 70, cruel = 15, greedy = -20, lawful = 65}, [{witness_id = 88, hops = 1, confidence = 130, distortion = 50}], [], "surrender", 620)
	sess.trials.submit_defense(0, "challenge_witness", {witness_id = 88, speech = 70.0})
	sess.trials.resolve_trial(0)

	sess.disguise.set_wanted_profile(0, true, 120, 0.50, 0, [509])
	sess.disguise.equip_disguise(0, {garb_faction = "town_watch", garb_role = "guard", hood_mask_cover = 0.55, badge_kind = "stolen", badge_quality = 0.85, integrity = 0.95})
	sess.disguise.evaluate_recognition(0, {npc_id = 501, role = "guard", faction = "town_watch", rank = 1, distance_m = 8.0}, 625)

	sess.underworld.register_item(0, {item_id = "relic_01", name = "Stolen Relic", base_value_cp = 220, stolen = true, stolen_from = "Abbot Hal"})
	sess.underworld.start_launder_item(0, "thieves_guild", "relic_01", 630)

	var h_before := sess.state_hash()
	var s0_before := sess.slot_hash(0)
	var s1_before := sess.slot_hash(1)
	var raw_json := sess.save_json()
	var reload_r := CcSession.load_json(data, raw_json)
	var rel: CcSession = reload_r.get("session", null)
	var rt_ok := (
		bool(reload_r.ok) and rel != null
		and rel.state_hash() == h_before
		and rel.slot_hash(0) == s0_before
		and rel.slot_hash(1) == s1_before
	)
	check("CC6", rt_ok,
		"JSON save/load bit-identical: master=%s, slot0=%s, slot1=%s" % [
			CcRng.to_hex64(h_before), CcRng.to_hex64(s0_before), CcRng.to_hex64(s1_before)])

	# Continuation determinism: finish Slot 1's mid-session forge & collect Slot 0's laundered item on BOTH original and reloaded!
	for s_obj: CcSession in [sess, rel]:
		s_obj.craft.hammer_strike(1, 0.50)
		s_obj.craft.hammer_strike(1, 0.50)
		s_obj.craft.quench_and_finish(1)
		s_obj.underworld.collect_laundered_item(0, "thieves_guild", "relic_01", 700)
		s_obj.underworld.sell_to_legal_merchant(0, "relic_01", "merchant_alric", 705)
	var cont_ok := sess.state_hash() == rel.state_hash()
	check("CC6", cont_ok,
		"Post-load continuation bit-identical (%s == %s)" % [CcRng.to_hex64(sess.state_hash()), CcRng.to_hex64(rel.state_hash())])

	# Adversarial malformed / tampered / NaN / Inf / negative snapshots (MUST fail cleanly with 0 script errors!)
	var bad_json := CcSession.load_json(data, "{not valid json!!!")
	var empty_json := CcSession.load_json(data, "")
	var arr_json := CcSession.load_json(data, "[1, 2, 3]")

	var tampered := sess.save_snapshot()
	tampered["state_hash_hex"] = "deadbeefdeadbeef"
	var bad_chk := CcSession.load_snapshot(data, tampered)

	var bad_ver := sess.save_snapshot()
	bad_ver["schema_version"] = 99
	var bad_ver_r := CcSession.load_snapshot(data, bad_ver)

	var nan_snap := sess.save_snapshot()
	(nan_snap["underworld"] as Dictionary)["syndicates_by_id"]["thieves_guild"]["heat"] = NAN
	var bad_nan := CcSession.load_snapshot(data, nan_snap)

	var inf_snap := sess.save_snapshot()
	(inf_snap["disguise"] as Dictionary)["disguise_by_slot"]["0"]["integrity"] = INF
	var bad_inf := CcSession.load_snapshot(data, inf_snap)

	# Forged checksum with negative coin & negative heat & negative slot!
	var neg_coin_snap := sess.save_snapshot()
	(neg_coin_snap["underworld"] as Dictionary)["coin_by_slot"]["0"] = -50
	neg_coin_snap.erase("state_hash_hex")
	neg_coin_snap["state_hash_hex"] = CcRng.to_hex64(CcRng.hash_variant(neg_coin_snap))
	var bad_neg_coin := CcSession.load_snapshot(data, neg_coin_snap)

	var neg_heat_snap := sess.save_snapshot()
	(neg_heat_snap["underworld"] as Dictionary)["syndicates_by_id"]["thieves_guild"]["heat"] = -0.3
	neg_heat_snap.erase("state_hash_hex")
	neg_heat_snap["state_hash_hex"] = CcRng.to_hex64(CcRng.hash_variant(neg_heat_snap))
	var bad_neg_heat := CcSession.load_snapshot(data, neg_heat_snap)

	var neg_slot_snap := sess.save_snapshot()
	(neg_slot_snap["trials"] as Dictionary)["bounty_by_slot"]["-2"] = 100
	neg_slot_snap.erase("state_hash_hex")
	neg_slot_snap["state_hash_hex"] = CcRng.to_hex64(CcRng.hash_variant(neg_slot_snap))
	var bad_neg_slot := CcSession.load_snapshot(data, neg_slot_snap)

	var adv_ok := (
		not bool(bad_json.ok) and not bool(empty_json.ok) and not bool(arr_json.ok)
		and not bool(bad_chk.ok) and String(bad_chk.error) == "checksum_mismatch"
		and not bool(bad_ver_r.ok)
		and not bool(bad_nan.ok) and not bool(bad_inf.ok)
		and not bool(bad_neg_coin.ok) and not bool(bad_neg_heat.ok) and not bool(bad_neg_slot.ok)
	)
	check("CC6", adv_ok,
		"Adversarial hardening passed (10/10 rejected cleanly with 0 script errors: malformed JSON, tampered checksum, bad schema, NaN/Inf, negative coin/heat/slot)")

	# Deep skeptical regression: CcRng overflow/NaN/2e15 parity, large int64 (> 9e15) round-trip, & 15 resigned corrupt from_dict variants!
	var r_full := CcRng.draw_int_range(1, 1, CcRng.STREAM_CRF_VARIANCE, 1, 0, -9223372036854775808, 9223372036854775807)
	var r_huge := CcRng.draw_int_range(1, 1, CcRng.STREAM_CRF_VARIANCE, 1, 0, -100, 9223372036854775800)
	var bell_ok := CcRng.draw_bell(1, 1, CcRng.STREAM_CRF_VARIANCE, 1, NAN, 0) == 0.0 and CcRng.draw_bell(1, 1, CcRng.STREAM_CRF_VARIANCE, 1, INF, 0) == 0.0
	var h_2e15 := CcRng.hash_variant({x = 2000000000000000})
	var jp2 := JSON.new()
	jp2.parse(JSON.stringify({x = 2000000000000000}))
	var parity_2e15 := (h_2e15 == CcRng.hash_variant(jp2.data))

	var big_seed := 0x7fedcba987654321
	var big_tick := 0x70123456789abcde
	var big_sess := CcSession.new(data, big_seed)
	big_sess.join_slot(0, "BigHero", 300, "hearthfolk")
	big_sess.current_tick = big_tick
	big_sess.underworld.current_tick = big_tick
	var big_rel := CcSession.load_json(data, big_sess.save_json())
	var big_s: CcSession = big_rel.get("session", null)
	var big_rt_ok := (
		bool(big_rel.ok) and big_s != null
		and big_s.world_seed == big_seed and big_s.current_tick == big_tick
		and big_s.underworld.current_tick == big_tick and big_s.state_hash() == big_sess.state_hash()
	)

	var resign_fn := func(snap_d: Dictionary) -> Dictionary:
		var cp := snap_d.duplicate(true)
		cp.erase("state_hash_hex")
		cp["state_hash_hex"] = CcRng.to_hex64(CcRng.hash_variant(cp))
		return cp

	var b_snap := big_sess.save_snapshot()
	var corrupt_cases: Array[Dictionary] = []
	var c_f := b_snap.duplicate(true)
	(c_f["craft"] as Dictionary)["forge_sessions_by_slot"]["0"] = {material_id = "fake.mat", target_strikes = 0, strikes = "bad"}
	corrupt_cases.append(c_f)
	var c_ck := b_snap.duplicate(true)
	(c_ck["craft"] as Dictionary)["cook_sessions_by_slot"]["0"] = {slot = 0, template_id = "fake.dish"}
	corrupt_cases.append(c_ck)
	var c_cf := b_snap.duplicate(true)
	(c_cf["craft"] as Dictionary)["completed_forges_by_slot"]["0"] = [{item_id_hex = "0123456789abcdef", craft_key_hex = "0123456789abcdef", owner_slot = 9, quality_u8 = 100, material_id = "ferrous.steel"}]
	corrupt_cases.append(c_cf)
	var c_tr := b_snap.duplicate(true)
	(c_tr["trials"] as Dictionary)["active_trials_by_slot"]["0"] = {}
	corrupt_cases.append(c_tr)
	var c_cr := b_snap.duplicate(true)
	(c_cr["trials"] as Dictionary)["crimes_by_slot"]["0"] = ["not_a_dict"]
	corrupt_cases.append(c_cr)
	var c_th := b_snap.duplicate(true)
	(c_th["trials"] as Dictionary)["trial_history_by_slot"]["0"] = [{verdict = "beheaded"}]
	corrupt_cases.append(c_th)
	var c_rp := b_snap.duplicate(true)
	(c_rp["trials"] as Dictionary)["reputation_by_slot"]["0"] = 99999
	corrupt_cases.append(c_rp)
	var c_dg := b_snap.duplicate(true)
	(c_dg["disguise"] as Dictionary)["disguise_by_slot"]["0"] = {integrity = 0.5, badge_kind = "magic_pass"}
	corrupt_cases.append(c_dg)
	var c_wt := b_snap.duplicate(true)
	(c_wt["disguise"] as Dictionary)["wanted_by_slot"]["0"] = {bounty_cp = 100, eyewitness_ids = "bad"}
	corrupt_cases.append(c_wt)
	var c_ui := b_snap.duplicate(true)
	(c_ui["underworld"] as Dictionary)["items_by_slot"]["0"] = {"x": "not_a_dict"}
	corrupt_cases.append(c_ui)
	var c_us := b_snap.duplicate(true)
	(c_us["underworld"] as Dictionary)["standing_by_slot"]["0"] = {"thieves_guild": -999}
	corrupt_cases.append(c_us)
	var c_uy := b_snap.duplicate(true)
	(c_uy["underworld"] as Dictionary)["syndicates_by_id"]["thieves_guild"] = {heat = 0.2}
	corrupt_cases.append(c_uy)
	var c_ul := b_snap.duplicate(true)
	(c_ul["underworld"] as Dictionary)["ledger_by_slot"].erase("0")
	corrupt_cases.append(c_ul)
	var c_mt := b_snap.duplicate(true)
	(c_mt["slots_by_id"] as Dictionary)["0"] = {slot = "bad", name = 123, culture = []}
	corrupt_cases.append(c_mt)
	var c_sd := b_snap.duplicate(true)
	(c_sd["craft"] as Dictionary)["world_seed_hex"] = CcRng.to_hex64(12345)
	corrupt_cases.append(c_sd)

	var resigned_rejected := 0
	for cc_case: Dictionary in corrupt_cases:
		var r_cc := CcSession.load_snapshot(data, resign_fn.call(cc_case))
		if not bool(r_cc.ok):
			resigned_rejected += 1
	check("CC6",
		(r_full >= -9223372036854775808) and r_huge >= -100 and r_huge <= 9223372036854775800
		and bell_ok and parity_2e15 and big_rt_ok and resigned_rejected == corrupt_cases.size(),
		"Deep hardening passed: CcRng int64/NaN/2e15 parity, large int64 (>9e15) seed+tick round-trip (%s), %d/%d resigned corrupt snapshots rejected" % [
			CcRng.to_hex64(big_seed), resigned_rejected, corrupt_cases.size()])

	return CcRng.to_hex64(sess.state_hash())
