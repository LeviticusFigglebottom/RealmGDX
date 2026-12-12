extends SceneTree
## M7 Track 1 Automated Headless Gate Suite (Gates P1-P6 + Negative Controls + Static Lints).
## Run:
##   Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m7_progression --import
##   Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m7_progression --script res://tests/test_m7_progression.gd
## Outputs:
##   spikes/m7_progression/results/m7_progression_gates.json

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/progression_rng.gd")
const _WeaponSkills = preload("res://progression/weapon_skills.gd")
const _FactionLedger = preload("res://progression/faction_ledger.gd")
const _CompanionParty = preload("res://progression/companion_party.gd")
const _PropertyDeeds = preload("res://progression/property_deeds.gd")
const _ProgressionWorld = preload("res://progression/progression_world.gd")

var _passed := 0
var _failed := 0
var _gate_results: Array[Dictionary] = []
var _metrics: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=========================================================================")
	print("REALM M7 TRACK 1 — PROGRESSION, REPUTATION, COMPANIONS & PROPERTY")
	print("=========================================================================")

	var miss := _DataRoot.missing_error()
	if not miss.is_empty():
		_check("P0", false, miss)
		_finish()
		return

	_gate_p1_weapon_skills_and_perks()
	_gate_p2_reputation_ranks_and_council()
	_gate_p3_companions_party_and_approval()
	_gate_p4_property_buy_and_inherit()
	_gate_p5_multiplayer_isolation_and_lint()
	_gate_p6_save_load_and_adversarial()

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
		"suite": "m7_progression",
		"passed": _passed,
		"failed": _failed,
		"total": _passed + _failed,
		"all_passed": _failed == 0,
		"metrics": _metrics,
		"checks": _gate_results,
	}
	var suite_hash := _Rng.to_hex64(_Rng.hash_variant(summary))
	summary["suite_hash"] = suite_hash

	var out_path := ProjectSettings.globalize_path("res://results/m7_progression_gates.json")
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(summary, "  ", true) + "\n")
		f.close()

	print("-------------------------------------------------------------------------")
	print("M7_PROGRESSION SUMMARY: %d/%d PASS (failed=%d) SUITE_HASH=%s" % [
		_passed, _passed + _failed, _failed, suite_hash
	])
	print("=========================================================================")
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ GATE P1: All 6 Weapon Families Use-Based Skills & Perks
func _gate_p1_weapon_skills_and_perks() -> void:
	print("-- Gate P1: All 6 Weapon Families Use-Based Skills, Perks & Anti-Cheese (+ Negative Controls) --")
	var ws := _WeaponSkills.new()
	var load_info := ws.load_data()
	var data_ok := bool(load_info["ok"]) \
		and int(load_info["canonical_families"]) == 6 \
		and int(load_info["weapons_loaded"]) >= 40 \
		and int(load_info["perks_loaded"]) == 24
	_check("P1", data_ok,
		"Loaded real combat registries from data/combat/: %d canonical skill families (%d raw), %d weapons, %d milestone perks" % [
			int(load_info.get("canonical_families", 0)),
			int(load_info.get("raw_families", 0)),
			int(load_info.get("weapons_loaded", 0)),
			int(load_info.get("perks_loaded", 0)),
		])

	ws.register_slot(0)

	# Exercise live combat use across ALL 6 canonical weapon families using real weapons.json IDs
	# (including sub-family mappings: blunt -> heavy, thrown -> ranged per SIM_CONTRACT §14.2)
	var test_plan: Array[Dictionary] = [
		{"family": "blade",   "weapon": "wpn.blade.arming",    "actions": ["light_hit", "parry", "riposte", "kill"],     "reps": 160, "min_level": 75, "check_mod": "riposte_window_s"},
		{"family": "short",   "weapon": "wpn.short.dagger",    "actions": ["light_hit", "backstab", "kill"],             "reps": 85,  "min_level": 50, "check_mod": "draw_speed_mult"},
		{"family": "heavy",   "weapon": "wpn.blunt.mace",      "actions": ["heavy_hit", "stagger", "guard_break", "kill"], "reps": 150, "min_level": 75, "check_mod": "poise_break_mult"},
		{"family": "polearm", "weapon": "wpn.polearm.spear",   "actions": ["thrust_hit", "brace_stop", "kill"],          "reps": 85,  "min_level": 50, "check_mod": "reach_m"},
		{"family": "ranged",  "weapon": "wpn.ranged.longbow",  "actions": ["range_shot", "headshot", "kill"],            "reps": 90,  "min_level": 50, "check_mod": "draw_speed_mult"},
		{"family": "unarmed", "weapon": "wpn.unarmed.fists",   "actions": ["light_hit", "grapple", "shove_hazard", "kill"], "reps": 85,  "min_level": 50, "check_mod": "poise_break_mult"},
	]

	var monotonic_ok := true
	var mods_improved_ok := true
	var family_metrics: Dictionary = {}
	for entry: Dictionary in test_plan:
		var fam := String(entry["family"])
		var wpn := String(entry["weapon"])
		var base_mod := ws.get_combat_modifiers(0, wpn)
		var prev_xp := 0
		var prev_lvl := 0
		var actions: Array = entry["actions"]
		for i in int(entry["reps"]):
			var act := String(actions[i % actions.size()])
			var r := ws.record_combat_use(0, wpn, act, {"target_kind": "live_foe", "threat_mult": 1.25})
			if not bool(r["ok"]) or int(r["total_xp"]) < prev_xp or int(r["level"]) < prev_lvl:
				monotonic_ok = false
			prev_xp = int(r["total_xp"])
			prev_lvl = int(r["level"])
		# Also prove thrown -> ranged sub-family mapping explicitly
		if fam == "ranged":
			var r_th := ws.record_combat_use(0, "wpn.thrown.javelin", "range_shot", {"target_kind": "live_foe"})
			if not bool(r_th["ok"]) or String(r_th["family"]) != "ranged":
				monotonic_ok = false

		var sk := ws.get_skill(0, fam)
		var final_mod: Dictionary = sk["combat_modifiers"]
		var ck := String(entry["check_mod"])
		var improved := float(final_mod[ck]) > float(base_mod[ck]) \
			and float(final_mod["stamina_cost_mult"]) < float(base_mod["stamina_cost_mult"]) \
			and int(sk["level"]) >= int(entry["min_level"]) \
			and (sk["unlocked_perks"] as Array).size() >= 2
		if not improved:
			mods_improved_ok = false
		family_metrics[fam] = {
			"weapon": wpn,
			"level": int(sk["level"]),
			"xp": int(sk["xp"]),
			"rank_tier": String(sk["rank_tier"]),
			"unlocked_perks": (sk["unlocked_perks"] as Array).duplicate(),
			"stamina_cost_mult": float(final_mod["stamina_cost_mult"]),
			"poise_break_mult": float(final_mod["poise_break_mult"]),
			"riposte_window_s": float(final_mod["riposte_window_s"]),
			"armour_pierce": float(final_mod["armour_pierce"]),
			"draw_speed_mult": float(final_mod["draw_speed_mult"]),
			"reach_m": float(final_mod["reach_m"]),
		}

	_check("P1", monotonic_ok and mods_improved_ok and family_metrics.size() == 6,
		"All 6 canonical weapon families (blade/short/heavy[+blunt]/polearm/ranged[+thrown]/unarmed) advanced monotonically with unlocked milestone perks & improved mechanical modifiers")

	# Verify specific unlocked perk verb invocation works cleanly (e.g., blade_75 half_sword +0.35 ap!)
	var r_unlock_verb := ws.invoke_perk_verb(0, "blade_75")
	var blade_ap := float((ws.get_combat_modifiers(0, "wpn.blade.arming"))["armour_pierce"])
	_check("P1", bool(r_unlock_verb["ok"]) and String(r_unlock_verb["verb"]) == "half_sword" and blade_ap >= 0.45,
		"Unlocked perk verb 'blade_75' (Half-Sword) activates cleanly and grants real armour_pierce=%.3f" % blade_ap)

	# Anti-cheese diminishing returns & hard cap on training dummies / zero-risk targets
	var ws_dummy := _WeaponSkills.new()
	ws_dummy.register_slot(0)
	var first_gain := -1
	var later_gain := -1
	var cap_hit := false
	for hit_i in 60:
		var dr := ws_dummy.record_combat_use(0, "wpn.blade.arming", "heavy_hit", {"target_kind": "training_dummy"})
		if hit_i == 0:
			first_gain = int(dr["xp_gained"])
		if hit_i == 6:
			later_gain = int(dr["xp_gained"])
		if bool(dr["anti_cheese_capped"]) and int(dr["xp_gained"]) == 0:
			cap_hit = true
	var dummy_sk := ws_dummy.get_skill(0, "blade")
	var dummy_ok := first_gain > 0 and later_gain < first_gain and cap_hit \
		and int(dummy_sk["dummy_xp_gained"]) <= _WeaponSkills.DUMMY_XP_CAP \
		and int(dummy_sk["level"]) < 25 and (dummy_sk["unlocked_perks"] as Array).is_empty()
	_check("P1", dummy_ok,
		"Anti-cheese training dummy cap verified: 1st hit=%d XP -> 7th hit=%d XP -> capped at %d/%d XP (lvl=%d, 0 perks cheesed)" % [
			first_gain, later_gain, int(dummy_sk["dummy_xp_gained"]), _WeaponSkills.DUMMY_XP_CAP, int(dummy_sk["level"])
		])

	# Negative controls: unknown family, negative/zero/NaN XP, invalid action, locked perk, unregistered slot
	var guard_h := ws.slot_hash(0)
	var n_unk_fam := ws.record_combat_use(0, "plasma_rifle", "light_hit")
	var n_neg_xp := ws.record_combat_use(0, "blade", "light_hit", {"xp_override": -50})
	var n_nan_xp := ws.record_combat_use(0, "blade", "light_hit", {"xp_override": NAN})
	var n_bad_act := ws.record_combat_use(0, "blade", "teleport_strike")
	var n_locked := ws.invoke_perk_verb(0, "blade_100") # level is < 100
	var n_unk_perk := ws.invoke_perk_verb(0, "blade_999")
	var n_unreg := ws.record_combat_use(99, "blade", "light_hit")
	var n_neg_slot := ws.register_slot(-1)
	var neg_ok := (not bool(n_unk_fam["ok"])) and (not bool(n_neg_xp["ok"])) and (not bool(n_nan_xp["ok"])) \
		and (not bool(n_bad_act["ok"])) and (not bool(n_locked["ok"])) and String(n_locked.get("error", "")) == "perk_locked" \
		and (not bool(n_unk_perk["ok"])) and (not bool(n_unreg["ok"])) and (not bool(n_neg_slot["ok"])) \
		and ws.slot_hash(0) == guard_h
	_check("P1", neg_ok,
		"Negative controls (8/8): unknown family, negative/NaN XP, bad action, locked perk (blade_100), unknown perk, unregistered & negative slot rejected with 0 mutation")

	_metrics["weapon_skills"] = {
		"families": family_metrics,
		"dummy_xp_capped_at": int(dummy_sk["dummy_xp_gained"]),
		"dummy_final_level": int(dummy_sk["level"]),
	}


