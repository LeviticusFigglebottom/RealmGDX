extends SceneTree
## Wave 7B Gameplay Rules Config-Reach Live Proof Suite (tools/config_reach/config_reach.py).
##
## Proves that all 10 Wave 7B live gameplay config knobs visibly and deterministically change
## runtime simulation output while preserving 100% backward compatibility when overrides are empty:
##   1. player.companion_death   (CompanionParty.apply_knobs + resolve_companion_defeat + save round-trip)
##   2. player.companion_cap     (CompanionParty.apply_knobs cap enforcement)
##   3. quests.reward_scale      (QuestDirector.apply_knobs + scale_reward_coin + materialized reward_coin)
##   4. quests.journal_hints     (QuestDirector.journal_hint_mode + format_quest_hint)
##   5. JournalChronicleModel    (quests.journal_hints off/none vs light vs full on orientation + quests + snapshot)
##   6. crafting.station_required    (ItemLedger.apply_knobs + forge/cook/brew station gating)
##   7. crafting.settlement_item_cap (ItemLedger.apply_knobs + promote_settlement_item LRU cap + save round-trip)
##   8. combat.friendly_fire     (CombatRules.friendly_fire_mult + damage ally scaling)
##   9. combat.max_attackers     (CombatRules.max_attackers_for difficulty fallback + explicit override)
##  10. combat.wounds & combat.npc_mercy (DefeatRules.wound_chance, harsh_wounds_enabled, npc_mercy_scale, weights, preview)
##
## Run:
##   godot --headless --path game -s res://tests/config_live/test_config_live_wave7b_gameplay_rules.gd

