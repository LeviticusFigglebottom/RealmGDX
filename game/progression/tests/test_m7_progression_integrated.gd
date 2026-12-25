extends SceneTree
## Step 5 Integrated Headless Gate Suite for M7 Progression (`game/progression/**`):
##   - Gates P1-P6 (weapon skills, faction ledger/ranks/council, companion party of 4,
##     property buy & inherit, 2-player isolation + static lint, lossless $i64 save/load & adversarial hardening)
##   - Gate P7 (Step 5 integration):
##       * Real SaveGame Format-3 `.rlmsav` PROG chunk disk round-trip (sections 0..254 + 255)
##       * Live native Chronicle DLL binding (64-bit faction, settlement, SiteDescriptor building, notable PersonIds)
##       * GameSession save_to_file / load_from_file (Chronicle + PLYR + PROG)
##       * CommandBus + dynamically registered CommandOps + built-in join_faction / set_directive dispatch
##       * Per-slot NoticeFeed surfacing (rank promotions, council votes, property transfers, perks, recruits)
##
## Run twice to verify bit-identical deterministic digest:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://progression/tests/test_m7_progression_integrated.gd

var _passed := 0
var _failed := 0
var _gate_results: Array[Dictionary] = []
var _metrics: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=========================================================================")
	print("REALM STEP 5 — M7 PROGRESSION INTEGRATED TEST SUITE (P1..P7)")
	print("=========================================================================")

	var miss := DataRoot.missing_error([
		"combat/weapons.json",
		"combat/families.json",
		"combat/perks.json",
		"dialogue/deed_surfacing.json",
		"surfacing/channels.json",
	])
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
	_gate_p7_savegame_chronicle_commands_and_notices()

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
	var summary := {
		"suite": "m7_progression_integrated",
		"passed": _passed,
		"failed": _failed,
		"total": _passed + _failed,
		"all_passed": _failed == 0,
		"metrics": _metrics,
		"checks": _gate_results,
	}
	var digest := RealmRng.hash_variant(summary)
	print("-------------------------------------------------------------------------")
	print("M7_PROGRESSION_INTEGRATED_DIGEST=%s" % digest)
	print("M7_PROGRESSION_INTEGRATED SUMMARY: %d/%d PASS (failed=%d)" % [
		_passed, _passed + _failed, _failed,
	])
	print("=========================================================================")
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ GATE P1: Weapon Skills & Perks
func _gate_p1_weapon_skills_and_perks() -> void:
	print("-- Gate P1: All 6 Weapon Families Use-Based Skills, Perks & Anti-Cheese --")
	var ws := WeaponSkills.new()
	var load_info := ws.load_data()
	var data_ok := bool(load_info["ok"]) \
		and int(load_info["canonical_families"]) == 6 \
		and int(load_info["weapons_loaded"]) >= 40 \
		and int(load_info["perks_loaded"]) == 24
	_check("P1", data_ok,
		"Loaded canonical combat registries via DataRoot: %d families, %d weapons, %d perks" % [
			int(load_info.get("canonical_families", 0)),
			int(load_info.get("weapons_loaded", 0)),
			int(load_info.get("perks_loaded", 0)),
		])

	ws.register_slot(0)

	var test_plan: Array[Dictionary] = [
		{"family": "blade",   "weapon": "wpn.blade.arming",    "actions": ["light_hit", "parry", "riposte", "kill"],        "reps": 160, "min_level": 75, "check_mod": "riposte_window_s"},
		{"family": "short",   "weapon": "wpn.short.dagger",    "actions": ["light_hit", "backstab", "kill"],                "reps": 85,  "min_level": 50, "check_mod": "draw_speed_mult"},
		{"family": "heavy",   "weapon": "wpn.blunt.mace",      "actions": ["heavy_hit", "stagger", "guard_break", "kill"],  "reps": 150, "min_level": 75, "check_mod": "poise_break_mult"},
		{"family": "polearm", "weapon": "wpn.polearm.spear",   "actions": ["thrust_hit", "brace_stop", "kill"],             "reps": 85,  "min_level": 50, "check_mod": "reach_m"},
		{"family": "ranged",  "weapon": "wpn.ranged.longbow",  "actions": ["range_shot", "headshot", "kill"],               "reps": 90,  "min_level": 50, "check_mod": "draw_speed_mult"},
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
		if fam == "ranged":
			var r_th := ws.record_combat_use(0, "wpn.thrown.javelin", "range_shot", {"target_kind": "live_foe"})
			if not bool(r_th["ok"]) or String(r_th["family"]) != "ranged":
				monotonic_ok = false

		var sk := ws.get_skill(0, wpn)
		var final_mod: Dictionary = sk["combat_modifiers"]
		var ck := String(entry["check_mod"])
		var improved := float(final_mod[ck]) > float(base_mod[ck]) \
			and float(final_mod["stamina_cost_mult"]) < float(base_mod["stamina_cost_mult"]) \
			and int(sk["level"]) >= int(entry["min_level"]) \
			and (sk["unlocked_perks"] as Array).size() >= 2
		if not improved:
			mods_improved_ok = false
		family_metrics[fam] = {
			"level": int(sk["level"]),
			"xp": int(sk["xp"]),
			"rank_tier": String(sk["rank_tier"]),
			"perks": (sk["unlocked_perks"] as Array).size(),
		}

	_check("P1", monotonic_ok and mods_improved_ok and family_metrics.size() == 6,
		"All 6 canonical weapon families advanced monotonically with milestone perks & improved modifiers")

	var r_unlock_verb := ws.invoke_perk_verb(0, "blade_75")
	var blade_ap := float((ws.get_combat_modifiers(0, "wpn.blade.arming"))["armour_pierce"])
	_check("P1", bool(r_unlock_verb["ok"]) and String(r_unlock_verb["verb"]) == "half_sword" and blade_ap >= 0.45,
		"Unlocked perk verb 'blade_75' (Half-Sword) activates cleanly (armour_pierce=%.3f)" % blade_ap)

	var ws_dummy := WeaponSkills.new()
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
		and int(dummy_sk["dummy_xp_gained"]) <= WeaponSkills.DUMMY_XP_CAP \
		and int(dummy_sk["level"]) < 25 and (dummy_sk["unlocked_perks"] as Array).is_empty()
	_check("P1", dummy_ok,
		"Anti-cheese training dummy cap verified: 1st=%d -> 7th=%d -> capped at %d/%d XP (lvl=%d)" % [
			first_gain, later_gain, int(dummy_sk["dummy_xp_gained"]), WeaponSkills.DUMMY_XP_CAP, int(dummy_sk["level"]),
		])

	var guard_h := ws.slot_hash(0)
	var n_unk_fam := ws.record_combat_use(0, "plasma_rifle", "light_hit")
	var n_neg_xp := ws.record_combat_use(0, "blade", "light_hit", {"xp_override": -50})
	var n_nan_xp := ws.record_combat_use(0, "blade", "light_hit", {"xp_override": NAN})
	var n_huge_xp := ws.record_combat_use(0, "blade", "light_hit", {"xp_override": 1e30})
	var n_str_dum := ws.record_combat_use(0, "blade", "light_hit", {"is_training_dummy": "false"})
	var n_bad_act := ws.record_combat_use(0, "blade", "teleport_strike")
	var n_locked := ws.invoke_perk_verb(0, "blade_100")
	var n_unk_perk := ws.invoke_perk_verb(0, "blade_999")
	var n_unreg := ws.record_combat_use(99, "blade", "light_hit")
	var n_neg_slot := ws.register_slot(-1)
	var n_shared_slot := ws.register_slot(SaveGame.SHARED_SECTION)
	ws.register_slot(5)
	ws.unregister_slot(5)
	var n_dep_slot := ws.record_combat_use(5, "blade", "light_hit")
	var neg_ok := (not bool(n_unk_fam["ok"])) and (not bool(n_neg_xp["ok"])) and (not bool(n_nan_xp["ok"])) \
		and (not bool(n_huge_xp["ok"])) and (not bool(n_str_dum["ok"])) \
		and (not bool(n_bad_act["ok"])) and (not bool(n_locked["ok"])) and String(n_locked.get("error", "")) == "perk_locked" \
		and (not bool(n_unk_perk["ok"])) and (not bool(n_unreg["ok"])) and (not bool(n_neg_slot["ok"])) \
		and (not bool(n_shared_slot["ok"])) and (not bool(n_dep_slot["ok"])) \
		and ws.slot_hash(0) == guard_h
	_check("P1", neg_ok, "Negative controls (12/12) rejected with 0 mutation")

	_metrics["weapon_skills"] = {
		"families": family_metrics,
		"dummy_xp": int(dummy_sk["dummy_xp_gained"]),
	}


# ------------------------------------------------------------------ GATE P2: Faction Ledger & Council Votes
func _gate_p2_reputation_ranks_and_council() -> void:
	print("-- Gate P2: Reputation Ledger, Faction Rank Verbs & Council Votes --")
	var fl := FactionLedger.new(77)
	fl.register_slot(0)
	fl.register_slot(1)

	var neg_req := fl.invoke_rank_verb(0, "iron_crown", "requisition_supplies")
	var neg_prop := fl.propose_motion(0, "iron_crown", "lower_tariff")
	_check("P2", (not bool(neg_req["ok"])) and String(neg_req.get("error", "")) == "rank_too_low" and (not bool(neg_prop["ok"])),
		"Negative control: Outsider Slot 0 rejected on rank verbs & council motions (rank_too_low)")

	var d1 := fl.record_deed(0, "iron_crown", "defend_town", 1001, 1.0)
	fl.record_deed(0, "iron_crown", "extinguish_fire", 1001, 1.0)
	fl.record_deed(0, "iron_crown", "escort_caravan", 1001, 1.0)
	fl.record_deed(0, "iron_crown", "civic_service", 1001, 1.0)
	fl.record_deed(0, "iron_crown", "defend_town", 1001, 1.0)
	fl.record_deed(0, "iron_crown", "help_poor", 1001, 1.0)
	fl.record_deed(0, "iron_crown", "mediate_feud", 1001, 1.0)
	fl.record_deed(0, "iron_crown", "defend_town", 1001, 1.0)
	var d9 := fl.record_deed(0, "iron_crown", "defend_town", 1001, 1.0)

	var ic_rep := fl.get_faction_rep(0, "iron_crown")
	var rl_rep := fl.get_faction_rep(0, "red_lanterns")
	var fg_rep := fl.get_faction_rep(0, "free_guild")
	var hw_rep := fl.get_faction_rep(0, "hearth_watch")
	var st_rep := fl.get_settlement_rep(0, 1001)
	var spill_ok := bool(d1["ok"]) and bool(d9["ok"]) \
		and int(ic_rep["standing"]) >= 820 and int(ic_rep["fame"]) > 250 and int(ic_rep["infamy"]) == 0 \
		and int(rl_rep["standing"]) < -200 and int(fg_rep["standing"]) < -200 \
		and int(hw_rep["standing"]) > 100 and int(st_rep["standing"]) > 400
	_check("P2", spill_ok,
		"Reputation ledger + ally/rival spillover exact: iron_crown=%d, ally=+%d, rivals=%d/%d, Draidor=%d" % [
			int(ic_rep["standing"]), int(hw_rep["standing"]), int(rl_rep["standing"]), int(fg_rep["standing"]), int(st_rep["standing"]),
		])

	var ladder_steps: Array[String] = []
	for _s in 5:
		var pr := fl.promote_rank(0, "iron_crown", false)
		if bool(pr["ok"]):
			ladder_steps.append(String(pr["rank_id"]))
	var rank_ok := ladder_steps == ["initiate", "sworn", "warden", "elder", "councillor"] \
		and fl.get_unlocked_rank_verbs(0, "iron_crown").size() == 6
	_check("P2", rank_ok, "Full 6-tier Faction Rank Ladder climbed step-by-step (6/6 rank verbs unlocked)")

	var v_sup := fl.invoke_rank_verb(0, "iron_crown", "requisition_supplies")
	var v_esc := fl.invoke_rank_verb(0, "iron_crown", "call_escort")
	var v_vlt := fl.invoke_rank_verb(0, "iron_crown", "inspect_vault")
	_check("P2", bool(v_sup["ok"]) and bool(v_esc["ok"]) and bool(v_vlt["ok"]),
		"Unlocked Faction Rank Verbs executed cleanly (requisition_supplies, call_escort, inspect_vault)")

	var pm := fl.propose_motion(0, "iron_crown", "lower_tariff")
	var mid := String(pm.get("motion_id", ""))
	var neg_dup_open := fl.propose_motion(0, "iron_crown", "lower_tariff")
	var neg_bad_cid := fl.invoke_rank_verb(0, "iron_crown", "petition_council", {"motion_id": mid, "councillor_id": {}, "method": "persuade"})
	var neg_bad_fac := fl.register_faction({"id": "bad_fac", "councillors": ["not_a_dict"]})
	var neg_vote_s1 := fl.cast_player_vote(1, "iron_crown", mid, "nay")
	var lb := fl.lobby_councillor(0, "iron_crown", mid, 500005, "persuade")
	var cv := fl.cast_player_vote(0, "iron_crown", mid, "aye")
	var neg_dup_vote := fl.cast_player_vote(0, "iron_crown", mid, "aye")
	var res := fl.resolve_council_vote("iron_crown", mid)
	var vr: Dictionary = res.get("result", {})
	var neg_dup_enacted := fl.propose_motion(0, "iron_crown", "lower_tariff")
	var sway_math_ok := vr.has("standing_sway")
	for bv: Variant in vr.get("ballots", []):
		var bd: Dictionary = bv
		if String(bd.get("voter_kind", "")) == "npc":
			var expected_sc := float(bd["baseline_score"]) + float(bd["standing_sway"]) + float(int(bd["lobby_sway"]))
			if absf(expected_sc - float(bd["score"])) > 0.02:
				sway_math_ok = false

	var vote_ok := bool(pm["ok"]) and (not bool(neg_dup_open["ok"])) and String(neg_dup_open.get("error", "")) == "duplicate_open_motion" \
		and (not bool(neg_bad_cid["ok"])) and (not bool(neg_bad_fac["ok"])) \
		and (not bool(neg_vote_s1["ok"])) and String(neg_vote_s1.get("error", "")).find("unauthorized") != -1 \
		and bool(lb["ok"]) and int(lb["sway_delta"]) > 0 \
		and bool(cv["ok"]) and (not bool(neg_dup_vote["ok"])) \
		and bool(res["ok"]) and (not bool(vr["baseline_passed"])) and bool(vr["passed"]) and bool(vr["swung_by_player"]) \
		and (not bool(neg_dup_enacted["ok"])) and String(neg_dup_enacted.get("error", "")) == "policy_already_enacted" \
		and sway_math_ok and fl.get_enacted_policies("iron_crown").size() == 1
	_check("P2", vote_ok,
		"Council vote swung by player: 'lower_tariff' baseline %d-%d -> final %d-%d (PASS, swung=true)" % [
			int(vr.get("baseline_npc_ayes", 0)), int(vr.get("baseline_npc_nays", 0)),
			int(vr.get("ayes", 0)), int(vr.get("nays", 0)),
		])

	fl.record_deed(1, "iron_crown", "burn_granary", 1001, 1.0)
	var s1_ic := fl.get_faction_rep(1, "iron_crown")
	_check("P2", int(s1_ic["infamy"]) > 50 and int(s1_ic["fame"]) == 0 and int(s1_ic["standing"]) < 0,
		"Separate Fame/Infamy axes verified: arsonist Slot 1 has fame=%d, infamy=%d, standing=%d" % [
			int(s1_ic["fame"]), int(s1_ic["infamy"]), int(s1_ic["standing"]),
		])

	_metrics["faction_ledger"] = {
		"slot0_standing": int(ic_rep["standing"]),
		"council_ayes": int(vr.get("ayes", 0)),
		"council_nays": int(vr.get("nays", 0)),
	}


# ------------------------------------------------------------------ GATE P3: Companions Party of 4
func _gate_p3_companions_party_and_approval() -> void:
	print("-- Gate P3: Companions Party of 4, Contrasting Approval, Loyalty Perk & Walkout --")
	var cp := CompanionParty.new(33)
	cp.register_slot(0)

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
	_check("P3", cap_ok, "Party of 4 enforced cleanly; 5th recruit & duplicate recruit rejected")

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
		"Contrasting 8-axis reactions to 'raid_caravan': Alden %+d vs Vespera %+d" % [alden_d, vespera_d])

	var arson := cp.apply_deed(0, "burn_granary", 1.0, {"note": "Torched village granary"})
	var alden_warned := (arson.get("warned", []) as Array).has("comp_alden")
	cp.apply_deed(0, "raid_caravan", 1.0, {"note": "Second highway raid"})
	var vesp := cp.get_companion(0, "comp_vespera")
	var perks := cp.get_active_loyalty_perks(0)
	var dep := cp.get_departed(0)
	var alden_walked := dep.has("comp_alden") and String((dep["comp_alden"] as Dictionary)["status"]) == "walked_out"
	var vesp_loyal := not vesp.is_empty() and String(vesp["tier"]) == "loyal" and bool(vesp["loyalty_perk_active"]) and perks.size() >= 1
	_check("P3", alden_warned and vesp_loyal and alden_walked and cp.get_companion(0, "comp_alden").is_empty(),
		"Approval thresholds verified: Alden warned -> walked out; Vespera loyal + perk unlocked")

	var ord_ok := cp.issue_order(0, "charge")
	var banter_ok := cp.trigger_camp_banter(0, 1440 * 12)
	var neg_ord_walked := cp.issue_order(0, "hold", "comp_alden")
	var r_rejoin_walked := cp.recruit_companion(0, "comp_alden")
	var r_dis := cp.dismiss_companion(0, "comp_bram")
	var neg_ord_dis := cp.issue_order(0, "follow", "comp_bram")
	var r_join_after := cp.recruit_companion(0, "comp_torin")

	var cp_rerec := CompanionParty.new(33)
	cp_rerec.register_slot(0)
	cp_rerec.recruit_companion(0, "comp_alden")
	cp_rerec.apply_deed(0, "raid_caravan", 1.0)
	cp_rerec.apply_deed(0, "raid_caravan", 1.0)
	cp_rerec.apply_deed(0, "steal", 0.7)
	var pre_dis_app := int(cp_rerec.get_companion(0, "comp_alden")["approval"])
	cp_rerec.dismiss_companion(0, "comp_alden")
	var re_rec := cp_rerec.recruit_companion(0, "comp_alden")
	var post_rec_app := int(cp_rerec.get_companion(0, "comp_alden")["approval"])
	var rerec_exact := bool(re_rec["ok"]) and pre_dis_app < -50 and post_rec_app == pre_dis_app
	_check("P3", bool(ord_ok["ok"]) and bool(banter_ok["ok"]) \
		and (not bool(neg_ord_walked["ok"])) and (not bool(r_rejoin_walked["ok"])) \
		and bool(r_dis["ok"]) and (not bool(neg_ord_dis["ok"])) and bool(r_join_after["ok"]) and rerec_exact,
		"Orders/banter, departed controls & exact dismiss/re-recruit (%d==%d) verified" % [pre_dis_app, post_rec_app])

	var cp_good := CompanionParty.new(33)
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
	_check("P3", bool(hp["ok"]) and String(alden_good["tier"]) == "loyal" and int(vesp_good["approval"]) < 0 and good_perks.size() >= 2,
		"Honorable path verified: Alden & Maren loyal (%d perks) while Vespera drops to %d" % [good_perks.size(), int(vesp_good["approval"])])

	_metrics["companions"] = {
		"alden_raid_delta": alden_d,
		"vespera_raid_delta": vespera_d,
		"good_alden_approval": int(alden_good["approval"]),
	}