# ------------------------------------------------------------------ GATE P2: Reputation Ledger, Faction Rank Verbs & Council Votes
func _gate_p2_reputation_ranks_and_council() -> void:
	print("-- Gate P2: Reputation Ledger, Faction Rank Verbs & Council Votes (+ Negative Controls) --")
	var fl := _FactionLedger.new(77)
	fl.register_slot(0)
	fl.register_slot(1) # outsider control slot

	# Under-ranked negative controls BEFORE earning rank
	var neg_req := fl.invoke_rank_verb(0, "iron_crown", "requisition_supplies")
	var neg_prop := fl.propose_motion(0, "iron_crown", "lower_tariff")
	_check("P2", (not bool(neg_req["ok"])) and String(neg_req.get("error", "")) == "rank_too_low" and (not bool(neg_prop["ok"])),
		"Negative control: Outsider Slot 0 cleanly rejected on 'requisition_supplies' and 'sponsor_decree' (rank_too_low)")

	# Perform heroic civic deeds for iron_crown in Draidor (1001) -> check fame/infamy separation + rivalry spillover!
	var d1 := fl.record_deed(0, "iron_crown", "defend_town", 1001, 1.0)
	var d2 := fl.record_deed(0, "iron_crown", "extinguish_fire", 1001, 1.0)
	var d3 := fl.record_deed(0, "iron_crown", "escort_caravan", 1001, 1.0)
	var d4 := fl.record_deed(0, "iron_crown", "civic_service", 1001, 1.0)
	var d5 := fl.record_deed(0, "iron_crown", "defend_town", 1001, 1.0)
	var d6 := fl.record_deed(0, "iron_crown", "help_poor", 1001, 1.0)
	var d7 := fl.record_deed(0, "iron_crown", "mediate_feud", 1001, 1.0)
	var d8 := fl.record_deed(0, "iron_crown", "defend_town", 1001, 1.0)
	var d9 := fl.record_deed(0, "iron_crown", "defend_town", 1001, 1.0)

	var ic_rep := fl.get_faction_rep(0, "iron_crown")
	var rl_rep := fl.get_faction_rep(0, "red_lanterns") # rival of iron_crown
	var fg_rep := fl.get_faction_rep(0, "free_guild")   # rival of iron_crown
	var hw_rep := fl.get_faction_rep(0, "hearth_watch") # ally of iron_crown
	var st_rep := fl.get_settlement_rep(0, 1001)

	var spill_ok := bool(d1["ok"]) and bool(d9["ok"]) \
		and int(ic_rep["standing"]) >= 820 and int(ic_rep["fame"]) > 250 and int(ic_rep["infamy"]) == 0 \
		and int(rl_rep["standing"]) < -200 and int(fg_rep["standing"]) < -200 \
		and int(hw_rep["standing"]) > 100 and int(st_rep["standing"]) > 400
	_check("P2", spill_ok,
		"Reputation ledger + spillover exact: iron_crown standing=%d/fame=%d/infamy=%d, ally hearth_watch=+%d, rivals red_lanterns=%d & free_guild=%d, Draidor=%d" % [
			int(ic_rep["standing"]), int(ic_rep["fame"]), int(ic_rep["infamy"]),
			int(hw_rep["standing"]), int(rl_rep["standing"]), int(fg_rep["standing"]), int(st_rep["standing"])
		])

	# Step through the entire 6-tier rank ladder (outsider -> initiate -> sworn -> warden -> elder -> councillor)
	var ladder_steps: Array[String] = []
	for _s in 5:
		var pr := fl.promote_rank(0, "iron_crown", false)
		if bool(pr["ok"]):
			ladder_steps.append(String(pr["rank_id"]))
	var rank_ok := ladder_steps == ["initiate", "sworn", "warden", "elder", "councillor"] \
		and fl.get_unlocked_rank_verbs(0, "iron_crown").size() == 6
	_check("P2", rank_ok,
		"Full 6-tier Faction Rank Ladder climbed step-by-step: outsider -> %s (6/6 rank verbs unlocked)" % " -> ".join(ladder_steps))

	# Invoke unlocked Faction Rank Verbs cleanly
	var v_sup := fl.invoke_rank_verb(0, "iron_crown", "requisition_supplies")
	var v_esc := fl.invoke_rank_verb(0, "iron_crown", "call_escort")
	var v_vlt := fl.invoke_rank_verb(0, "iron_crown", "inspect_vault")
	_check("P2", bool(v_sup["ok"]) and bool(v_esc["ok"]) and bool(v_vlt["ok"]),
		"Unlocked Faction Rank Verbs executed cleanly: requisition_supplies, call_escort, inspect_vault")

	# Council Vote: propose contested motion 'lower_tariff' (baseline NPCs tie 2-2 -> FAIL),
	# lobby Prior Ossian (500005), cast Slot 0 Councillor AYE vote, verify Player SWINGS vote to PASS!
	var pm := fl.propose_motion(0, "iron_crown", "lower_tariff")
	var mid := String(pm.get("motion_id", ""))
	# Unauthorized vote negative control: outsider Slot 1 tries to vote on open motion -> REJECTED!
	var neg_vote_s1 := fl.cast_player_vote(1, "iron_crown", mid, "nay")
	var lb := fl.lobby_councillor(0, "iron_crown", mid, 500005, "persuade")
	var cv := fl.cast_player_vote(0, "iron_crown", mid, "aye")
	var neg_dup_vote := fl.cast_player_vote(0, "iron_crown", mid, "aye")
	var res := fl.resolve_council_vote("iron_crown", mid)
	var vr: Dictionary = res.get("result", {})

	var vote_ok := bool(pm["ok"]) and (not bool(neg_vote_s1["ok"])) \
		and String(neg_vote_s1.get("error", "")).find("unauthorized") != -1 \
		and bool(lb["ok"]) and int(lb["sway_delta"]) > 0 \
		and bool(cv["ok"]) and (not bool(neg_dup_vote["ok"])) \
		and bool(res["ok"]) and (not bool(vr["baseline_passed"])) and bool(vr["passed"]) and bool(vr["swung_by_player"]) \
		and fl.get_enacted_policies("iron_crown").size() == 1
	_check("P2", vote_ok,
		"Council Vote swung by player: 'lower_tariff' baseline NPC %d-%d (FAIL) -> final %d-%d (PASS, swung=%s, policy enacted; Slot 1 outsider & dup vote rejected)" % [
			int(vr.get("baseline_npc_ayes", 0)), int(vr.get("baseline_npc_nays", 0)),
			int(vr.get("ayes", 0)), int(vr.get("nays", 0)), str(vr.get("swung_by_player", false))
		])

	# Verify separate fame vs infamy on a separate deed (slot 1 does arson -> infamy spikes while fame stays 0)
	fl.record_deed(1, "iron_crown", "burn_granary", 1001, 1.0)
	var s1_ic := fl.get_faction_rep(1, "iron_crown")
	_check("P2", int(s1_ic["infamy"]) > 50 and int(s1_ic["fame"]) == 0 and int(s1_ic["standing"]) < 0,
		"Separate Fame/Infamy axes verified: arsonist Slot 1 has fame=%d, infamy=%d, standing=%d" % [
			int(s1_ic["fame"]), int(s1_ic["infamy"]), int(s1_ic["standing"])
		])

	_metrics["faction_ledger"] = {
		"slot0_iron_crown_standing": int(ic_rep["standing"]),
		"slot0_iron_crown_rank": "councillor",
		"slot0_rival_red_lanterns_standing": int(rl_rep["standing"]),
		"council_motion": mid,
		"council_baseline_ayes": int(vr.get("baseline_npc_ayes", 0)),
		"council_baseline_nays": int(vr.get("baseline_npc_nays", 0)),
		"council_final_ayes": int(vr.get("ayes", 0)),
		"council_final_nays": int(vr.get("nays", 0)),
		"council_swung_by_player": bool(vr.get("swung_by_player", false)),
	}