const U := preload("res://people/tests/t_util.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _boot_session(ov: Dictionary) -> ValleySession:
	var s := ValleySession.new()
	var res := s.boot({
		"seed": 7,
		"preset": "old_empire",
		"jump_in_year": 2,
		"threads": 2,
		"player_slots": [0],
		"config_overrides": ov,
	})
	if not bool(res.get("ok", false)):
		printerr("ValleySession boot failed: %s" % String(res.get("error", "")))
		s.release()
		return null
	return s


func _sum_weights(w: Dictionary) -> float:
	var tot := 0.0
	for k: Variant in w:
		tot += float(w[k])
	return tot


func _run() -> void:
	await process_frame
	var orphan_base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var u = U.new("config_live_wave7b_gameplay_rules")

	# ------------------------------------------------------------------
	# 1. CompanionParty: player.companion_death & player.companion_cap
	# ------------------------------------------------------------------
	var cp_lethal := CompanionParty.new(77)
	var cp_safe := CompanionParty.new(77)
	cp_lethal.register_slot(0)
	cp_safe.register_slot(0)
	cp_lethal.apply_knobs({"player.companion_death": true, "player.companion_cap": 2})
	cp_safe.apply_knobs({"player.companion_death": false, "player.companion_cap": 2})
	u.check(cp_lethal.knob_companion_death == true and cp_safe.knob_companion_death == false
		and cp_lethal.companion_cap == 2 and cp_safe.companion_cap == 2,
		"CompanionParty.apply_knobs honors player.companion_death and player.companion_cap",
		[cp_lethal.knob_companion_death, cp_safe.knob_companion_death, cp_lethal.companion_cap])

	var r_a1 := cp_lethal.recruit_companion(0, "comp_alden", 10)
	var r_b1 := cp_lethal.recruit_companion(0, "comp_bram", 10)
	var r_c1 := cp_lethal.recruit_companion(0, "comp_maren", 10)
	u.check(bool(r_a1.get("ok", false)) and bool(r_b1.get("ok", false)) and not bool(r_c1.get("ok", true))
		and String(r_c1.get("error", "")) == "party_full",
		"player.companion_cap=2 blocks 3rd companion recruit via apply_knobs",
		[r_a1.get("ok"), r_b1.get("ok"), r_c1.get("error")])

	cp_safe.recruit_companion(0, "comp_alden", 10)
	cp_safe.recruit_companion(0, "comp_bram", 10)

	var d_lethal := cp_lethal.resolve_companion_defeat(0, "comp_alden", 500, true)
	var d_safe := cp_safe.resolve_companion_defeat(0, "comp_alden", 500, true)
	var rejoin_dead := cp_lethal.recruit_companion(0, "comp_alden", 600)
	var wounded_member := cp_safe.get_companion(0, "comp_alden")
	var dep_lethal := cp_lethal.get_departed(0)
	u.check(bool(d_lethal.get("ok", false)) and String(d_lethal.get("status", "")) == "dead"
		and bool(d_lethal.get("died", false)) and cp_lethal.get_party(0).size() == 1
		and cp_lethal.get_companion(0, "comp_alden").is_empty()
		and String((dep_lethal.get("comp_alden", {}) as Dictionary).get("status", "")) == "dead"
		and not bool(rejoin_dead.get("ok", true))
		and String(rejoin_dead.get("error", "")) == "companion_dead_cannot_rejoin",
		"player.companion_death=true kills fallen companion permanently and logs dead status",
		[d_lethal, dep_lethal.get("comp_alden"), rejoin_dead.get("error")])

	u.check(bool(d_safe.get("ok", false)) and String(d_safe.get("status", "")) == "wounded"
		and not bool(d_safe.get("died", true)) and bool(d_safe.get("survived", false))
		and int(d_safe.get("recovery_days", 0)) >= 1
		and cp_safe.get_party(0).size() == 2
		and String(wounded_member.get("status", "")) == "wounded"
		and int(wounded_member.get("recovery_days", 0)) >= 1
		and cp_safe.get_departed(0).is_empty(),
		"player.companion_death=false keeps downed companion alive in party as wounded with recovery state",
		[d_safe, wounded_member.get("status"), wounded_member.get("recovery_days")])

	var cp_lethal_re := CompanionParty.new(1)
	var cp_safe_re := CompanionParty.new(1)
	var rt_lethal := cp_lethal_re.from_save_dict(cp_lethal.to_save_dict())
	var rt_safe := cp_safe_re.from_save_dict(cp_safe.to_save_dict())
	u.check(bool(rt_lethal.get("ok", false)) and bool(rt_safe.get("ok", false))
		and cp_lethal_re.state_hash() == cp_lethal.state_hash()
		and cp_safe_re.state_hash() == cp_safe.state_hash()
		and cp_lethal_re.knob_companion_death == true and cp_safe_re.knob_companion_death == false,
		"CompanionParty save/load round-trips dead and wounded states and knob_companion_death bit-exact",
		[rt_lethal, rt_safe])

	# ------------------------------------------------------------------
	# 2. QuestDirector: quests.reward_scale & quests.journal_hints
	# ------------------------------------------------------------------
	var qdata := QuestData.new()
	qdata.load_all()
	var qd_low := QuestDirector.new(qdata, 101)
	var qd_base := QuestDirector.new(qdata, 101)
	var qd_high := QuestDirector.new(qdata, 101)
	qd_low.apply_knobs({"quests.reward_scale": 0.25, "quests.journal_hints": "off"})
	qd_base.apply_knobs({})
	qd_high.apply_knobs({"quests.reward_scale": 3.0, "quests.journal_hints": "full"})

	u.check(qd_low.scale_reward_coin(100) == 25 and qd_base.scale_reward_coin(100) == 100 and qd_high.scale_reward_coin(100) == 300,
		"quests.reward_scale scales reward coins deterministically (0.25 -> 25, 1.0 -> 100, 3.0 -> 300)",
		[qd_low.scale_reward_coin(100), qd_base.scale_reward_coin(100), qd_high.scale_reward_coin(100)])

	var sample_sit := {
		"id": 9001,
		"kind_token": "shortage",
		"state_token": "open",
		"place": 1001,
		"wanting": [2001],
		"subjects": [],
		"subkind": 0,
		"created": 10000,
		"clock_start": 10000,
		"due": 10000 + 7 * 1440,
		"clock_stage_token": "boil",
		"urgency": 0.6,
	}
	var sample_ctx := {
		"settlement_names": {1001: "Riverbend", 1002: "Highwatch"},
		"settlements_by_id": {1001: {"id": 1001, "name": "Riverbend", "unrest": 0.1}},
		"notables_by_id": {2001: {"id": 2001, "name": "Factor Rowan", "role": "merchant", "wealth": 500}},
		"notables_by_settlement": {1001: [{"id": 2001, "name": "Factor Rowan", "role": "merchant", "wealth": 500}]},
		"caravans_by_id": {},
	}
	var q_low := qd_low.materialize_situation(sample_sit, sample_ctx, 12000)
	var q_base := qd_base.materialize_situation(sample_sit, sample_ctx, 12000)
	var q_high := qd_high.materialize_situation(sample_sit, sample_ctx, 12000)
	var qid_s := String(q_base.get("quest_id", ""))
	var c_low := qd_low.reward_coin_for(qid_s)
	var c_base := qd_base.reward_coin_for(qid_s)
	var c_high := qd_high.reward_coin_for(qid_s)
	u.check(c_low > 0 and c_low < c_base and c_base < c_high
		and c_base == qd_base.base_reward_coin_for(qid_s)
		and int(q_low.get("reward_coin", 0)) == c_low and int(q_high.get("reward_coin", 0)) == c_high,
		"quests.reward_scale shifts materialized quest reward_coin (low=%d < base=%d < high=%d)" % [c_low, c_base, c_high],
		[c_low, c_base, c_high])

	var qd_none := QuestDirector.new(qdata, 101)
	qd_none.apply_knobs({"quests.journal_hints": "none"})
	var hint_off := qd_low.format_quest_hint(q_base)
	var hint_none := qd_none.format_quest_hint(q_base)
	var hint_light := qd_base.format_quest_hint(q_base)
	var hint_full := qd_high.format_quest_hint(q_base)
	u.check(qd_low.journal_hint_mode() == "off" and qd_none.journal_hint_mode() == "off"
		and qd_base.journal_hint_mode() == "light" and qd_high.journal_hint_mode() == "full"
		and hint_off == "" and hint_none == ""
		and not hint_light.is_empty() and hint_full.length() > hint_light.length(),
		"quests.journal_hints controls QuestDirector hint_mode and format_quest_hint (off/none='', light<full)",
		[qd_low.journal_hint_mode(), qd_base.journal_hint_mode(), qd_high.journal_hint_mode(), hint_light.length(), hint_full.length()])

	# Verify QuestDirector save/load preserves reward_scale and journal_hints cleanly.
	var qd_rt := QuestDirector.new(qdata, 1)
	var qd_rt_res := qd_rt.from_save_dict_checked(qd_high.to_save_dict())
	u.check(bool(qd_rt_res.get("ok", false))
		and is_equal_approx(qd_rt.knob_reward_scale, 3.0)
		and qd_rt.journal_hint_mode() == "full",
		"QuestDirector save/load round-trips knob_reward_scale and knob_journal_hints",
		[qd_rt_res, qd_rt.knob_reward_scale, qd_rt.journal_hint_mode()])

	# ------------------------------------------------------------------
	# 3. Live ValleySession: JournalChronicleModel + ItemLedger knobs
	# ------------------------------------------------------------------
	var s_off := _boot_session({
		"quests.journal_hints": "none",
		"crafting.station_required": false,
		"crafting.settlement_item_cap": 2,
	})
	var s_light := _boot_session({})
	var s_full := _boot_session({
		"quests.journal_hints": "full",
		"crafting.station_required": true,
		"crafting.settlement_item_cap": 0,
	})
	u.check(s_off != null and s_light != null and s_full != null,
		"three live ValleySession instances (off/relaxed, default, full/strict) boot cleanly")
	if s_off == null or s_light == null or s_full == null:
		if s_off != null: s_off.release()
		if s_light != null: s_light.release()
		if s_full != null: s_full.release()
		quit(u.finish())
		return

	var ui_strings := UiStrings.new(true, UiStrings.DEFAULT_LOCALE, UiStrings.DEFAULT_BASE_DIR, false)
	var jm_off := JournalChronicleModel.new(s_off, 0, ui_strings)
	var jm_light := JournalChronicleModel.new(s_light, 0, ui_strings)
	var jm_full := JournalChronicleModel.new(s_full, 0, ui_strings)

	# Activate OrientationLine and accept an active quest in all three sessions so both orientation_card() and active_quest_cards() are exercised live.
	for sess: ValleySession in [s_off, s_light, s_full]:
		var oline: OrientationLine = sess.game_session.get_subsystem(OrientationLine.SUB_NAME) as OrientationLine
		if oline != null and not oline.has_slot(0):
			oline.offer(0, "blade")
		var active_qs := sess.quest_director.get_quests_by_state("active")
		if not active_qs.is_empty():
			sess.accept_quest_via_bus(0, String((active_qs[0] as Dictionary).get("quest_id", "")))
		else:
			sess.quest_log.accept_quest(0, q_base, 12000)

	var snap_off := jm_off.snapshot()
	var snap_light := jm_light.snapshot()
	var snap_full := jm_full.snapshot()
	u.check(String(snap_off.get("hint_mode", "")) == "off"
		and String(snap_light.get("hint_mode", "")) == "light"
		and String(snap_full.get("hint_mode", "")) == "full",
		"JournalChronicleModel.snapshot() reports hint_mode ('off' vs 'light' vs 'full')",
		[snap_off.get("hint_mode"), snap_light.get("hint_mode"), snap_full.get("hint_mode")])

	var ori_off: Dictionary = snap_off.get("orientation", {})
	var ori_light: Dictionary = snap_light.get("orientation", {})
	var ori_full: Dictionary = snap_full.get("orientation", {})
	u.check(not ori_off.is_empty() and not ori_light.is_empty() and not ori_full.is_empty(),
		"JournalChronicleModel.orientation_card() active across all three hint modes",
		[ori_off.get("step_id"), ori_light.get("step_id"), ori_full.get("step_id")])
	if not ori_light.is_empty():
		var ol_off: Array = ori_off.get("lines", [])
		var ol_light: Array = ori_light.get("lines", [])
		u.check(String(ori_off.get("hint_mode", "")) == "off"
			and bool(ori_off.get("hints_visible", true)) == false
			and (ori_off.get("checklist", []) as Array).is_empty()
			and ol_off.size() < ol_light.size()
			and String(ori_light.get("hint_mode", "")) == "light"
			and bool(ori_light.get("hints_visible", false)) == true
			and bool(ori_light.get("detailed_hints", true)) == false
			and String(ori_full.get("hint_mode", "")) == "full"
			and bool(ori_full.get("hints_visible", false)) == true
			and bool(ori_full.get("detailed_hints", false)) == true
			and ori_full.has("objective_detail"),
			"JournalChronicleModel.orientation_card() suppresses guidance in 'off' and expands metadata in 'full'",
			[ol_off.size(), ol_light.size(), ori_full.get("detailed_hints")])

	var aq_off: Array = snap_off.get("active_quests", [])
	var aq_light: Array = snap_light.get("active_quests", [])
	var aq_full: Array = snap_full.get("active_quests", [])
	var find_sit_card := func(arr: Array) -> Dictionary:
		for cv: Variant in arr:
			if cv is Dictionary and String((cv as Dictionary).get("quest_kind", "")) != "orientation":
				return cv as Dictionary
		return (arr[0] as Dictionary) if not arr.is_empty() else {}
	var qc_off: Dictionary = find_sit_card.call(aq_off)
	var qc_light: Dictionary = find_sit_card.call(aq_light)
	var qc_full: Dictionary = find_sit_card.call(aq_full)
	u.check(not qc_off.is_empty() and not qc_light.is_empty() and not qc_full.is_empty(),
		"JournalChronicleModel active_quest_cards() populated across all three sessions",
		[aq_off.size(), aq_light.size(), aq_full.size()])
	if not qc_off.is_empty() and not qc_light.is_empty() and not qc_full.is_empty():
		var ql_off: Array = qc_off.get("lines", [])
		var ql_light: Array = qc_light.get("lines", [])
		var ql_full: Array = qc_full.get("lines", [])
		u.check(String(qc_off.get("hint_mode", "")) == "off"
			and bool(qc_off.get("hints_visible", true)) == false
			and String(qc_off.get("hint_text", "x")) == ""
			and ql_off.size() < ql_light.size()
			and String(qc_light.get("hint_mode", "")) == "light"
			and bool(qc_light.get("hints_visible", false)) == true
			and bool(qc_light.get("detailed_hints", true)) == false
			and String(qc_full.get("hint_mode", "")) == "full"
			and bool(qc_full.get("hints_visible", false)) == true
			and bool(qc_full.get("detailed_hints", false)) == true
			and ql_full.size() > ql_light.size()
			and qc_full.has("clock_stage") and qc_full.has("approaches"),
			"JournalChronicleModel.active_quest_cards() visibly shifts rows and metadata across off/light/full",
			[ql_off.size(), ql_light.size(), ql_full.size(), qc_full.get("clock_stage")])

	# Also verify literal "off" value directly in config_overrides behaves identically to "none".
	s_off.game_session.config_overrides["quests.journal_hints"] = "off"
	u.check(jm_off.hint_mode() == "off", "JournalChronicleModel accepts both 'off' and 'none' as off mode", jm_off.hint_mode())
	u.check(ui_strings.get_missing_keys().is_empty(),
		"JournalChronicleModel uses zero unmapped en_ui.json keys across all hint modes",
		ui_strings.get_missing_keys())

	# ------------------------------------------------------------------
	# 4. ItemLedger: crafting.station_required & crafting.settlement_item_cap
	# ------------------------------------------------------------------
	var led_relaxed: ItemLedger = s_off.m9_world.item_ledger
	var led_default: ItemLedger = s_light.m9_world.item_ledger
	var led_zero_cap: ItemLedger = s_full.m9_world.item_ledger
	u.check(led_relaxed.knob_station_required == false and led_default.knob_station_required == true
		and led_relaxed.knob_settlement_item_cap == 2 and led_default.knob_settlement_item_cap == 8
		and led_zero_cap.knob_settlement_item_cap == 0,
		"crafting.station_required and crafting.settlement_item_cap propagate into ValleySession ItemLedger",
		[led_relaxed.knob_station_required, led_default.knob_station_required,
			led_relaxed.knob_settlement_item_cap, led_default.knob_settlement_item_cap, led_zero_cap.knob_settlement_item_cap])

	var forge_no_station := {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 1, "skill": 45, "tool_q": 0.5, "station": "st.forge"},
		"station_present": false,
	}
	var cook_no_station := {
		"template": "dish.stew",
		"method": "cook.boil",
		"inputs": [{"ingredient": "meat.domestic", "share": 0.5}, {"ingredient": "grain.hardy", "share": 0.5}],
		"station": "st.kitchen",
		"station_present": false,
	}
	var brew_no_station := {
		"base": "base.water",
		"process": "alch.steep",
		"delivery": "drink",
		"station": "st.alembic",
		"inputs": [{"ingredient": "herb.bitter", "share": 1.0}],
		"station_present": false,
	}
	var f_req := led_default.submit_command(0, "forge_item", forge_no_station)
	var c_req := led_default.submit_command(0, "cook_dish", cook_no_station)
	var b_req := led_default.submit_command(0, "brew_potion", brew_no_station)
	var f_rel := led_relaxed.submit_command(0, "forge_item", forge_no_station)
	var c_rel := led_relaxed.submit_command(0, "cook_dish", cook_no_station)
	var b_rel := led_relaxed.submit_command(0, "brew_potion", brew_no_station)
	var f_compat := led_default.submit_command(0, "forge_item", {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 1, "skill": 45, "tool_q": 0.5, "station": "st.forge"},
	})
	u.check(not bool(f_req.get("ok", true)) and String(f_req.get("error", "")) == "station_required"
		and not bool(c_req.get("ok", true)) and String(c_req.get("error", "")) == "station_required"
		and not bool(b_req.get("ok", true)) and String(b_req.get("error", "")) == "station_required"
		and bool(f_rel.get("ok", false)) and bool(c_rel.get("ok", false)) and bool(b_rel.get("ok", false))
		and bool(f_compat.get("ok", false)),
		"crafting.station_required enforces station_present=false when true and allows craft-anywhere when false",
		[f_req.get("error"), c_req.get("error"), b_req.get("error"), f_rel.get("ok"), c_rel.get("ok"), b_rel.get("ok"), f_compat.get("ok")])

	var test_setl_id := (3 << 56) | 42
	var zero_p := led_zero_cap.promote_settlement_item(test_setl_id, 5001)
	u.check(bool(zero_p.get("ok", false)) and not bool(zero_p.get("promoted", true))
		and led_zero_cap.settlement_promoted_count(test_setl_id) == 0,
		"crafting.settlement_item_cap=0 blocks settlement item promotions",
		[zero_p, led_zero_cap.settlement_promoted_count(test_setl_id)])

	for k in range(1, 5):
		led_relaxed.promote_settlement_item(test_setl_id, 7000 + k)
	var kept_relaxed := led_relaxed.get_settlement_promoted_items(test_setl_id)
	for k in range(1, 11):
		led_default.promote_settlement_item(test_setl_id, 8000 + k)
	var kept_default := led_default.get_settlement_promoted_items(test_setl_id)
	u.check(kept_relaxed.size() == 2 and kept_relaxed == [7003, 7004]
		and kept_default.size() == 8 and kept_default[0] == 8003 and kept_default[7] == 8010,
		"crafting.settlement_item_cap enforces per-settlement LRU cap (cap=2 keeps 2, cap=8 keeps 8)",
		[kept_relaxed, kept_default])

	var led_rt := ItemLedger.load_json(led_relaxed.data, led_relaxed.save_json())
	var led_rt_obj: ItemLedger = led_rt.get("ledger", null)
	u.check(bool(led_rt.get("ok", false)) and led_rt_obj != null
		and led_rt_obj.knob_station_required == false
		and led_rt_obj.knob_settlement_item_cap == 2
		and led_rt_obj.get_settlement_promoted_items(test_setl_id) == [7003, 7004]
		and led_rt_obj.state_hash() == led_relaxed.state_hash(),
		"ItemLedger JSON round-trip preserves station_required, settlement_item_cap, and settlement promotions bit-exact",
		[led_rt.get("ok"), led_rt.get("error")])

	# ------------------------------------------------------------------
	# 5. CombatRules: combat.friendly_fire & combat.max_attackers
	# ------------------------------------------------------------------
	u.check(is_equal_approx(CombatRules.friendly_fire_mult({}), 0.35)
		and is_equal_approx(CombatRules.friendly_fire_mult({"combat.friendly_fire": "off"}), 0.0)
		and is_equal_approx(CombatRules.friendly_fire_mult({"combat.friendly_fire": "reduced"}), 0.35)
		and is_equal_approx(CombatRules.friendly_fire_mult({"combat.friendly_fire": "full"}), 1.0),
		"combat.friendly_fire maps off->0.0, reduced->0.35, full->1.0 (default 0.35)")

	var enemy_hit := {family = &"blade", dir = &"right", heavy = false, stance = &"press", style = &"simple", is_player = false}
	var ally_hit := enemy_hit.duplicate()
	ally_hit["is_ally"] = true
	var dmg_enemy_def := float(CombatRules.damage(enemy_hit, &"torso", false, false, 1.0, null).amount)
	var dmg_enemy_off := float(CombatRules.damage(enemy_hit, &"torso", false, false, 1.0, null, {"combat.friendly_fire": "off"}).amount)
	var dmg_ally_off := float(CombatRules.damage(ally_hit, &"torso", false, false, 1.0, null, {"combat.friendly_fire": "off"}).amount)
	var dmg_ally_red := float(CombatRules.damage(ally_hit, &"torso", false, false, 1.0, null, {"combat.friendly_fire": "reduced"}).amount)
	var dmg_ally_full := float(CombatRules.damage(ally_hit, &"torso", false, false, 1.0, null, {"combat.friendly_fire": "full"}).amount)
	u.check(dmg_enemy_def > 0.0 and is_equal_approx(dmg_enemy_def, dmg_enemy_off)
		and is_equal_approx(dmg_ally_off, 0.0)
		and is_equal_approx(dmg_ally_red / dmg_enemy_def, 0.35)
		and is_equal_approx(dmg_ally_full, dmg_enemy_def),
		"CombatRules.damage scales ally hits by combat.friendly_fire while leaving enemy hits unchanged",
		[dmg_enemy_def, dmg_ally_off, dmg_ally_red, dmg_ally_full])

	u.check(CombatRules.max_attackers_for({}) == 3
		and CombatRules.max_attackers_for({"combat.max_attackers": 0, "combat.difficulty": "story"}) == 1
		and CombatRules.max_attackers_for({"combat.max_attackers": 0, "combat.difficulty": "forgiving"}) == 2
		and CombatRules.max_attackers_for({"combat.max_attackers": 0, "combat.difficulty": "easy"}) == 2
		and CombatRules.max_attackers_for({"combat.max_attackers": 0, "combat.difficulty": "normal"}) == 3
		and CombatRules.max_attackers_for({"combat.max_attackers": 0, "combat.difficulty": "hard"}) == 4
		and CombatRules.max_attackers_for({"combat.max_attackers": 0, "combat.difficulty": "brutal"}) == 5
		and CombatRules.max_attackers_for({"combat.max_attackers": 1, "combat.difficulty": "brutal"}) == 1
		and CombatRules.max_attackers_for({"combat.max_attackers": 6, "combat.difficulty": "forgiving"}) == 6
		and CombatRules.max_attackers_for({"combat.max_attackers": 99}) == 8,
		"combat.max_attackers derives from combat.difficulty at 0 and honors explicit clamped 1..8 overrides")

	# ------------------------------------------------------------------
	# 6. DefeatRules: combat.wounds & combat.npc_mercy
	# ------------------------------------------------------------------
	u.check(is_equal_approx(DefeatRules.wound_chance({}), 0.25)
		and is_equal_approx(DefeatRules.wound_chance({"combat.wounds": "off"}), 0.0)
		and is_equal_approx(DefeatRules.wound_chance({"combat.wounds": "rare"}), 0.1)
		and is_equal_approx(DefeatRules.wound_chance({"combat.wounds": "normal"}), 0.25)
		and is_equal_approx(DefeatRules.wound_chance({"combat.wounds": "harsh"}), 0.45)
		and not DefeatRules.harsh_wounds_enabled({})
		and not DefeatRules.harsh_wounds_enabled({"combat.wounds": "normal"})
		and DefeatRules.harsh_wounds_enabled({"combat.wounds": "harsh"}),
		"combat.wounds maps off/rare/normal/harsh wound chances and harsh_wounds_enabled cleanly")

	var prev_off := DefeatRules.preview(&"bandit", {}, [], 42, {"combat.wounds": "off"})
	var prev_harsh := DefeatRules.preview(&"bandit", {}, [], 42, {"combat.wounds": "harsh"})
	u.check(is_equal_approx(float(prev_off.get("wound_chance", -1.0)), 0.0)
		and is_equal_approx(float(prev_harsh.get("wound_chance", -1.0)), 0.45)
		and prev_off.has("outcome") and prev_off.has("situation_kind") and prev_off.has("weights"),
		"DefeatRules.preview exposes wound_chance from combat.wounds while keeping legacy keys intact",
		[prev_off.get("wound_chance"), prev_harsh.get("wound_chance")])

	u.check(is_equal_approx(DefeatRules.npc_mercy_scale({}), 1.0)
		and is_equal_approx(DefeatRules.npc_mercy_scale({"combat.npc_mercy": 0.0}), 0.0)
		and is_equal_approx(DefeatRules.npc_mercy_scale({"combat.npc_mercy": 2.0}), 2.0)
		and is_equal_approx(DefeatRules.npc_mercy_scale({"combat.npc_mercy": 9.0}), 2.0)
		and is_equal_approx(DefeatRules.npc_mercy_scale({"combat.npc_mercy": -3.0}), 0.0),
		"combat.npc_mercy clamps cleanly to [0.0, 2.0] with default 1.0")

	var w_legacy := DefeatRules.weights(&"bandit", {}, [])
	var w_def := DefeatRules.weights(&"bandit", {}, [], {"combat.npc_mercy": 1.0})
	var w_zero := DefeatRules.weights(&"bandit", {}, [], {"combat.npc_mercy": 0.0})
	var w_double := DefeatRules.weights(&"bandit", {}, [], {"combat.npc_mercy": 2.0})
	u.check(w_legacy == w_def
		and is_equal_approx(_sum_weights(w_zero), 0.0)
		and is_equal_approx(_sum_weights(w_double), _sum_weights(w_legacy) * 2.0),
		"combat.npc_mercy scales sparing outcome weights (0.0 -> 0, 1.0 -> exact legacy, 2.0 -> 2x)",
		[_sum_weights(w_zero), _sum_weights(w_legacy), _sum_weights(w_double)])

	var brawl_mercy_0 := 0
	var brawl_mercy_1 := 0
	var brawl_mercy_2 := 0
	for s_i in 200:
		if DefeatRules.preview(&"brawl", {}, [], s_i, {"combat.npc_mercy": 0.0}).outcome != &"none":
			brawl_mercy_0 += 1
		if DefeatRules.preview(&"brawl", {}, [], s_i, {"combat.npc_mercy": 1.0}).outcome != &"none":
			brawl_mercy_1 += 1
		if DefeatRules.preview(&"brawl", {}, [], s_i, {"combat.npc_mercy": 2.0}).outcome != &"none":
			brawl_mercy_2 += 1
	u.check(brawl_mercy_0 == 0 and brawl_mercy_1 > 0 and brawl_mercy_2 > brawl_mercy_1,
		"combat.npc_mercy shifts DefeatRules.preview brawl sparing outcomes (0.0->%d, 1.0->%d, 2.0->%d of 200)" % [
			brawl_mercy_0, brawl_mercy_1, brawl_mercy_2])

	# ------------------------------------------------------------------
	# 7. ValleySession: time.travel_compression & people.hardship_imprint
	# ------------------------------------------------------------------
	var setts: Array = s_light.chronicle.call(&"get_settlements")
	var dest_sid := 0
	for sv_v: Variant in setts:
		var sid_i := int((sv_v as Dictionary).get("id", 0))
		if sid_i > 0 and sid_i != s_light.active_settlement_id:
			dest_sid = sid_i
			break
	if dest_sid > 0:
		s_light.game_session.config_overrides["time.travel_compression"] = 180.0
		var p_norm := s_light.plan_settlement_travel(0, dest_sid, "trot")
		s_light.game_session.config_overrides["time.travel_compression"] = 360.0
		var p_fast := s_light.plan_settlement_travel(0, dest_sid, "trot")
		s_light.game_session.config_overrides.erase("time.travel_compression")
		u.check(bool(p_norm.get("ok", false)) and bool(p_fast.get("ok", false))
			and float(p_fast.get("real_seconds", 0.0)) < float(p_norm.get("real_seconds", 0.0))
			and is_equal_approx(float(p_fast.get("travel_compression", 0.0)), 360.0),
			"time.travel_compression scales real_seconds in ValleySession.plan_settlement_travel",
			[p_norm.get("real_seconds"), p_fast.get("real_seconds")])
	s_off.game_session.config_overrides["people.hardship_imprint"] = 0.0
	var h_off := s_off.record_life_hardship(0, "gaol")
	s_full.game_session.config_overrides["people.hardship_imprint"] = 1.5
	var h_on := s_full.record_life_hardship(0, "gaol")
	u.check(not bool(h_off.get("enabled", true)) and bool(h_on.get("enabled", false)),
		"people.hardship_imprint=0.0 disables HardshipImprint evaluation while >0.0 enables it",
		[h_off.get("enabled"), h_on.get("enabled")])

	# Clean release & strict zero-orphan check.
	s_off.release()
	s_light.release()
	s_full.release()
	s_off = null
	s_light = null
	s_full = null
	jm_off = null
	jm_light = null
	jm_full = null

	await process_frame
	var orphan_delta := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphan_base
	u.check(orphan_delta == 0, "zero orphan nodes leaked at exit", orphan_delta)
	quit(u.finish())