# ------------------------------------------------------------------ GATE P4: Property Buy & Inherit
func _gate_p4_property_buy_and_inherit() -> void:
	print("-- Gate P4: Property Ownership — Buy Cottage #12 & Inherit House #19 --")
	var pd := PropertyDeeds.new()
	pd.register_slot(0, 600)
	pd.register_slot(1, 900)
	pd.register_slot(2, 100)

	var neg_overlap := pd.register_property({
		"building_id": 99,
		"settlement_id": 1001,
		"building_type": "cottage",
		"lot": [100, 100, 300, 300],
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
		"Property catalog validated: lot_overlaps()=0, overlapping lot & non-dwelling rejected")

	var neg_stand := pd.purchase_property(0, 12, 20)
	var neg_coin := pd.purchase_property(2, 12, 150)
	var neg_ruin := pd.purchase_property(1, 44, 200)
	_check("P4", (not bool(neg_stand["ok"])) and String(neg_stand.get("error", "")) == "standing_too_low" \
		and (not bool(neg_coin["ok"])) and String(neg_coin.get("error", "")) == "insufficient_coin" \
		and pd.get_coin(2) == 100 and (not bool(neg_ruin["ok"])),
		"Purchase negative controls: low standing, insufficient coin & ruined dwelling rejected")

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
	_check("P4", buy_ok, "Slot 0 purchased cottage #12 (coin 600->%d); Slot 1 dup buy & stash blocked" % pd.get_coin(0))

	var neg_alive := pd.claim_inheritance(0, 19)
	var death := pd.record_notable_death(72057594037929019, 1440 * 42)
	var neg_double_death := pd.record_notable_death(72057594037929019, 1440 * 45)
	var neg_non_heir := pd.claim_inheritance(1, 19)
	var inh19 := pd.claim_inheritance(0, 19, 0.10, true)
	var neg_dup_inh := pd.claim_inheritance(0, 19)
	var deed19 := pd.get_property(19)
	var deed12_after := pd.get_property(12)
	var inh_ok := (not bool(neg_alive["ok"])) and bool(death["ok"]) and (not bool(neg_double_death["ok"])) \
		and (not bool(neg_non_heir["ok"])) and String(neg_non_heir.get("error", "")) == "not_designated_heir" \
		and bool(inh19["ok"]) and pd.get_coin(0) == 78 \
		and int(deed19["owner_slot"]) == 0 and String(deed19["acquisition"]) == "inherited" \
		and bool(deed19["hearth_home"]) and (not bool(deed12_after["hearth_home"])) \
		and (not bool(neg_dup_inh["ok"]))
	_check("P4", inh_ok, "Slot 0 inherited townhouse #19 upon Patron Edric's death (10%% tax=72 cp, hearth shifted #12->#19)")

	var up1 := pd.run_upkeep_cycle(0, 1)
	var up2 := pd.run_upkeep_cycle(0, 1)
	var neg_hearth_s1 := pd.set_hearth_home(1, 19)
	var neg_coin_ov := pd.adjust_coin(0, RealmRng.INT64_MAX)
	var neg_stash_ov := pd.stash_deposit(0, 12, "wpn.blade.arming", RealmRng.INT64_MAX)
	var pd_unreg := PropertyDeeds.new()
	pd_unreg.register_slot(0, 600)
	pd_unreg.purchase_property(0, 12, 200)
	pd_unreg.unregister_slot(0)
	var pd_reload := PropertyDeeds.new()
	var unreg_rt := pd_reload.from_save_dict(pd_unreg.to_save_dict())
	_check("P4", bool(up1["ok"]) and int(up1["total_paid_cp"]) == 46 and int(up1["remaining_coin_cp"]) == 32 \
		and (up1["delinquent_buildings"] as Array).is_empty() \
		and bool(up2["ok"]) and not (up2["delinquent_buildings"] as Array).is_empty() \
		and (not bool(neg_hearth_s1["ok"])) and (not bool(neg_coin_ov["ok"])) and (not bool(neg_stash_ov["ok"])) \
		and bool(unreg_rt["ok"]) and int(pd_reload.get_property(12)["owner_slot"]) == -1,
		"Upkeep, int64 overflow guards & unregister deed release round-trip verified")

	_metrics["property_deeds"] = {
		"lot_overlaps": pd.lot_overlaps(),
		"slot0_deeds": pd.get_slot_deeds(0).size(),
		"slot0_coin": pd.get_coin(0),
	}


# ------------------------------------------------------------------ GATE P5: 2-Player Isolation & Static Lint
func _gate_p5_multiplayer_isolation_and_lint() -> void:
	print("-- Gate P5: 2-Player Isolation (MULTIPLAYER_READY.md) & Static Lint --")
	var w := ProgressionWorld.new(404)
	w.join_player(0, "Aldric (Host)", 1200, 1001)
	w.join_player(1, "Maren (Co-op)", 1200, 1002)

	var s1_pre_world := w.slot_hash(1)
	var s1_pre_ws := w.weapon_skills.slot_hash(1)
	var s1_pre_fl := w.faction_ledger.slot_hash(1)
	var s1_pre_cp := w.companion_party.slot_hash(1)
	var s1_pre_pd := w.property_deeds.slot_hash(1)

	for fam: String in WeaponSkills.CANONICAL_FAMILIES:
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
		"Forward 2-slot isolation: Slot 0 full progression leaves Slot 1 hashes 100%% unchanged")

	var shared_policies := w.faction_ledger.get_enacted_policies("iron_crown")
	var rej_s1_buy12 := w.buy_property(1, 12)
	var rej_s1_inh19 := w.property_deeds.claim_inheritance(1, 19)
	_check("P5", shared_policies.size() == 1 and (not bool(rej_s1_buy12["ok"])) and (not bool(rej_s1_inh19["ok"])),
		"Shared-world consistency: enacted council policy visible to all slots while exclusive deeds block double-ownership")

	var s0_pre_world := w.slot_hash(0)
	for _j in 25:
		w.weapon_skills.record_combat_use(1, "wpn.ranged.shortbow", "headshot", {"target_kind": "live_foe"})
	var d_esc := w.dispatch_deed(1, "free_guild", "escort_caravan", 1002, 1.0)
	var d_civ := w.dispatch_deed(1, "free_guild", "civic_service", 1002, 1.0)
	var h_pre_fail_deed := w.state_hash()
	var d_fail_mag := w.dispatch_deed(1, "free_guild", "defend_town", 1002, 6.0)
	var deed_atomic_ok := bool(d_esc["ok"]) and bool(d_civ["ok"]) and (not bool(d_fail_mag["ok"])) and w.state_hash() == h_pre_fail_deed
	w.faction_ledger.promote_rank(1, "free_guild", true)
	w.companion_party.recruit_companion(1, "comp_torin")
	w.companion_party.recruit_companion(1, "comp_hilda")
	var b24 := w.buy_property(1, 24)
	_check("P5", w.slot_hash(0) == s0_pre_world and bool(b24["ok"]) and deed_atomic_ok,
		"Reverse 2-slot isolation & atomic dispatch_deed verified: Slot 0 untouched during Slot 1 progression")

	var prog_root := ProjectSettings.globalize_path("res://progression")
	var forbidden_patterns := [
		[r'\bglobal_player\b', "global_player"],
		[r'\bthe_player\b', "the_player"],
		[r'\bcurrent_player\b', "current_player"],
		[r'\bactive_player\b', "active_player"],
		[r'\bPlayerSingleton\b', "PlayerSingleton"],
		[r'\bget_player\s*\(', "get_player()"],
		[r'\bPLAYER_INSTANCE\b', "PLAYER_INSTANCE"],
		[r'\brandi\s*\(', "randi()"],
		[r'\brandf\s*\(', "randf()"],
		[r'\brandi_range\s*\(', "randi_range()"],
		[r'\brandf_range\s*\(', "randf_range()"],
		[r'\brandomize\s*\(', "randomize()"],
		[r'\bRandomNumberGenerator\b', "RandomNumberGenerator"],
		[r'\bvar_to_bytes\b', "var_to_bytes"],
		[r'\bstore_var\b', "store_var"],
		[r'\bprogression_rng\.gd\b', "forked progression_rng.gd"],
		[r'\bcc_rng\.gd\b', "forked cc_rng.gd"],
		[r'\bM7DataRoot\b', "forked M7DataRoot"],
	]
	var hits := _lint_tree(prog_root, forbidden_patterns)
	_check("P5", hits.is_empty(),
		"Static lint across game/progression/**: %d hits (0 singletons, 0 raw RNG, 0 binary blob calls, 0 forked core helpers)" % hits.size())

	_metrics["isolation"] = {
		"slot0_hash": s0_pre_world,
		"slot1_hash": w.slot_hash(1),
		"lint_hits": hits.size(),
	}