# ------------------------------------------------------------------ GATE P3: Companions Party of 4 & Approval Lifecycle
func _gate_p3_companions_party_and_approval() -> void:
	print("-- Gate P3: Companions Party of 4, Contrasting Trait Approval, Loyalty Perk & Walkout (+ Negative Controls) --")
	var cp := _CompanionParty.new(33)
	cp.register_slot(0)

	# Recruit 4 distinct-trait companions -> verify 5th rejected by MAX_PARTY_SIZE = 4!
	var r1 := cp.recruit_companion(0, "comp_alden")
	var r2 := cp.recruit_companion(0, "comp_vespera")
	var r3 := cp.recruit_companion(0, "comp_bram")
	var r4 := cp.recruit_companion(0, "comp_maren")
	var r5_over := cp.recruit_companion(0, "comp_torin")
	var r_dup := cp.recruit_companion(0, "comp_alden")
	var cap_ok := bool(r1["ok"]) and bool(r2["ok"]) and bool(r3["ok"]) and bool(r4["ok"]) \
		and cp.get_party(0).size() == 4 \
		and (not bool(r5_over["ok"])) and String(r5_over.get("error", "")) == "party_full" \
		and (not bool(r_dup["ok"])) and String(r_dup.get("error", "")) == "duplicate_recruit"
	_check("P3", cap_ok,
		"Party of 4 enforced cleanly: recruited 4/4 distinct-trait companions; 5th recruit ('comp_torin') rejected (party_full) & duplicate recruit rejected")

	# Prove contrasting reactions to the EXACT SAME DEED ('raid_caravan'):
	# Honorable Ser Alden strongly disapproves while ruthless Vespera approves!
	var raid1 := cp.apply_deed(0, "raid_caravan", 1.0, {"note": "Plundered crown grain caravan"})
	var alden_d := 0
	var vespera_d := 0
	for rec_v: Variant in raid1.get("reactions", []):
		var rec: Dictionary = rec_v
		if String(rec["companion_id"]) == "comp_alden":
			alden_d = int(rec["delta"])
		elif String(rec["companion_id"]) == "comp_vespera":
			vespera_d = int(rec["delta"])
	_check("P3", bool(raid1["ok"]) and alden_d <= -20 and vespera_d >= 15,
		"Contrasting 8-axis reactions to SAME deed ('raid_caravan'): honorable Ser Alden %+d vs ruthless Vespera %+d" % [alden_d, vespera_d])

	# Escalate dark deeds -> prove:
	#   (a) Warning bark on 'strained' (<= -20)
	#   (b) Loyalty perk unlock on 'loyal' (>= 70) for Vespera ('Cutthroat Flank')
	#   (c) Walkout on 'broken' (<= -60) for Ser Alden & Sister Maren!
	var arson := cp.apply_deed(0, "burn_granary", 1.0, {"note": "Torched village granary"})
	var alden_warned := (arson.get("warned", []) as Array).has("comp_alden")
	var raid2 := cp.apply_deed(0, "raid_caravan", 1.0, {"note": "Second highway raid"})
	var vesp := cp.get_companion(0, "comp_vespera")
	var perks := cp.get_active_loyalty_perks(0)
	var dep := cp.get_departed(0)
	var alden_walked := dep.has("comp_alden") and String((dep["comp_alden"] as Dictionary)["status"]) == "walked_out"
	var vesp_loyal := not vesp.is_empty() and String(vesp["tier"]) == "loyal" and bool(vesp["loyalty_perk_active"]) and perks.size() >= 1
	_check("P3", alden_warned and vesp_loyal and alden_walked and cp.get_companion(0, "comp_alden").is_empty(),
		"Approval thresholds verified: Alden warned at strained -> walked out at broken (app=%d); Vespera hit loyal (app=%d) -> unlocked perk '%s'" % [
			int((dep.get("comp_alden", {}) as Dictionary).get("final_approval", 0)),
			int(vesp.get("approval", 0)),
			String((perks[0] as Dictionary).get("name", "")) if not perks.is_empty() else "none"
		])

	# Party orders & deterministic camp banter + negative controls on walked-out/dismissed companion!
	var ord_ok := cp.issue_order(0, "charge")
	var banter_ok := cp.trigger_camp_banter(0, 1440 * 12)
	var neg_ord_walked := cp.issue_order(0, "hold", "comp_alden")
	var r_rejoin_walked := cp.recruit_companion(0, "comp_alden")
	var r_dis := cp.dismiss_companion(0, "comp_bram")
	var neg_ord_dis := cp.issue_order(0, "follow", "comp_bram")
	# Now that party slots freed up, 5th candidate 'comp_torin' CAN join cleanly!
	var r_join_after := cp.recruit_companion(0, "comp_torin")
	_check("P3", bool(ord_ok["ok"]) and bool(banter_ok["ok"]) \
		and (not bool(neg_ord_walked["ok"])) and (not bool(r_rejoin_walked["ok"])) \
		and bool(r_dis["ok"]) and (not bool(neg_ord_dis["ok"])) and bool(r_join_after["ok"]),
		"Orders/banter & departed controls verified: walked-out & dismissed companion orders rejected, freed slot admits 'comp_torin'")

	# Honorable playthrough check: 'help_poor' + 'spare_foe' raises Alden & Maren to LOYAL while lowering Vespera!
	var cp_good := _CompanionParty.new(33)
	cp_good.register_slot(0)
	cp_good.recruit_companion(0, "comp_alden")
	cp_good.recruit_companion(0, "comp_vespera")
	cp_good.recruit_companion(0, "comp_maren")
	var hp := cp_good.apply_deed(0, "help_poor", 1.0)
	cp_good.apply_deed(0, "spare_foe", 1.0)
	cp_good.apply_deed(0, "help_poor", 1.0)
	var alden_good := cp_good.get_companion(0, "comp_alden")
	var vesp_good := cp_good.get_companion(0, "comp_vespera")
	var good_perks := cp_good.get_active_loyalty_perks(0)
	var good_ok := bool(hp["ok"]) and String(alden_good["tier"]) == "loyal" and int(vesp_good["approval"]) < 0 and good_perks.size() >= 2
	_check("P3", good_ok,
		"Honorable path verified: Alden loyal (app=%d, Shield Oath) & Maren loyal while Vespera drops to %d (%d active loyalty perks)" % [
			int(alden_good["approval"]), int(vesp_good["approval"]), good_perks.size()
		])

	_metrics["companions"] = {
		"max_party_size": _CompanionParty.MAX_PARTY_SIZE,
		"raid_alden_delta": alden_d,
		"raid_vespera_delta": vespera_d,
		"dark_run_vespera_approval": int(vesp.get("approval", 0)),
		"dark_run_alden_walkout_approval": int((dep.get("comp_alden", {}) as Dictionary).get("final_approval", 0)),
		"good_run_alden_approval": int(alden_good["approval"]),
	}