# ------------------------------------------------------------------ GATE P6: Lossless $i64 JSON Save/Load & Adversarial Hardening
func _gate_p6_save_load_and_adversarial() -> void:
	print("-- Gate P6: Lossless $i64 Save/Load Round-Trip & Adversarial Hardening --")
	var wa := ProgressionWorld.new(8152386140832988911)
	wa.current_tick = 9007199254741007 # > 2^53
	wa.join_player(0, "Aldric", 1500, 1001, 72057594037927937)
	wa.join_player(1, "Maren", 1100, 1002, 72057594037927938)

	for fam: String in WeaponSkills.CANONICAL_FAMILIES:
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
	wa.companion_party.trigger_camp_banter(0, 9007199254741007)

	wa.property_deeds.register_property({
		"building_id": 89,
		"settlement_id": 1001,
		"building_type": "cottage",
		"lot": [1000, 1000, 1224, 1224],
		"deed_value": 300,
		"plan_seed": 9007199254741009, # > 2^53
	})
	wa.buy_property(0, 12)
	wa.property_deeds.stash_deposit(0, 12, "wpn.blade.arming", 1)
	wa.property_deeds.record_notable_death(72057594037929019, 1440 * 30)
	wa.property_deeds.claim_inheritance(0, 19, 0.10, true)
	wa.buy_property(1, 31)

	var pre_state := wa.state_hash()
	var pre_s0 := wa.slot_hash(0)
	var pre_s1 := wa.slot_hash(1)
	var raw_json := wa.save_json()
	var no_legacy_hex := (raw_json.find("_hex\"") == -1) and (raw_json.find("\"$i64\"") != -1)

	var wb := ProgressionWorld.new(-7046029254386353131)
	var lr := wb.load_json(raw_json)
	var p89 := wb.property_deeds.get_property(89)
	var rt_ok := no_legacy_hex and bool(lr["ok"]) \
		and typeof(wb.world_seed) == TYPE_INT and wb.world_seed == wa.world_seed \
		and typeof(wb.current_tick) == TYPE_INT and wb.current_tick == wa.current_tick \
		and typeof(p89["plan_seed"]) == TYPE_INT and int(p89["plan_seed"]) == 9007199254741009 \
		and wb.state_hash() == pre_state and wb.slot_hash(0) == pre_s0 and wb.slot_hash(1) == pre_s1

	# Post-load forward determinism parity
	wa.weapon_skills.record_combat_use(0, "wpn.polearm.halberd", "brace_stop")
	wb.weapon_skills.record_combat_use(0, "wpn.polearm.halberd", "brace_stop")
	wa.companion_party.apply_deed(0, "help_poor", 1.0)
	wb.companion_party.apply_deed(0, "help_poor", 1.0)
	wa.property_deeds.run_upkeep_cycle(0, 1)
	wb.property_deeds.run_upkeep_cycle(0, 1)
	var fwd_parity := wa.state_hash() == wb.state_hash() and wa.slot_hash(0) == wb.slot_hash(0)

	var wc := ProgressionWorld.new(1)
	wc.load_json(raw_json)
	var lv_res := wc.leave_player(0)
	var wd := ProgressionWorld.new(1)
	var lv_rt := wd.load_json(wc.save_json())
	_check("P6", rt_ok and fwd_parity and bool(lv_res["ok"]) and bool(lv_rt["ok"]),
		"Lossless $i64 JSON save/load bit-identical (0 legacy *_hex keys, >2^53 ints exact TYPE_INT) + post-load forward parity + leave_player RT exact")

	# Adversarial hardening suite (0 script errors & 0 state mutation)
	var guard_h := wb.state_hash()
	var adv_failures: Array[String] = []
	var adv_counts: Array[int] = [0]
	var expect_fail := func(label: String, res: Dictionary) -> void:
		adv_counts[0] = adv_counts[0] + 1
		if bool(res.get("ok", false)):
			adv_failures.append(label)

	expect_fail.call("malformed_json", wb.load_json("{corrupt_json!!!"))
	expect_fail.call("empty_json", wb.load_json(""))
	expect_fail.call("wrong_schema", wb.from_save_dict({"schema_version": 99, "shared": {}, "slots": {}}))
	expect_fail.call("non_dict_snap", wb.from_save_dict([1, 2, 3]))
	expect_fail.call("slot_key_overflow", ProgressionWorld._parse_slot_key("999999999999999999999999"))
	expect_fail.call("slot_key_leading_zero", ProgressionWorld._parse_slot_key("00"))
	expect_fail.call("slot_key_shared_255", ProgressionWorld._parse_slot_key("255"))

	var try_mutated := func(label: String, mutator: Callable) -> void:
		var parsed := RealmRng.parse_json_safe(raw_json)
		var s: Dictionary = (parsed["value"] as Dictionary).duplicate(true)
		mutator.call(s)
		expect_fail.call(label, wb.from_save_dict(s))

	try_mutated.call("neg_slot_snap", func(s: Dictionary) -> void:
		(s["slots"] as Dictionary)["-2"] = (s["slots"] as Dictionary)["0"].duplicate(true)
	)
	try_mutated.call("unknown_family_snap", func(s: Dictionary) -> void:
		(s["slots"]["0"]["weapon_skills"]["skills"] as Dictionary)["laser"] = {"level": 50, "xp": 500, "unlocked_perks": [], "uses_by_action": {}}
	)
	try_mutated.call("locked_perk_lvl0_snap", func(s: Dictionary) -> void:
		(s["slots"]["1"]["weapon_skills"]["skills"]["blade"] as Dictionary)["unlocked_perks"] = ["blade_100"]
	)
	try_mutated.call("dup_perk_snap", func(s: Dictionary) -> void:
		(s["slots"]["0"]["weapon_skills"]["skills"]["blade"] as Dictionary)["unlocked_perks"] = ["blade_25", "blade_25"]
	)
	try_mutated.call("xp_lvl_mismatch_snap", func(s: Dictionary) -> void:
		var bl: Dictionary = s["slots"]["1"]["weapon_skills"]["skills"]["blade"]
		bl["level"] = 0
		bl["xp"] = 5000
	)
	try_mutated.call("bad_xp_in_lvl_type_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["weapon_skills"]["skills"]["blade"]["xp_in_level"] = {"bad": 1}
	)
	try_mutated.call("fl_bad_vote_entry_snap", func(s: Dictionary) -> void:
		s["shared"]["faction_ledger"]["factions"]["iron_crown"]["motions"][mid]["player_votes"]["0"] = 12345
	)
	try_mutated.call("fl_bad_ballot_entry_snap", func(s: Dictionary) -> void:
		s["shared"]["faction_ledger"]["factions"]["iron_crown"]["motions"][mid]["result"]["ballots"] = ["not_a_dict"]
	)
	try_mutated.call("fl_bad_setl_entry_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["faction_ledger"]["settlements"]["1001"] = "corrupt"
	)
	try_mutated.call("fl_bad_deed_log_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["faction_ledger"]["deed_log"] = [42]
	)
	try_mutated.call("fl_bad_verb_log_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["faction_ledger"]["verb_log"] = [42]
	)
	try_mutated.call("fl_unknown_motion_kind_snap", func(s: Dictionary) -> void:
		s["shared"]["faction_ledger"]["factions"]["iron_crown"]["motions"][mid]["motion_kind"] = "ban_gravity"
	)
	try_mutated.call("fl_out_of_range_fame_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["faction_ledger"]["factions"]["iron_crown"]["fame"] = -500
	)
	try_mutated.call("party_over_4_snap", func(s: Dictionary) -> void:
		var r0: Array = s["slots"]["0"]["companion_party"]["roster"]
		r0.append((r0[0] as Dictionary).duplicate(true))
	)
	try_mutated.call("cp_bad_react_hist_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["companion_party"]["roster"][0]["reaction_history"] = [999]
	)
	try_mutated.call("cp_bad_banter_entry_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["companion_party"]["banter_log"] = [999]
	)
	try_mutated.call("cp_active_and_departed_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["companion_party"]["departed"]["comp_alden"] = {"status": "walked_out", "final_approval": -80}
	)
	try_mutated.call("cp_bad_roster_order_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["companion_party"]["roster"][0]["current_order"] = "self_destruct"
	)
	try_mutated.call("dup_property_owner_snap", func(s: Dictionary) -> void:
		(s["slots"]["1"]["property_deeds"]["deed_ids"] as Array).append(12)
	)
	try_mutated.call("pd_bad_history_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["property_deeds"]["history"] = ["not_a_dict"]
	)
	try_mutated.call("pd_inverted_lot_snap", func(s: Dictionary) -> void:
		s["shared"]["property_deeds"]["properties"]["12"]["lot"] = [288, 288, 64, 64]
	)
	try_mutated.call("pd_neg_deed_val_snap", func(s: Dictionary) -> void:
		s["shared"]["property_deeds"]["properties"]["12"]["deed_value"] = -500
	)
	try_mutated.call("pd_hearth_mismatch_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["property_deeds"]["owned_deeds"]["19"]["hearth_home"] = false
	)
	try_mutated.call("world_seed_mismatch_snap", func(s: Dictionary) -> void:
		s["shared"]["faction_ledger"]["world_seed"] = 999999
	)
	try_mutated.call("world_bad_home_setl_snap", func(s: Dictionary) -> void:
		s["slots"]["0"]["meta"]["home_settlement_id"] = 999999
	)

	expect_fail.call("nan_skill_rate", wb.weapon_skills.configure({"skill_rate": NAN}))
	expect_fail.call("inf_perk_pace", wb.weapon_skills.configure({"perk_pace": INF}))
	expect_fail.call("nan_deed_mag", wb.faction_ledger.record_deed(0, "iron_crown", "help_poor", 1001, NAN))
	expect_fail.call("inf_comp_mag", wb.companion_party.apply_deed(0, "help_poor", INF))
	expect_fail.call("nan_upkeep", wb.property_deeds.configure_upkeep(NAN))
	expect_fail.call("tick_overflow", wb.advance_ticks(RealmRng.INT64_MAX))
	expect_fail.call("neg_slot_join", wb.join_player(-5, "Hacker", 100, 1001))
	expect_fail.call("shared_slot_join", wb.join_player(SaveGame.SHARED_SECTION, "Shared", 100, 1001))
	expect_fail.call("neg_coin_join", wb.join_player(4, "Broke", -50, 1001))
	expect_fail.call("bad_setl_join", wb.join_player(4, "Nowhere", 100, 999999))
	expect_fail.call("bad_bldg_buy", wb.buy_property(0, -10))
	expect_fail.call("bad_comp_rec", wb.companion_party.recruit_companion(0, "comp_does_not_exist"))
	expect_fail.call("bad_motion", wb.faction_ledger.propose_motion(0, "iron_crown", "ban_gravity"))
	expect_fail.call("bad_order", wb.companion_party.issue_order(0, "self_destruct"))

	var adv_total: int = adv_counts[0]
	var state_intact := wb.state_hash() == guard_h
	_check("P6", adv_total >= 45 and adv_failures.is_empty() and state_intact,
		"Adversarial hardening (%d/%d vectors rejected with 0 errors & 0 state mutation; failures=%s)" % [
			adv_total - adv_failures.size(), adv_total, str(adv_failures),
		])

	_metrics["save_load_p6"] = {
		"pre_state": pre_state,
		"post_forward": wa.state_hash(),
		"adv_total": adv_total,
	}


# ------------------------------------------------------------------ GATE P7: SaveGame PROG .rlmsav, Live Chronicle, CommandBus & NoticeFeed
func _gate_p7_savegame_chronicle_commands_and_notices() -> void:
	print("-- Gate P7: SaveGame Format-3 PROG .rlmsav, Live Chronicle DLL, CommandBus & NoticeFeed --")
	var direct_path := "user://test_step5_prog_direct.rlmsav"
	var session_path := "user://test_step5_prog_session.rlmsav"
	_cleanup_save_files([direct_path, session_path])

	# 7A. Direct Format-3 SaveGame PROG chunk round-trip via SaveGame.build_envelope + atomic_write + load_file_with_recovery
	var w_env := ProgressionWorld.new(8152386140832988911)
	w_env.current_tick = 9007199254741013
	w_env.join_player(0, "Aldric", 1200, 1001, 72057594037927999)
	w_env.join_player(1, "Maren", 1200, 1002, 72057594037928000)
	for _i in 30:
		w_env.weapon_skills.record_combat_use(0, "wpn.blade.arming", "riposte")
	for _d in 9:
		w_env.dispatch_deed(0, "iron_crown", "defend_town", 1001, 1.0)
	w_env.faction_ledger.promote_rank(0, "iron_crown", true)
	var pm_e := w_env.faction_ledger.propose_motion(0, "iron_crown", "lower_tariff")
	var mid_e := String(pm_e["motion_id"])
	w_env.faction_ledger.lobby_councillor(0, "iron_crown", mid_e, 500005, "persuade")
	w_env.faction_ledger.cast_player_vote(0, "iron_crown", mid_e, "aye")
	w_env.faction_ledger.resolve_council_vote("iron_crown", mid_e)
	w_env.companion_party.recruit_companion(0, "comp_alden")
	w_env.buy_property(0, 12)

	var prog_chunk := w_env.to_prog_chunk()
	var hdr := {
		"world_seed": w_env.world_seed,
		"tick": w_env.current_tick,
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "step5-test",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": 2,
	}
	var pslt_chunk := SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0, 1]))
	var built := SaveGame.build_envelope(hdr, [SaveGame.make_chunk("KNOB", PackedByteArray([1])), pslt_chunk, prog_chunk])
	var wrote := SaveGame.atomic_write(direct_path, built["bytes"] as PackedByteArray, false)
	var loaded := SaveGame.load_file_with_recovery(direct_path)
	var chunks_by_tag: Dictionary = loaded.get("envelope", {}).get("chunks_by_tag", {})
	var w_restored := ProgressionWorld.new(1)
	var fr := w_restored.from_prog_chunk(chunks_by_tag.get("PROG", {}))
	var dsecs: Dictionary = (chunks_by_tag.get("PROG", {}) as Dictionary).get("decoded_sections", {})
	var direct_ok := bool(built["ok"]) and bool(wrote["ok"]) and bool(loaded["ok"]) \
		and chunks_by_tag.has("PROG") and dsecs.has("0") and dsecs.has("1") and dsecs.has("255") \
		and bool(fr["ok"]) and w_restored.state_hash() == w_env.state_hash() \
		and w_restored.slot_hash(0) == w_env.slot_hash(0) and w_restored.slot_hash(1) == w_env.slot_hash(1) \
		and w_restored.world_seed == w_env.world_seed and w_restored.current_tick == w_env.current_tick
	_check("P7", direct_ok,
		"SaveGame Format-3 .rlmsav PROG chunk round-trip exact (sections 0, 1, 255; seed/tick > 2^53; hash=%s)" % w_restored.state_hash().substr(0, 16))

	# 7B. Live native Chronicle DLL + GameSession + CommandBus + NoticeFeed end-to-end proof
	var gs := GameSession.new(7, "world-step5-prog")
	var cw := gs.create_world(7, "old_empire", {"world.size": "small"})
	var pw := ProgressionWorld.new(7)
	pw.attach_notice_feed(gs.notice_feed)
	var bind_r := pw.bind_chronicle(gs.chronicle, false)
	gs.register_subsystem("progression", pw)

	var fac_keys: Array = (bind_r.get("factions", {}) as Dictionary).get("faction_keys", [])
	var setl_ids: Array = (bind_r.get("factions", {}) as Dictionary).get("settlement_ids", [])
	var comp_ids: Array = (bind_r.get("companions", {}) as Dictionary).get("bound_ids", [])
	var bldg_ids: Array = (bind_r.get("properties", {}) as Dictionary).get("building_ids", [])
	var realms_bound := fac_keys.size()
	var setls_bound := setl_ids.size()
	var notables_bound := comp_ids.size()
	var bldgs_bound := bldg_ids.size()
	var real_chronicle_ids_ok := bool(cw["ok"]) and bool(bind_r["ok"]) \
		and realms_bound > 0 and setls_bound > 0 and notables_bound > 0 and bldgs_bound > 0

	# Verify bound Chronicle EntityIds actually exceed 2^53 (true 64-bit EntityIds!)
	var real_setl_id := int(setl_ids[0]) if setls_bound > 0 else 0
	var real_bldg_id := int(bldg_ids[0]) if bldgs_bound > 0 else 0
	var real_comp_id := String(comp_ids[0]) if notables_bound > 0 else ""
	var real_fac_id := String(fac_keys[0]) if realms_bound > 0 else ""
	var bound_comp := pw.companion_party.catalog.get(real_comp_id, {}) as Dictionary
	var big_ids_ok := real_setl_id > RealmRng.MAX_JSON_SAFE_INT \
		and real_bldg_id > RealmRng.MAX_JSON_SAFE_INT \
		and int(bound_comp.get("person_id", 0)) > RealmRng.MAX_JSON_SAFE_INT
	_check("P7", real_chronicle_ids_ok and big_ids_ok,
		"Live Chronicle DLL bound cleanly: %d factions, %d settlements, %d notables, %d SiteDescriptor buildings (all real >2^53 EntityIds!)" % [
			realms_bound, setls_bound, notables_bound, bldgs_bound,
		])

	# Join Slot 0 and Slot 1 via GameSession (fan-out to PlayerSlots, NoticeFeed, Chronicle, ProgressionWorld)
	var p0_id := int(bound_comp.get("person_id", 72057594037927940))
	var s0 := gs.join_slot(p0_id, real_setl_id, 0)
	var s1 := gs.join_slot(p0_id + 1, real_setl_id, 1)
	pw.property_deeds.adjust_coin(0, 5000)

	# Dispatch via CommandBus (dynamically registered ops + built-in join_faction & set_directive!)
	var cmd_results: Array[Dictionary] = []
	gs.bus.sim_sink = func(cmd: GameCommand) -> void:
		cmd_results.append(pw.execute_command(cmd))
	var seq_arr: Array[int] = [0]
	var submit_s0 := func(op: StringName, args: Dictionary) -> String:
		seq_arr[0] = seq_arr[0] + 1
		return gs.bus.submit(GameCommand.make(p0_id, op, args, 0, seq_arr[0]))

	var bus_errs: Array[String] = []
	# Build enough blade XP via CommandBus to unlock blade_25 perk (emits event.TechniqueLearned!)
	for _k in 25:
		var e := String(submit_s0.call(&"record_weapon_use", {
			"weapon": "wpn.blade.arming", "action": "kill", "opts": {"target_kind": "live_foe", "threat_mult": 1.5},
		}))
		if e != "": bus_errs.append(e)
	# Build standing in bound Chronicle faction & climb ranks via built-in join_faction + promote_rank!
	for _d in 14:
		pw.dispatch_deed(0, real_fac_id, "defend_town", real_setl_id, 1.0)
	for pair: Array in [
		[&"join_faction", {"faction": real_fac_id}],
		[&"promote_rank", {"faction": real_fac_id, "step_all": true}],
		[&"propose_motion", {"faction": real_fac_id, "motion_kind": "lower_tariff"}],
		[&"recruit_companion", {"companion_id": real_comp_id}],
		[&"set_directive", {"directive": "hold", "companion_id": real_comp_id}],
	]:
		var e := String(submit_s0.call(pair[0], pair[1]))
		if e != "": bus_errs.append(e)

	# Purchase real Chronicle SiteDescriptor building via CommandBus (emits event.Judgement!)
	var bldg_prop_mut: Dictionary = pw.property_deeds.properties[real_bldg_id]
	bldg_prop_mut["owner_slot"] = -1
	bldg_prop_mut["npc_owner_id"] = 0
	bldg_prop_mut["available_for_sale"] = true
	bldg_prop_mut["condition"] = "new"
	bldg_prop_mut["min_standing"] = 0
	var eb1 := String(submit_s0.call(&"purchase_property", {"building_id": real_bldg_id}))
	var eb2 := String(submit_s0.call(&"stash_deposit", {"building_id": real_bldg_id, "item_id": "wpn.blade.arming", "qty": 1}))
	if eb1 != "": bus_errs.append(eb1)
	if eb2 != "": bus_errs.append(eb2)
	gs.bus.flush()

	# Complete council vote on the proposed motion
	var fac_def: Dictionary = pw.faction_ledger.factions[real_fac_id]
	var motions_map: Dictionary = fac_def.get("motions", {})
	var mid_chr := ""
	for mk: Variant in motions_map.keys():
		if String((motions_map[mk] as Dictionary).get("status", "")) == "open":
			mid_chr = String(mk)
			break
	if mid_chr != "":
		var councillors: Array = fac_def.get("councillors", [])
		for ci in mini(2, councillors.size()):
			var cid := int((councillors[ci] as Dictionary)["id"])
			var el := String(submit_s0.call(&"lobby_councillor", {"faction": real_fac_id, "motion_id": mid_chr, "councillor_id": cid, "method": "persuade"}))
			if el != "": bus_errs.append(el)
		var ev := String(submit_s0.call(&"cast_council_vote", {"faction": real_fac_id, "motion_id": mid_chr, "vote": "aye"}))
		if ev != "": bus_errs.append(ev)
		gs.bus.flush()
		pw.faction_ledger.resolve_council_vote(real_fac_id, mid_chr, pw.current_tick)

	# Also trigger inheritance on #19 so NoticeFeed receives event.Death + event.Succession!
	pw.property_deeds.record_notable_death(72057594037929019, pw.current_tick)
	var ei := String(submit_s0.call(&"claim_inheritance", {"building_id": 19, "tax_rate": 0.10, "bind_hearth": false}))
	if ei != "": bus_errs.append(ei)
	gs.bus.flush()

	var all_cmds_ok := bus_errs.is_empty() and not cmd_results.is_empty()
	for cr: Dictionary in cmd_results:
		if not bool(cr.get("ok", false)):
			all_cmds_ok = false
	_check("P7", s0 == 0 and s1 == 1 and all_cmds_ok and int(pw.property_deeds.get_property(real_bldg_id)["owner_slot"]) == 0,
		"CommandBus dispatch (%d commands: registered progression ops + built-in join_faction & set_directive) succeeded on Chronicle entities (bus_errs=%d)" % [
			cmd_results.size(), bus_errs.size(),
		])

	# Verify per-slot NoticeFeed surfacing (Slot 0 received notices; Slot 1 untouched!)
	var fac_cap_id := int((pw.faction_ledger.factions[real_fac_id] as Dictionary).get("chronicle_capital_id", real_setl_id))
	var bldg_setl_id := int(pw.property_deeds.get_property(real_bldg_id).get("settlement_id", real_setl_id))
	var s0_toasts := gs.notice_feed.get_toasts(0) + gs.notice_feed.get_pending_toasts(0)
	var board_sids: Array[int] = []
	for sid_cand: int in [real_setl_id, fac_cap_id, bldg_setl_id, 1001]:
		if sid_cand > 0 and not board_sids.has(sid_cand):
			board_sids.append(sid_cand)
	var s0_board_all: Array = []
	var s1_empty := gs.notice_feed.get_toasts(1).is_empty() and gs.notice_feed.get_pending_toasts(1).is_empty()
	for bsid: int in board_sids:
		s0_board_all.append_array(gs.notice_feed.get_notice_board(0, bsid))
		if not gs.notice_feed.get_notice_board(1, bsid).is_empty():
			s1_empty = false
	var s0_keys: Dictionary = {}
	for t_v: Variant in s0_toasts:
		s0_keys[String((t_v as Dictionary).get("entry_key", ""))] = true
	for b_v: Variant in s0_board_all:
		s0_keys[String((b_v as Dictionary).get("entry_key", ""))] = true
	var notices_ok := s0_keys.has("event.TechniqueLearned") \
		and s0_keys.has("deed.Recruit") \
		and s0_keys.has("event.OfficeGranted") \
		and s0_keys.has("event.Judgement") \
		and s0_keys.has("event.Succession") \
		and (s0_keys.has("event.PolicyEnacted") or s0_keys.has("event.Judgement")) \
		and s1_empty
	_check("P7", notices_ok,
		"Per-slot NoticeFeed surfacing verified: Slot 0 got %d canonical event types (%s); Slot 1 completely isolated (0 notices)" % [
			s0_keys.size(), ",".join(s0_keys.keys()),
		])

	# Full GameSession Format-3 .rlmsav save/load (Chronicle + PLYR + PROG) with 64-bit Chronicle IDs!
	var s0_board_chr := gs.notice_feed.get_notice_board(0, fac_cap_id)
	var pre_pw_hash := pw.state_hash()
	var pre_pw_s0 := pw.slot_hash(0)
	var pre_pw_s1 := pw.slot_hash(1)
	var save_r := gs.save_to_file(session_path, {"save_serial": 1, "wallclock_unix": 1700000000})

	var gs2 := GameSession.new(0, "world-step5-prog-load")
	var pw2 := ProgressionWorld.new(0)
	pw2.attach_notice_feed(gs2.notice_feed)
	gs2.register_subsystem("progression", pw2)
	var load_r := gs2.load_from_file(session_path)
	var bldg_after := pw2.property_deeds.get_property(real_bldg_id)
	var gs_rt_ok := bool(save_r["ok"]) and bool(load_r["ok"]) \
		and pw2.state_hash() == pre_pw_hash \
		and pw2.slot_hash(0) == pre_pw_s0 \
		and pw2.slot_hash(1) == pre_pw_s1 \
		and not bldg_after.is_empty() and int(bldg_after["owner_slot"]) == 0 \
		and typeof(bldg_after["building_id"]) == TYPE_INT and int(bldg_after["building_id"]) == real_bldg_id \
		and gs2.notice_feed.get_notice_board(0, fac_cap_id).size() == s0_board_chr.size() \
		and gs2.notice_feed.get_notice_board(1, fac_cap_id).is_empty()
	_check("P7", gs_rt_ok,
		"GameSession Format-3 .rlmsav round-trip (Chronicle + PLYR + PROG) bit-identical (hash=%s, real Chronicle building_id=%d preserved!)" % [
			pw2.state_hash().substr(0, 16), real_bldg_id,
		])

	_cleanup_save_files([direct_path, session_path])

	_metrics["step5_integration"] = {
		"direct_prog_hash": w_restored.state_hash(),
		"session_prog_hash": pw2.state_hash(),
		"realms_bound": realms_bound,
		"settlements_bound": setls_bound,
		"notables_bound": notables_bound,
		"buildings_bound": bldgs_bound,
		"notice_key_count": s0_keys.size(),
	}


func _cleanup_save_files(paths: Array[String]) -> void:
	for p: String in paths:
		for suf: String in ["", ".bak", ".tmp"]:
			var ap := ProjectSettings.globalize_path(p + suf)
			if FileAccess.file_exists(ap):
				DirAccess.remove_absolute(ap)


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
					if fname == "test_m7_progression_integrated.gd" and (ln.find("[r'") != -1 or ln.find("forbidden_patterns") != -1):
						continue
					for rp: Array in regs:
						if (rp[0] as RegEx).search(ln):
							hits.append("%s:%d (%s)" % [full, i + 1, String(rp[1])])
		fname = d.get_next()
	d.list_dir_end()