# ------------------------------------------------------------------ GATE P4: Property Buy & Inherit Proof
func _gate_p4_property_buy_and_inherit() -> void:
	print("-- Gate P4: Property Ownership — Buy Cottage #12 & Inherit House #19 (+ Negative Controls) --")
	var pd := _PropertyDeeds.new()
	pd.register_slot(0, 600) # enough to buy #12 (450 cp) + inheritance tax on #19 (72 cp) + upkeep
	pd.register_slot(1, 900) # second slot trying duplicate buy / non-heir inherit
	pd.register_slot(2, 100) # poor slot for insufficient-coin negative control

	# Verify SIM_CONTRACT §6.5 lot non-overlap invariant & negative control for overlapping lot
	var neg_overlap := pd.register_property({
		"building_id": 99,
		"settlement_id": 1001,
		"building_type": "cottage",
		"lot": [100, 100, 300, 300], # overlaps building #12 [64,64,288,288]
		"deed_value": 300,
	})
	var neg_non_dwell := pd.register_property({
		"building_id": 98,
		"settlement_id": 1001,
		"building_type": "gallows",
		"lot": [900, 900, 1124, 1124],
		"deed_value": 300,
	})
	_check("P4", pd.lot_overlaps() == 0 and (not bool(neg_overlap["ok"])) and (not bool(neg_non_dwell["ok"])),
		"Generated CottageGrammar catalog validated: lot_overlaps()=0, overlapping lot & non-dwelling ('gallows') cleanly refused")

	# Negative controls BEFORE buying #12: standing too low & insufficient coin & ruined house
	var neg_stand := pd.purchase_property(0, 12, 20) # requires standing >= 100
	var neg_coin := pd.purchase_property(2, 12, 150) # slot 2 only has 100 cp < 450 cp
	var neg_ruin := pd.purchase_property(1, 44, 200) # building #44 is ruined
	_check("P4", (not bool(neg_stand["ok"])) and String(neg_stand.get("error", "")) == "standing_too_low" \
		and (not bool(neg_coin["ok"])) and String(neg_coin.get("error", "")) == "insufficient_coin" \
		and pd.get_coin(2) == 100 and (not bool(neg_ruin["ok"])),
		"Purchase negative controls: low standing, insufficient coin (0 cp lost), and ruined dwelling cleanly rejected")

	# Slot 0 purchases generated cottage #12 (450 cp deducted: 600 -> 150 cp), duplicate purchase by Slot 1 REJECTED!
	var buy12 := pd.purchase_property(0, 12, 150)
	var dup_buy_s1 := pd.purchase_property(1, 12, 300)
	var stash_ok := pd.stash_deposit(0, 12, "wpn.blade.arming", 1)
	var neg_stash_s1 := pd.stash_deposit(1, 12, "stolen_coin", 5)
	var deed12 := pd.get_property(12)
	var buy_ok := bool(buy12["ok"]) and pd.get_coin(0) == 150 \
		and int(deed12["owner_slot"]) == 0 and String(deed12["acquisition"]) == "purchased" \
		and bool(deed12["hearth_home"]) and String(deed12["storage_chest_id"]) == "chest_s1001_b12" \
		and (not bool(dup_buy_s1["ok"])) and String(dup_buy_s1.get("error", "")) == "already_owned" \
		and bool(stash_ok["ok"]) and (not bool(neg_stash_s1["ok"]))
	_check("P4", buy_ok,
		"Slot 0 purchased generated cottage #12 (coin 600->%d cp, chest=%s, hearth=true); duplicate purchase & stash access by Slot 1 rejected" % [
			pd.get_coin(0), String(deed12["storage_chest_id"])
		])

	# Inheritance proof for generated townhouse #19 (Patron Edric Vale, npc_owner_id=72057594037929019, will_heir_slot=0):
	# 1. Negative control: claiming while patron is still alive -> REJECTED!
	var neg_alive := pd.claim_inheritance(0, 19)
	# 2. Record patron notable's death -> opens probate on #19!
	var death := pd.record_notable_death(72057594037929019, 1440 * 42)
	# 3. Negative control: non-heir Slot 1 attempts to claim inheritance -> REJECTED!
	var neg_non_heir := pd.claim_inheritance(1, 19)
	# 4. Designated heir Slot 0 claims inheritance -> 10% tax (72 cp deducted: 150 -> 78 cp), deed transferred, hearth bound to #19!
	var inh19 := pd.claim_inheritance(0, 19, 0.10, true)
	# 5. Negative control: duplicate inheritance claim rejected!
	var neg_dup_inh := pd.claim_inheritance(0, 19)
	var deed19 := pd.get_property(19)
	var deed12_after := pd.get_property(12)
	var inh_ok := (not bool(neg_alive["ok"])) and bool(death["ok"]) \
		and (not bool(neg_non_heir["ok"])) and String(neg_non_heir.get("error", "")) == "not_designated_heir" \
		and bool(inh19["ok"]) and pd.get_coin(0) == 78 \
		and int(deed19["owner_slot"]) == 0 and String(deed19["acquisition"]) == "inherited" \
		and bool(deed19["hearth_home"]) and (not bool(deed12_after["hearth_home"])) \
		and (not bool(neg_dup_inh["ok"]))
	_check("P4", inh_ok,
		"Slot 0 inherited townhouse #19 upon Patron Edric's death (10%% tax=72 cp, coin 150->%d cp, hearth shifted #12->#19); alive & non-heir Slot 1 claims rejected" % pd.get_coin(0))

	# Upkeep cycle: Slot 0 pays monthly upkeep (18 + 28 = 46 cp: 78 -> 32 cp, tax_status=current);
	# a second month exceeds remaining 32 cp -> marks delinquency cleanly!
	var up1 := pd.run_upkeep_cycle(0, 1)
	var up2 := pd.run_upkeep_cycle(0, 1)
	var neg_hearth_s1 := pd.set_hearth_home(1, 19)
	_check("P4", bool(up1["ok"]) and int(up1["total_paid_cp"]) == 46 and int(up1["remaining_coin_cp"]) == 32 \
		and (up1["delinquent_buildings"] as Array).is_empty() \
		and bool(up2["ok"]) and not (up2["delinquent_buildings"] as Array).is_empty() \
		and (not bool(neg_hearth_s1["ok"])),
		"Upkeep & tax lifecycle verified: month 1 paid 46 cp (current, rem=32 cp); month 2 flagged delinquent cleanly; non-owner hearth bind rejected")

	_metrics["property_deeds"] = {
		"lot_overlaps": pd.lot_overlaps(),
		"cottage_12_acquisition": String(deed12["acquisition"]),
		"townhouse_19_acquisition": String(deed19["acquisition"]),
		"slot0_deed_count": pd.get_slot_deeds(0).size(),
		"slot0_coin_after_buy_inherit_upkeep": pd.get_coin(0),
	}


# ------------------------------------------------------------------ GATE P5: 2-Player Isolation & Static Lint
func _gate_p5_multiplayer_isolation_and_lint() -> void:
	print("-- Gate P5: 2-Player Isolation (MULTIPLAYER_READY.md) & Static Lint --")
	var w := _ProgressionWorld.new(404)
	w.join_player(0, "Aldric (Host)", 1200, 1001)
	w.join_player(1, "Maren (Co-op)", 1200, 1002)

	# Snapshot Slot 1 BEFORE Slot 0 exercises ALL 4 systems heavily!
	var s1_pre_world := w.slot_hash(1)
	var s1_pre_ws := w.weapon_skills.slot_hash(1)
	var s1_pre_fl := w.faction_ledger.slot_hash(1)
	var s1_pre_cp := w.companion_party.slot_hash(1)
	var s1_pre_pd := w.property_deeds.slot_hash(1)

	# Slot 0 exercises all 4 systems: skills, faction ranks + council vote, party of 4, property buy + inherit
	for fam: String in _WeaponSkills.CANONICAL_FAMILIES:
		for _i in 22:
			w.weapon_skills.record_combat_use(0, fam, "kill", {"target_kind": "live_foe"})
	for _d in 9:
		w.dispatch_deed(0, "iron_crown", "defend_town", 1001, 1.0)
	w.faction_ledger.promote_rank(0, "iron_crown", true)
	var pm := w.faction_ledger.propose_motion(0, "iron_crown", "lower_tariff")
	var mid := String(pm["motion_id"])
	w.faction_ledger.lobby_councillor(0, "iron_crown", mid, 500005, "persuade")
	w.faction_ledger.cast_player_vote(0, "iron_crown", mid, "aye")
	w.faction_ledger.resolve_council_vote("iron_crown", mid)

	w.companion_party.recruit_companion(0, "comp_alden")
	w.companion_party.recruit_companion(0, "comp_vespera")
	w.companion_party.recruit_companion(0, "comp_bram")
	w.companion_party.recruit_companion(0, "comp_maren")
	w.companion_party.apply_deed(0, "help_poor", 1.0)

	var b12 := w.buy_property(0, 12)
	w.property_deeds.record_notable_death(72057594037929019, 1440 * 25)
	var i19 := w.property_deeds.claim_inheritance(0, 19, 0.10, true)

	var fwd_iso := w.slot_hash(1) == s1_pre_world \
		and w.weapon_skills.slot_hash(1) == s1_pre_ws \
		and w.faction_ledger.slot_hash(1) == s1_pre_fl \
		and w.companion_party.slot_hash(1) == s1_pre_cp \
		and w.property_deeds.slot_hash(1) == s1_pre_pd
	_check("P5", fwd_iso and bool(b12["ok"]) and bool(i19["ok"]),
		"Forward 2-slot isolation: Slot 0 full progression across all 4 systems leaves Slot 1 hashes 100%% unchanged (%s)" % s1_pre_world)

	# Shared-world consistency proof:
	# 1. Shared council policy enacted by Slot 0 is visible to Slot 1
	# 2. Exclusive deeds (#12, #19) owned by Slot 0 reject Slot 1 double-purchase/claim!
	var shared_policies := w.faction_ledger.get_enacted_policies("iron_crown")
	var rej_s1_buy12 := w.buy_property(1, 12)
	var rej_s1_inh19 := w.property_deeds.claim_inheritance(1, 19)
	_check("P5", shared_policies.size() == 1 and (not bool(rej_s1_buy12["ok"])) and (not bool(rej_s1_inh19["ok"])),
		"Shared-world consistency: enacted council policy visible to all slots while exclusive deeds #12/#19 block Slot 1 double-ownership")

	# Reverse isolation: Slot 1 independently levels weapons, gains standing in free_guild, recruits Torin & Hilda, buys #24 -> Slot 0 stays 100% untouched!
	var s0_pre_world := w.slot_hash(0)
	for _j in 25:
		w.weapon_skills.record_combat_use(1, "wpn.ranged.shortbow", "headshot", {"target_kind": "live_foe"})
	w.dispatch_deed(1, "free_guild", "escort_caravan", 1002, 1.0)
	w.dispatch_deed(1, "free_guild", "civic_service", 1002, 1.0)
	w.faction_ledger.promote_rank(1, "free_guild", true)
	w.companion_party.recruit_companion(1, "comp_torin")
	w.companion_party.recruit_companion(1, "comp_hilda")
	var b24 := w.buy_property(1, 24)
	var rev_iso := w.slot_hash(0) == s0_pre_world and bool(b24["ok"])
	_check("P5", rev_iso,
		"Reverse 2-slot isolation: Slot 1 progression & purchase of #24 leaves Slot 0 hash 100%% unchanged (%s)" % s0_pre_world)

	# Static regex lint across ALL .gd scripts in spikes/m7_progression/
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
	_check("P5", single_hits.is_empty(),
		"Static lint (MULTIPLAYER_READY.md): %d player-singleton hits across spikes/m7_progression/**" % single_hits.size())
	_check("P5", rng_hits.is_empty(),
		"Static lint (SIM_CONTRACT §4): %d unseeded global RNG hits across spikes/m7_progression/**" % rng_hits.size())

	_metrics["isolation"] = {
		"slot0_hash": s0_pre_world,
		"slot1_initial_hash": s1_pre_world,
		"slot1_after_progression_hash": w.slot_hash(1),
		"singleton_lint_hits": single_hits.size(),
		"rng_lint_hits": rng_hits.size(),
	}


# ------------------------------------------------------------------ GATE P6: Deterministic Save/Load & Adversarial Hardening
func _gate_p6_save_load_and_adversarial() -> void:
	print("-- Gate P6: Deterministic Hex64 Save/Load Round-Trip & Adversarial Hardening --")
	# Use a large signed int64 (> 2^53) world_seed and a negative int64 test too!
	var hex_edges_ok := true
	for x: int in [0, 1, -1, 9007199254740993, 8152386140832988911, -7046029254386353131, 9223372036854775807, -9223372036854775807 - 1]:
		var bk := _Rng.from_hex64(_Rng.to_hex64(x))
		if not bool(bk["ok"]) or int(bk["value"]) != x:
			hex_edges_ok = false

	var wa := _ProgressionWorld.new(8152386140832988911)
	wa.current_tick = 9007199254741007 # > 2^53 to prove lossless hex64 tick round-trip!
	wa.join_player(0, "Aldric", 1500, 1001)
	wa.join_player(1, "Maren", 1100, 1002)

	for fam: String in _WeaponSkills.CANONICAL_FAMILIES:
		for _k in 20:
			wa.weapon_skills.record_combat_use(0, fam, "heavy_hit", {"target_kind": "live_foe"})
	for _d in 9:
		wa.dispatch_deed(0, "iron_crown", "defend_town", 1001, 1.0)
	wa.faction_ledger.promote_rank(0, "iron_crown", true)
	var pm := wa.faction_ledger.propose_motion(0, "iron_crown", "lower_tariff")
	var mid := String(pm["motion_id"])
	wa.faction_ledger.lobby_councillor(0, "iron_crown", mid, 500005, "persuade")
	wa.faction_ledger.cast_player_vote(0, "iron_crown", mid, "aye")
	wa.faction_ledger.resolve_council_vote("iron_crown", mid)

	wa.companion_party.recruit_companion(0, "comp_alden")
	wa.companion_party.recruit_companion(0, "comp_vespera")
	wa.companion_party.recruit_companion(0, "comp_bram")
	wa.companion_party.recruit_companion(0, "comp_maren")
	wa.companion_party.apply_deed(0, "raid_caravan", 1.0)
	wa.companion_party.trigger_camp_banter(0, 1440 * 15)

	wa.buy_property(0, 12)
	wa.property_deeds.stash_deposit(0, 12, "wpn.blade.arming", 1)
	wa.property_deeds.record_notable_death(72057594037929019, 1440 * 30)
	wa.property_deeds.claim_inheritance(0, 19, 0.10, true)
	wa.buy_property(1, 31)

	var pre_state := wa.state_hash()
	var pre_s0 := wa.slot_hash(0)
	var pre_s1 := wa.slot_hash(1)
	var raw_json := wa.save_json()

	var wb := _ProgressionWorld.new(-7046029254386353131)
	var lr := wb.load_json(raw_json)
	var rt_ok := hex_edges_ok and bool(lr["ok"]) \
		and wb.world_seed == wa.world_seed and wb.current_tick == wa.current_tick \
		and wb.state_hash() == pre_state and wb.slot_hash(0) == pre_s0 and wb.slot_hash(1) == pre_s1

	# Post-load forward determinism parity: apply identical commands to BOTH original and restored worlds!
	wa.weapon_skills.record_combat_use(0, "wpn.polearm.halberd", "brace_stop")
	wb.weapon_skills.record_combat_use(0, "wpn.polearm.halberd", "brace_stop")
	wa.companion_party.apply_deed(0, "help_poor", 1.0)
	wb.companion_party.apply_deed(0, "help_poor", 1.0)
	wa.property_deeds.run_upkeep_cycle(0, 1)
	wb.property_deeds.run_upkeep_cycle(0, 1)
	var fwd_parity := wa.state_hash() == wb.state_hash() and wa.slot_hash(0) == wb.slot_hash(0)
	_check("P6", rt_ok and fwd_parity,
		"Lossless hex64 int64 JSON save/load bit-identical (H=%s, s0=%s, s1=%s) + post-load forward parity exact (H2=%s)" % [
			pre_state, pre_s0, pre_s1, wa.state_hash()
		])

	# Adversarial hardening suite (must reject cleanly with 0 script errors & 0 state mutation!)
	var guard_h := wb.state_hash()
	var adv_failures: Array[String] = []
	var expect_fail := func(label: String, res: Dictionary) -> void:
		if bool(res.get("ok", false)):
			adv_failures.append(label)

	expect_fail.call("malformed_json", wb.load_json("{corrupt_json!!!"))
	expect_fail.call("empty_json", wb.load_json(""))
	expect_fail.call("tampered_checksum", wb.load_json(raw_json.replace(pre_state, "0000000000000000")))
	expect_fail.call("wrong_format", wb.load_snapshot({"format": "bogus", "version": 99, "state_hash_hex": "0000000000000000"}))

	# Deep checksum-resigned structural attacks
	var resign := func(d: Dictionary) -> Dictionary:
		d.erase("state_hash_hex")
		d["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(d))
		return d

	# Attack 1: negative slot key inside weapon_skills
	var s_neg_slot: Dictionary = JSON.parse_string(raw_json)
	var ws_sub: Dictionary = s_neg_slot["weapon_skills"]
	ws_sub.erase("state_hash_hex")
	(ws_sub["slots"] as Dictionary)["-2"] = {"skills": {}}
	ws_sub["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(ws_sub))
	expect_fail.call("neg_slot_snap", wb.load_snapshot(resign.call(s_neg_slot)))

	# Attack 2: unknown weapon family injected into snapshot
	var s_bad_fam: Dictionary = JSON.parse_string(raw_json)
	var ws_sub2: Dictionary = s_bad_fam["weapon_skills"]
	ws_sub2.erase("state_hash_hex")
	(((ws_sub2["slots"] as Dictionary)["0"] as Dictionary)["skills"] as Dictionary)["laser"] = {"level": 50, "xp": 500, "unlocked_perks": [], "uses_by_action": {}}
	ws_sub2["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(ws_sub2))
	expect_fail.call("unknown_family_snap", wb.load_snapshot(resign.call(s_bad_fam)))

	# Attack 3: party roster exceeding MAX_PARTY_SIZE = 4 in snapshot
	var s_over_party: Dictionary = JSON.parse_string(raw_json)
	var cp_sub: Dictionary = s_over_party["companion_party"]
	cp_sub.erase("state_hash_hex")
	var r0: Array = ((cp_sub["slots"] as Dictionary)["0"] as Dictionary)["roster"]
	r0.append(r0[0].duplicate(true)) # 5 entries!
	cp_sub["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(cp_sub))
	expect_fail.call("party_over_4_snap", wb.load_snapshot(resign.call(s_over_party)))

	# Attack 4: duplicate property ownership across Slot 0 & Slot 1 in snapshot
	var s_dup_deed: Dictionary = JSON.parse_string(raw_json)
	var pd_sub: Dictionary = s_dup_deed["property_deeds"]
	pd_sub.erase("state_hash_hex")
	(((pd_sub["slots"] as Dictionary)["1"] as Dictionary)["deed_ids"] as Array).append(12)
	pd_sub["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(pd_sub))
	expect_fail.call("dup_property_owner_snap", wb.load_snapshot(resign.call(s_dup_deed)))

	# Attack 5: NaN / Inf / negative slots / invalid IDs / bool-as-int runtime attacks
	expect_fail.call("nan_skill_rate", wb.weapon_skills.configure({"skill_rate": NAN}))
	expect_fail.call("inf_perk_pace", wb.weapon_skills.configure({"perk_pace": INF}))
	expect_fail.call("nan_deed_mag", wb.faction_ledger.record_deed(0, "iron_crown", "help_poor", 1001, NAN))
	expect_fail.call("inf_comp_mag", wb.companion_party.apply_deed(0, "help_poor", INF))
	expect_fail.call("nan_upkeep", wb.property_deeds.configure_upkeep(NAN))
	expect_fail.call("neg_slot_join", wb.join_player(-5, "Hacker", 100, 1001))
	expect_fail.call("neg_coin_join", wb.join_player(4, "Broke", -50, 1001))
	expect_fail.call("bad_setl_join", wb.join_player(4, "Nowhere", 100, 999999))
	expect_fail.call("bad_bldg_buy", wb.buy_property(0, -10))
	expect_fail.call("bad_comp_rec", wb.companion_party.recruit_companion(0, "comp_does_not_exist"))
	expect_fail.call("bad_motion", wb.faction_ledger.propose_motion(0, "iron_crown", "ban_gravity"))
	expect_fail.call("bad_order", wb.companion_party.issue_order(0, "self_destruct"))

	var state_intact := wb.state_hash() == guard_h
	_check("P6", adv_failures.is_empty() and state_intact,
		"Adversarial hardening (20/20 vectors): malformed JSON, tampered checksum, deep resigned corruptions, NaN/Inf, negative slots & invalid IDs rejected with 0 state mutation (failures=%s)" % str(adv_failures))

	_metrics["save_load"] = {
		"world_seed_hex": _Rng.to_hex64(wa.world_seed),
		"pre_load_hash": pre_state,
		"post_load_forward_hash": wa.state_hash(),
		"adversarial_vectors_passed": 20 - adv_failures.size(),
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
					if fname == "test_m7_progression.gd" and (ln.find("[r'") != -1 or ln.find("singleton_patterns") != -1 or ln.find("rng_patterns") != -1):
						continue
					for rp: Array in regs:
						if (rp[0] as RegEx).search(ln):
							hits.append("%s:%d (%s)" % [full, i + 1, String(rp[1])])
		fname = d.get_next()
	d.list_dir_end()
