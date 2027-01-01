extends SceneTree
## Wave 6B-2 Verification Suite: `ValleyCausalRipples` (All 9 Cross-System Causal Loops)
##
## Boots a real 2-slot headless `ValleySession` (`player_slots = [0, 1]`, full needs, live Chronicle)
## and proves all 9 cross-system causal loops, all 4 top-level coordinator entrypoints, negative
## controls, strict per-slot isolation (slot 1 untouched by slot 0 ripples), and 0 leaked orphan nodes.

const _Ripples = preload("res://scenes/valley/valley_causal_ripples.gd")

var _passed := 0
var _failed := 0
var _baseline_orphans := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_baseline_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_run.call_deferred()


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s%s" % [label, (" :: " + detail) if detail != "" else ""])


func _run() -> void:
	var vs := ValleySession.new()
	var boot := vs.boot({
		"seed": 424242,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0, 1],
		"starting_coin": 1600,
		"config_overrides": {
			"player.needs": "full",
		},
	})
	_ok(bool(boot.get("ok", false)), "boot 2-slot ValleySession (full needs)", str(boot))
	if not bool(boot.get("ok", false)):
		vs.release()
		quit(1)
		return

	# Enable telemetry and mount hub models / companions / codex for both slots
	vs.telemetry.set_enabled(true)
	vs.ensure_hub_models(0)
	vs.ensure_hub_models(1)
	vs.ensure_codex(0)
	vs.ensure_codex(1)
	vs.ensure_campcraft_sim(0)
	vs.ensure_gather_sim(0)
	vs.ensure_election_sim(0)
	vs.ensure_maritime_sim(0)
	vs.ensure_shipyard_sim(0)
	vs.ensure_astronomy_sim(0)
	vs.ensure_lair_sim(0)
	vs.ensure_boss_sim(0)
	vs.ensure_post_m14_seeded(0, false)

	# Ensure both slots are active in livelihoods, progression, and item ledger
	if not vs.livelihoods.has_slot(0):
		vs.livelihoods.on_join_slot(0, 1000, vs._current_chronicle_tick())
	if not vs.livelihoods.has_slot(1):
		vs.livelihoods.on_join_slot(1, 1001, vs._current_chronicle_tick())
	if not vs.progression.has_slot(0):
		vs.progression.on_join_slot(0, 1000, vs._current_chronicle_tick())
	if not vs.progression.has_slot(1):
		vs.progression.on_join_slot(1, 1001, vs._current_chronicle_tick())
	vs.progression.companion_party.recruit_companion(0, "comp_alden")
	vs.progression.companion_party.recruit_companion(1, "comp_alden")

	# Snapshot Slot-1 baseline state BEFORE any slot-0 ripples run
	var s1_coin_0 := vs.purse.coin(1)
	var s1_items_0 := vs.m9_world.item_ledger.list_items(1).size()
	var s1_goods_0: Dictionary = vs.surfaces.player_state(1).get("inventory", {}).duplicate(true)
	var s1_comp_0 := _companion_approval(vs, 1, "comp_alden")
	var s1_bounty_0 := int(vs.hub_cc.trials.bounty_by_slot.get(1, 0))
	var s1_crimes_0 := (vs.hub_cc.trials.crimes_by_slot.get(1, []) as Array).size()
	var s1_hunger_0 := float(vs.livelihoods.needs_disease.state_of(1).get("hunger", 0.0))
	var s1_fatigue_0 := float(vs.livelihoods.needs_disease.state_of(1).get("fatigue", 0.0))
	var s1_fam_gen_0 := int(vs.livelihoods.family.state_of(1).get("generation", 1))
	var s1_codex_0 := vs.codex.get_slot_discovered_ids(1).size()
	var s1_hardship_0 := (vs.get_hardship_record(1).get("life_events", []) as Array).size()
	var s1_fac_fid := _Ripples._pick_target_faction_id(vs.progression.faction_ledger, vs.active_settlement_id)
	var s1_rank_0 := int(((vs.progression.faction_ledger._slots[1]["factions"] as Dictionary)[s1_fac_fid] as Dictionary).get("rank_index", 0))

	# ==========================================================================
	# LOOP 1: Trial Verdicts (gaol_sentence, unpaid fined -> bankruptcy, exiled_outlaw, acquitted)
	# ==========================================================================
	var tick_before_gaol := vs._current_chronicle_tick()
	var hunger_before_gaol := float(vs.livelihoods.needs_disease.state_of(0).get("hunger", 0.0))
	var comp_before_gaol := _companion_approval(vs, 0, "comp_alden")
	var dh_before_gaol := vs.deed_history.size()
	var gaol_res := _Ripples.after_sim_command(vs, 0, &"trial_resolve", {}, {
		"ok": true,
		"docket": {
			"trial_id": 101,
			"slot": 0,
			"jurisdiction": "crown_watch",  # theme-lint: ok (canonical TrialSim jurisdiction)
			"verdict": "gaol_sentence",
			"gaol_days": 5,
			"fine_due_cp": 0,
			"fine_paid_cp": 0,
		},
	})
	_ok("trial_gaol_sentence" in (gaol_res.get("ripples", []) as Array), "Loop 1A: gaol_sentence ripple fired", str(gaol_res))
	_ok(vs._current_chronicle_tick() > tick_before_gaol, "Loop 1A: Chronicle advanced during gaol_sentence", "%d -> %d" % [tick_before_gaol, vs._current_chronicle_tick()])
	_ok(float(vs.livelihoods.needs_disease.state_of(0).get("hunger", 0.0)) > hunger_before_gaol, "Loop 1A: FullNeedsDisease ticked during gaol_sentence")
	_ok(vs.deed_history.size() > dh_before_gaol, "Loop 1A: deed_history appended on gaol_sentence")
	_ok(_companion_approval(vs, 0, "comp_alden") < comp_before_gaol, "Loop 1A: honest companion disapproved of conviction", "%d -> %d" % [comp_before_gaol, _companion_approval(vs, 0, "comp_alden")])
	_ok(not (vs.get_hardship_record(0).get("trait_deltas", {}) as Dictionary).is_empty(), "Loop 1A: gaol triggered HardshipImprint")
	_ok(int(vs.telemetry.slot_summary(0).get("first_deed_consequence_s", -1)) >= 0, "Loop 1A: BalanceTelemetryLog recorded trial consequence")

	# 1B: Unpaid fine triggers bankruptcy life event
	var life_ev_before_fine := (vs.get_hardship_record(0).get("life_events", []) as Array).size()
	var fine_res := _Ripples.after_sim_command(vs, 0, &"trial_resolve", {}, {
		"ok": true,
		"docket": {
			"trial_id": 102,
			"slot": 0,
			"jurisdiction": "crown_watch",  # theme-lint: ok (canonical TrialSim jurisdiction)
			"verdict": "fined",
			"fine_due_cp": 300,
			"fine_paid_cp": 50,
			"gaol_days": 0,
		},
	})
	_ok("trial_fine_bankruptcy" in (fine_res.get("ripples", []) as Array), "Loop 1B: unpaid fine triggered bankruptcy ripple", str(fine_res))
	_ok((vs.get_hardship_record(0).get("life_events", []) as Array).size() > life_ev_before_fine, "Loop 1B: bankruptcy recorded in hardship life_events")

	# 1C: Exiled outlaw reduces faction standing & records exile life event
	var standing_before_exile := int(((vs.progression.faction_ledger._slots[0]["factions"] as Dictionary)[s1_fac_fid] as Dictionary).get("standing", 0))
	var exile_res := _Ripples.after_sim_command(vs, 0, &"trial_resolve", {}, {
		"ok": true,
		"docket": {
			"trial_id": 103,
			"slot": 0,
			"jurisdiction": "crown_watch",  # theme-lint: ok (canonical TrialSim jurisdiction)
			"verdict": "exiled_outlaw",
			"gaol_days": 0,
		},
	})
	var standing_after_exile := int(((vs.progression.faction_ledger._slots[0]["factions"] as Dictionary)[s1_fac_fid] as Dictionary).get("standing", 0))
	_ok("trial_exiled_outlaw" in (exile_res.get("ripples", []) as Array), "Loop 1C: exiled_outlaw ripple fired", str(exile_res))
	_ok(standing_after_exile < standing_before_exile, "Loop 1C: exiled_outlaw reduced faction standing", "%d -> %d" % [standing_before_exile, standing_after_exile])

	# 1D: Acquitted emits Pardon notice & small positive companion approval
	var comp_before_acq := _companion_approval(vs, 0, "comp_alden")
	var acq_res := _Ripples.after_sim_command(vs, 0, &"trial_resolve", {}, {
		"ok": true,
		"docket": {
			"trial_id": 104,
			"slot": 0,
			"jurisdiction": "crown_watch",  # theme-lint: ok (canonical TrialSim jurisdiction)
			"verdict": "acquitted",
		},
	})
	_ok("trial_acquitted" in (acq_res.get("ripples", []) as Array), "Loop 1D: acquitted ripple fired", str(acq_res))
	_ok(bool((acq_res.get("details", {}) as Dictionary).get("notice_pushed", false)), "Loop 1D: Pardon notice pushed")
	_ok(_companion_approval(vs, 0, "comp_alden") > comp_before_acq, "Loop 1D: companion approved acquittal", "%d -> %d" % [comp_before_acq, _companion_approval(vs, 0, "comp_alden")])

	# ==========================================================================
	# LOOP 2: Election Outcomes (tally win -> Elder rank >= 4, codex; bribe/smear -> TrialSim crime)
	# ==========================================================================
	var codex_before_elec := vs.codex.get_slot_discovered_ids(0).size()
	var comp_before_elec := _companion_approval(vs, 0, "comp_alden")
	var tally_res := _Ripples.after_sim_command(vs, 0, &"election_tally", {"campaign_id": 1}, {
		"ok": true,
		"campaign_id": 1,
		"winner_id": "slot_0",
		"winner_votes": 6,
	})
	var promo_d: Dictionary = (tally_res.get("details", {}) as Dictionary).get("faction_promotion", {})
	var promoted_fid := String(promo_d.get("faction_id", s1_fac_fid))
	var slot0_rank := int(((vs.progression.faction_ledger._slots[0]["factions"] as Dictionary)[promoted_fid] as Dictionary).get("rank_index", 0))
	_ok("election_victory_elder_promoted" in (tally_res.get("ripples", []) as Array), "Loop 2A: election_tally win ripple fired", str(tally_res))
	_ok(slot0_rank >= 4, "Loop 2A: slot 0 promoted to Elder rank >= 4 (DirectiveDesk unlocked)", "rank=%d fid=%s" % [slot0_rank, promoted_fid])
	_ok(_companion_approval(vs, 0, "comp_alden") > comp_before_elec, "Loop 2A: companion approved election victory")
	_ok(vs.codex.get_slot_discovered_ids(0).size() > codex_before_elec, "Loop 2A: election victory discovered codex entry")

	# 2B: Election bribe witnessed -> crime recorded in hub_cc.trials
	var crimes_before_bribe := (vs.hub_cc.trials.crimes_by_slot.get(0, []) as Array).size()
	var bribe_res := _Ripples.after_sim_command(vs, 0, &"election_bribe", {"witnesses": 2, "offer_units": 90}, {
		"ok": true,
		"bribe_bp": 90,
		"scandal_added_bp": 45,
		"deed": {"witnessed": true},
	})
	_ok("election_bribe_crime" in (bribe_res.get("ripples", []) as Array), "Loop 2B: witnessed election_bribe recorded crime", str(bribe_res))
	_ok((vs.hub_cc.trials.crimes_by_slot.get(0, []) as Array).size() == crimes_before_bribe + 1, "Loop 2B: crime count incremented on witnessed bribe")

	# 2C: Election smear exposed -> crime recorded in hub_cc.trials
	var smear_res := _Ripples.after_sim_command(vs, 0, &"election_smear", {"exposed": true}, {
		"ok": true,
		"target_scandal_added": 20,
		"self_scandal_added": 30,
		"deed": {"exposed": true},
	})
	_ok("election_smear_crime" in (smear_res.get("ripples", []) as Array), "Loop 2C: exposed election_smear recorded crime", str(smear_res))
	_ok((vs.hub_cc.trials.crimes_by_slot.get(0, []) as Array).size() == crimes_before_bribe + 2, "Loop 2C: crime count incremented on exposed smear")

	# ==========================================================================
	# LOOP 3: Site Dungeon (loot_reward -> LootRoller ItemModel + coin; boss_slain/cleared -> weapon slay + promotion + bounty)
	# ==========================================================================
	var coin_before_loot := vs.purse.coin(0)
	var items_before_loot := vs.m9_world.item_ledger.list_items(0).size()
	var loot_rip := _Ripples.after_site_dungeon(vs, 0, "site_barrow_01", "loot_reward", "chest_north", {  # theme-lint: ok (synthetic site_id test token)
		"ok": true,
		"first": true,
		"events": ["looted"],
	})
	var loot_item_id := int((loot_rip.get("details", {}) as Dictionary).get("loot_item_id", 0))
	var loot_hoard_cp := int((loot_rip.get("details", {}) as Dictionary).get("hoard_coin_cp", 0))
	_ok("site_dungeon_loot_reward" in (loot_rip.get("ripples", []) as Array), "Loop 3A: site_dungeon loot_reward ripple fired", str(loot_rip))
	_ok(loot_item_id != 0 and vs.m9_world.item_ledger.list_items(0).size() == items_before_loot + 1, "Loop 3A: deterministic LootRoller ItemModel added to ItemLedger")
	_ok(loot_hoard_cp >= 40 and loot_hoard_cp <= 120, "Loop 3A: hoard coin in deterministic [40..120] cp", "hoard=%d" % loot_hoard_cp)
	_ok(vs.purse.coin(0) == coin_before_loot + loot_hoard_cp, "Loop 3A: purse reconciled with hoard coin", "%d + %d != %d" % [coin_before_loot, loot_hoard_cp, vs.purse.coin(0)])

	# Equip the rolled weapon in main_hand so boss_slain triggers record_slay + legendary promotion!
	var eq_res := vs.m9_world.item_ledger.submit_command(0, "equip_item", {"item_id": loot_item_id, "slot": "main_hand"})
	_ok(bool(eq_res.get("ok", false)), "Loop 3B setup: equipped rolled weapon in main_hand", str(eq_res))
	var coin_before_boss := vs.purse.coin(0)
	var heirlooms_before_boss := (vs.livelihoods.family.state_of(0).get("heirlooms", []) as Array).size()
	var combats_before_boss := int(vs.telemetry.slot_summary(0).get("combats_won", 0))
	var boss_rip := _Ripples.after_site_dungeon(vs, 0, "site_barrow_01", "slay", "Vault Warden", {  # theme-lint: ok (synthetic site_id test token)
		"ok": true,
		"first": true,
		"events": ["boss_slain", "cleared"],
	})
	var rolled_item := vs.m9_world.item_ledger.get_item(0, loot_item_id)
	_ok("site_dungeon_boss_slain" in (boss_rip.get("ripples", []) as Array) and "site_dungeon_cleared" in (boss_rip.get("ripples", []) as Array), "Loop 3B: boss_slain & cleared ripples fired", str(boss_rip))
	_ok("legendary_item_promoted" in (boss_rip.get("ripples", []) as Array), "Loop 3B: equipped weapon promoted to legendary on slay", str(boss_rip))
	_ok(rolled_item != null and rolled_item.promoted, "Loop 3B: ItemModel.promoted == true after boss_slain")
	_ok(vs.purse.coin(0) == coin_before_boss and int(((boss_rip.get("details", {}) as Dictionary)).get("bounty_cp", 0)) == 0, "Loop 3B: nothing is paid below: whoever wanted it ended pays, in the town (PlaceAskers)", "delta=%d" % (vs.purse.coin(0) - coin_before_boss))
	PlaceAskers.pays_in_town = false
	var coin_below := vs.purse.coin(0)
	_Ripples.after_site_dungeon(vs, 0, "site_barrow_02", "slay", "Vault Warden", {"ok": true, "first": true, "events": ["boss_slain", "cleared"]})      # theme-lint: ok (synthetic site_id test token)
	PlaceAskers.pays_in_town = true
	_ok(vs.purse.coin(0) == coin_below + 250, "Loop 3B planted: with the switch back the coin is credited below again (+150 boss + 100 clear)", "delta=%d" % (vs.purse.coin(0) - coin_below))
	_ok((vs.livelihoods.family.state_of(0).get("heirlooms", []) as Array).size() > heirlooms_before_boss, "Loop 3B: legendary weapon registered as family heirloom")
	_ok(int(vs.telemetry.slot_summary(0).get("combats_won", 0)) == combats_before_boss + 1, "Loop 3B: telemetry recorded combat win")

	# ==========================================================================
	# LOOP 4: Campcraft, Gathering & Legendary Craft Promotion
	# ==========================================================================
	# 4A: camp_cook -> feeds FullNeedsDisease
	vs.livelihoods.needs_disease.tick_hours(0, 12.0, {"tick": vs._current_chronicle_tick(), "settlement_id": vs.active_settlement_id})
	var hunger_before_cook := float(vs.livelihoods.needs_disease.state_of(0).get("hunger", 0.0))
	var cook_rip := _Ripples.after_sim_command(vs, 0, &"camp_cook", {"recipe": "venison_pottage"}, {
		"ok": true,
		"meal": {"recipe_id": "venison_pottage", "label": "Venison Pottage", "quality": 0.85, "warmth_milli_c": 2400, "stamina_buff_milli": 160, "spoiled": false},
	})
	_ok("camp_cook_fed_needs" in (cook_rip.get("ripples", []) as Array), "Loop 4A: camp_cook ripple fired", str(cook_rip))
	_ok(float(vs.livelihoods.needs_disease.state_of(0).get("hunger", 0.0)) < hunger_before_cook, "Loop 4A: camp_cook reduced hunger in FullNeedsDisease")

	# 4B: camp_sharpen -> repairs worn weapon in ItemLedger AND damaged armour in M9ArmourMaterials
	var dur_worn := 0
	var dur_max := 0
	if rolled_item != null:
		vs.m9_world.item_ledger.submit_command(0, "wear_item", {"item_id": loot_item_id, "hits_lost": 35})
		dur_worn = int(rolled_item.condition.get("durability_hits", 0))
		dur_max = int(rolled_item.condition.get("max_durability_hits", 0))
	if not vs.m9_world.armour.has_slot(0):  # theme-lint: ok (M9ArmourMaterials API)
		vs.m9_world.armour.register_slot(0)  # theme-lint: ok (M9ArmourMaterials API)
	vs.m9_world.armour.equip_piece(0, "torso", "con.leather", "leather", {"condition": 0.55})  # theme-lint: ok (M9ArmourMaterials API)
	var sharp_w := _Ripples.after_sim_command(vs, 0, &"camp_sharpen", {"mode": "blade"}, {"ok": true})  # theme-lint: ok (CampcraftHearthSim sharpen mode)
	var sharp_a := _Ripples.after_sim_command(vs, 0, &"camp_sharpen", {"mode": "armour"}, {"ok": true})  # theme-lint: ok (CampcraftHearthSim sharpen mode)
	var torso_cond := float(((vs.m9_world.armour.get_slot_armour(0).get("pieces", {}) as Dictionary).get("torso", {}) as Dictionary).get("condition", 0.0))  # theme-lint: ok (M9ArmourMaterials API)
	_ok(rolled_item != null and "camp_sharpen_repaired_gear" in (sharp_w.get("ripples", []) as Array) and int(rolled_item.condition.get("durability_hits", 0)) == dur_max and dur_worn < dur_max, "Loop 4B: camp_sharpen repaired main_hand weapon", "%d -> %d/%d" % [dur_worn, int(rolled_item.condition.get("durability_hits", 0)) if rolled_item != null else -1, dur_max])
	_ok("camp_sharpen_repaired_gear" in (sharp_a.get("ripples", []) as Array) and torso_cond > 0.55, "Loop 4B: camp_sharpen repaired equipped M9 armour piece", "cond=%.2f" % torso_cond)

	# 4C: camp_night_watch -> sleep_rest reduces fatigue
	vs.livelihoods.needs_disease.tick_hours(0, 18.0, {"tick": vs._current_chronicle_tick(), "settlement_id": vs.active_settlement_id})
	var fat_before_watch := float(vs.livelihoods.needs_disease.state_of(0).get("fatigue", 0.0))
	var watch_rip := _Ripples.after_sim_command(vs, 0, &"camp_night_watch", {}, {"ok": true, "sleep_hours": 8.0, "fire_lit": true})
	_ok("camp_night_watch_rested" in (watch_rip.get("ripples", []) as Array), "Loop 4C: camp_night_watch ripple fired", str(watch_rip))
	_ok(float(vs.livelihoods.needs_disease.state_of(0).get("fatigue", 0.0)) < fat_before_watch, "Loop 4C: camp_night_watch reduced fatigue")

	# 4D: gather_forage / gather_mine / gather_hunt -> mapped goods credited in ValleySurfaces & reconciled
	var inv_before_g: Dictionary = (vs.surfaces.player_state(0).get("inventory", {}) as Dictionary).duplicate(true)
	var g1 := _Ripples.after_sim_command(vs, 0, &"gather_hunt", {}, {"ok": true, "item_id": "venison", "qty": 3})
	var g2 := _Ripples.after_sim_command(vs, 0, &"gather_mine", {}, {"ok": true, "item_id": "iron_ore", "qty": 2})  # theme-lint: ok (canonical gather ore id)
	var g3 := _Ripples.after_sim_command(vs, 0, &"gather_forage", {}, {"ok": true, "item_id": "herbs", "qty": 4})
	var inv_after_g: Dictionary = vs.surfaces.player_state(0).get("inventory", {}) as Dictionary
	_ok("gather_credited_market_goods" in (g1.get("ripples", []) as Array) and int(inv_after_g.get(&"meat_fish", 0)) == int(inv_before_g.get(&"meat_fish", 0)) + 3, "Loop 4D: gather_hunt venison -> meat_fish (+3)")
	_ok("gather_credited_market_goods" in (g2.get("ripples", []) as Array) and int(inv_after_g.get(&"iron", 0)) == int(inv_before_g.get(&"iron", 0)) + 2, "Loop 4D: gather_mine iron_ore -> iron (+2)")  # theme-lint: ok (canonical market good id)
	_ok("gather_credited_market_goods" in (g3.get("ripples", []) as Array) and int(inv_after_g.get(&"grain", 0)) == int(inv_before_g.get(&"grain", 0)) + 4, "Loop 4D: gather_forage herbs -> grain (+4)")

	# 4E: name_item with promoted == true -> NoticeFeed + deed_history + family heirloom + codex
	var name_res := vs.m9_world.item_ledger.submit_command(0, "name_item", {"item_id": loot_item_id, "name": "Dawnbreaker"})
	var dh_before_leg := vs.deed_history.size()
	var leg_rip := _Ripples.after_sim_command(vs, 0, &"name_item", {"item_id": loot_item_id}, name_res)
	_ok("legendary_item_promoted" in (leg_rip.get("ripples", []) as Array), "Loop 4E: promoted name_item triggered legendary ripple", str(leg_rip))
	_ok(vs.deed_history.size() > dh_before_leg, "Loop 4E: legendary promotion appended deed_history")

	# ==========================================================================
	# LOOP 5: War & Sea (siege_bombard/wall_repair/siege_lift + maritime_smuggle_cove caught + salvage/shipyard)
	# ==========================================================================
	var sid_s := vs.active_settlement_id
	var cond_before_siege := int(vs.get_structure_state(sid_s).get("granary_condition", 100))
	var bomb_rip := _Ripples.after_sim_command(vs, 0, &"siege_bombard", {"settlement_id": sid_s, "volleys": 2}, {
		"ok": true,
		"settlement_id": sid_s,
		"volleys": 2,
		"section_breached": true,
		"wall_breached": true,
	})
	var st_after_bomb := vs.get_structure_state(sid_s)
	_ok("siege_world_state_updated" in (bomb_rip.get("ripples", []) as Array), "Loop 5A: siege_bombard ripple fired", str(bomb_rip))
	_ok(int(st_after_bomb.get("granary_condition", 100)) < cond_before_siege and int(st_after_bomb.get("siege_breaches", 0)) >= 1, "Loop 5A: siege_bombard damaged structure_state & tracked breaches", str(st_after_bomb))
	_ok(vs.music_director != null, "Loop 5A: siege_bombard synced AdaptiveMusicDirector context")

	var cond_after_bomb := int(st_after_bomb.get("granary_condition", 0))
	var rep_rip := _Ripples.after_sim_command(vs, 0, &"wall_repair", {"settlement_id": sid_s}, {
		"ok": true,
		"settlement_id": sid_s,
		"hp_restored": 30.0,
		"wall_breached": false,
	})
	_ok("siege_world_state_updated" in (rep_rip.get("ripples", []) as Array) and int(vs.get_structure_state(sid_s).get("granary_condition", 0)) > cond_after_bomb, "Loop 5B: wall_repair restored structure_state granary_condition")

	# 5C: maritime_smuggle_cove caught -> forwarded to hub_cc.trials
	var crimes_before_smug := (vs.hub_cc.trials.crimes_by_slot.get(0, []) as Array).size()
	var smug_rip := _Ripples.after_sim_command(vs, 0, &"maritime_smuggle_cove", {}, {
		"ok": true,
		"caught": true,
		"fine_cp": 140,
		"bounty_cp": 190,
	})
	_ok("maritime_smuggle_crime" in (smug_rip.get("ripples", []) as Array) and (vs.hub_cc.trials.crimes_by_slot.get(0, []) as Array).size() == crimes_before_smug + 1, "Loop 5C: caught maritime_smuggle_cove forwarded crime to TrialSim", str(smug_rip))

	# 5D: maritime_salvage_wreck -> deed_history + codex discovery
	var dh_before_sea := vs.deed_history.size()
	var salv_rip := _Ripples.after_sim_command(vs, 0, &"maritime_salvage_wreck", {}, {"ok": true, "wreck_id": 7})
	_ok("maritime_deed_recorded" in (salv_rip.get("ripples", []) as Array) and vs.deed_history.size() > dh_before_sea, "Loop 5D: maritime_salvage_wreck recorded deed & codex", str(salv_rip))

	# ==========================================================================
	# LOOP 7: Stealth Caught (pickpocket caught + heist alarm + negative control uncaught)
	# ==========================================================================
	var crimes_before_stl := (vs.hub_cc.trials.crimes_by_slot.get(0, []) as Array).size()
	var stealth_safe := _Ripples.after_sim_command(vs, 0, &"stealth_pickpocket", {"npc_id": 55}, {
		"ok": true,
		"caught": false,
		"alarm": false,
		"detected": false,
	})
	_ok((stealth_safe.get("ripples", []) as Array).is_empty() and (vs.hub_cc.trials.crimes_by_slot.get(0, []) as Array).size() == crimes_before_stl, "Loop 7 NEGATIVE CONTROL: uncaught pickpocket records zero crime")

	var stealth_caught := _Ripples.after_sim_command(vs, 0, &"stealth_pickpocket", {"npc_id": 55}, {
		"ok": false,
		"caught": true,
		"witnessed": true,
		"crime": {"bounty_delta": 55, "witness_ids": [55]},
	})
	_ok("stealth_caught_crime_recorded" in (stealth_caught.get("ripples", []) as Array), "Loop 7A: caught pickpocket (ok=false) fired crime ripple", str(stealth_caught))
	_ok((vs.hub_cc.trials.crimes_by_slot.get(0, []) as Array).size() == crimes_before_stl + 1, "Loop 7A: caught pickpocket added crime to TrialSim")
	_ok(bool((stealth_caught.get("details", {}) as Dictionary).get("notice_pushed", false)), "Loop 7A: caught pickpocket pushed mapped NoticeFeed deed")

	var heist_alarm := _Ripples.after_sim_command(vs, 0, &"heist_lockpick_tension", {"lock_id": "lock_strongbox_01"}, {
		"ok": true,
		"outcome": "PICK_SNAP",
		"noise": {"alarmed_guards": [401]},
	})
	_ok("stealth_caught_crime_recorded" in (heist_alarm.get("ripples", []) as Array) and (vs.hub_cc.trials.crimes_by_slot.get(0, []) as Array).size() == crimes_before_stl + 2, "Loop 7B: heist alarm forwarded crime to TrialSim", str(heist_alarm))

	# ==========================================================================
	# LOOP 8: Daily World Sync (Astronomy -> StealthSim/LairSim/BossSim/ReligionSim/Omens + Maritime weather sync)
	# ==========================================================================
	# Find an upcoming Blood Moon or Eclipse day so we also prove live omen notice emission!
	var cur_astro_day := int(vs.astronomy_sim.current_tick / AstronomyOmensSim.TICKS_PER_DAY)
	var scan := vs.astronomy_sim.scan_celestial_events(cur_astro_day, 120)
	var omen_day := cur_astro_day + 1
	if not (scan.get("blood_moons", []) as Array).is_empty():
		omen_day = int(((scan["blood_moons"] as Array)[0] as Dictionary).get("total_days", omen_day))
	elif not (scan.get("solar_eclipses", []) as Array).is_empty():
		omen_day = int(((scan["solar_eclipses"] as Array)[0] as Dictionary).get("total_days", omen_day))
	vs.astronomy_sim.set_time(omen_day * AstronomyOmensSim.TICKS_PER_DAY + 22 * AstronomyOmensSim.TICKS_PER_HOUR, "clear")
	vs.weather_sim.weather_state = "storm"
	vs.maritime_sim.weather_state = "clear"

	var day_rip := _Ripples.on_day_advanced(vs, 1, "clear")
	var day_det: Dictionary = day_rip.get("details", {})
	var coupled_arr: Array = day_det.get("astronomy_coupled", [])
	_ok("astronomy_world_synced" in (day_rip.get("ripples", []) as Array), "Loop 8A: on_day_advanced synced AstronomyOmensSim", str(day_rip))
	_ok("stealth" in coupled_arr and "lair" in coupled_arr and "boss" in coupled_arr and "religion" in coupled_arr, "Loop 8A: astronomy coupled into stealth/lair/boss/religion", str(coupled_arr))
	_ok("astronomy_omens_emitted" in (day_rip.get("ripples", []) as Array), "Loop 8A: celestial omen notices emitted on omen day", str(day_det.get("astronomy_omens", {})))
	_ok("maritime_weather_synced" in (day_rip.get("ripples", []) as Array) and vs.maritime_sim.weather_state == "storm", "Loop 8B: WeatherClimateSim synced into MaritimeShippingSim", "maritime_weather=%s" % vs.maritime_sim.weather_state)

	# ==========================================================================
	# LOOP 9: Heir Succession (PropertyDeeds inheritance claim + ItemLedger heirlooms + Chronicle childhood HardshipImprint)
	# ==========================================================================
	# Setup family lineage & heir for slot 0 + probate building 19 (patron Edric Vale -> will_heir_slot = 0)
	vs.livelihoods.family.init_lineage(0, "Aldric", "Vale", 1000, 500, 40)
	vs.livelihoods.family.register_suitor(0, 8801, "Maren", "wildflower_wreath", "rotten_fish", 92)
	vs.livelihoods.family.propose_marriage(0, 8801, 5)
	var child_r := vs.livelihoods.family.welcome_child(0, "Bram", 10, true)
	_ok(bool(child_r.get("ok", false)), "Loop 9 setup: welcomed heir child Bram", str(child_r))

	# Probate patron property #19 (which defaults to will_heir_slot = 0) or register a probated willed property for slot 0
	var prob_bid := 9019
	vs.progression.property_deeds.register_property({
		"building_id": prob_bid,
		"settlement_id": vs.active_settlement_id,
		"settlement_name": vs.settlement_name(vs.active_settlement_id),
		"label": "Vale Manor #9019",
		"building_type": "townhouse",
		"culture": "hearthfolk",
		"biome": "temperate_meadow",
		"lot": [5000, 5000, 5200, 5200],
		"storeys": 2,
		"plan_seed": 771122,
		"condition": "new",
		"deed_value": 400,
		"upkeep_cp": 15,
		"min_standing": 0,
		"available_for_sale": false,
		"storage_chest_id": "chest_9019",
		"npc_owner_id": 72057594037999019,
		"npc_owner_name": "Elder Edric Vale",
		"npc_alive": true,
		"will_heir_slot": 0,
		"will_heir_relation": "kin_will",
	})
	var prob_res := vs.progression.property_deeds.record_notable_death(72057594037999019, vs._current_chronicle_tick())
	_ok(bool(prob_res.get("ok", false)), "Loop 9 setup: opened probate on willed property #9019", str(prob_res))

	var succ_res := vs.livelihoods.family.execute_heir_succession(0, "retirement", 15, vs.livelihoods.homesteads)
	_ok(bool(succ_res.get("ok", false)), "Loop 9 setup: execute_heir_succession succeeded", str(succ_res))
	var heir_pid := int(succ_res.get("heir_person_id", 0))
	var heir_rip := _Ripples.after_sim_command(vs, 0, &"heir_succeed", {"cause": "retirement"}, succ_res)
	var heir_det: Dictionary = heir_rip.get("details", {})
	var claimed_b: Array = heir_det.get("claimed_buildings", [])
	var trans_hl: Array = heir_det.get("transferred_heirlooms", [])
	_ok("heir_succession_completed" in (heir_rip.get("ripples", []) as Array), "Loop 9: heir_succeed ripple fired", str(heir_rip))
	_ok(prob_bid in claimed_b and int((vs.progression.property_deeds.properties[prob_bid] as Dictionary).get("owner_slot", -1)) == 0, "Loop 9: PropertyDeeds.claim_inheritance transferred willed building to slot 0", str(claimed_b))
	_ok(rolled_item != null and loot_item_id in trans_hl and rolled_item.holder_id == heir_pid and rolled_item.owner_of_record == heir_pid, "Loop 9: heirloom transferred to heir_person_id in ItemLedger", "holder=%d heir=%d" % [rolled_item.holder_id if rolled_item != null else -1, heir_pid])
	_ok(heir_det.get("heir_hardship_imprint") is Dictionary and (heir_det["heir_hardship_imprint"] as Dictionary).has("trait_deltas"), "Loop 9: heir childhood HardshipImprint evaluated from Chronicle")
	_ok(bool(heir_det.get("notice_pushed", false)), "Loop 9: Succession NoticeFeed event pushed")

	# ==========================================================================
	# LOOP 6: Life Events (acute_illness/defeat -> HardshipImprint + Telemetry + Ironman fatal permadeath)
	# ==========================================================================
	var defeats_before_l6 := int(vs.telemetry.slot_summary(0).get("deaths", 0))
	var ill_rip := _Ripples.on_life_event(vs, 0, "acute_illness", {"severity": 1.4, "fatal": false})
	var ill_h: Dictionary = (ill_rip.get("details", {}) as Dictionary).get("hardship", {})
	var ill_deltas: Dictionary = ill_h.get("trait_deltas", {})
	var has_nonzero_delta := false
	for k: Variant in ill_deltas.keys():
		var dv := int(ill_deltas[k])
		_ok(dv >= -15 and dv <= 15, "Loop 6A: trait_delta[%s]=%d bounded within [-15, 15]" % [String(k), dv])
		if dv != 0:
			has_nonzero_delta = true
	_ok("life_hardship_imprinted" in (ill_rip.get("ripples", []) as Array) and has_nonzero_delta, "Loop 6A: acute_illness produced bounded non-zero HardshipImprint", str(ill_deltas))

	# 6B: Ironman fatal death -> auto heir succession + AutosaveManager.on_player_death_ironman
	vs.livelihoods.family.welcome_child(0, "Rowan", 20, true)
	var gen_before_ironman := int(vs.livelihoods.family.state_of(0).get("generation", 2))
	vs.game_session.ironman = true
	vs.game_session.world_id = "test_ironman_causal_ripples"
	var am := vs.ensure_autosave_manager()
	var tmp_saves_root := OS.get_user_data_dir().path_join("causal_ripples_ironman_test_saves")
	am.set_saves_root(tmp_saves_root)
	var iron_rip := _Ripples.on_life_event(vs, 0, "drowned", {"fatal": true, "severity": 2.0})
	var gen_after_ironman := int(vs.livelihoods.family.state_of(0).get("generation", 2))
	var iron_close: Dictionary = (iron_rip.get("details", {}) as Dictionary).get("ironman_closed", {})
	_ok("ironman_heir_succeeded" in (iron_rip.get("ripples", []) as Array) and gen_after_ironman == gen_before_ironman + 1, "Loop 6B: ironman fatal death executed heir succession", "gen %d -> %d" % [gen_before_ironman, gen_after_ironman])
	_ok("ironman_permadeath_closed" in (iron_rip.get("ripples", []) as Array) and bool(iron_close.get("ok", false)), "Loop 6B: ironman fatal death called AutosaveManager.on_player_death_ironman", str(iron_close))
	_ok(int(vs.telemetry.slot_summary(0).get("deaths", 0)) == defeats_before_l6 + 1, "Loop 6B: telemetry logged fatal death")

	# Clean up temporary ironman save root if created
	_remove_dir_recursive(tmp_saves_root)

	# ==========================================================================
	# STRICT MULTIPLAYER SLOT-1 ISOLATION AUDIT
	# ==========================================================================
	_ok(vs.purse.coin(1) == s1_coin_0, "Isolation: Slot 1 coin untouched", "%d vs %d" % [s1_coin_0, vs.purse.coin(1)])
	_ok(vs.m9_world.item_ledger.list_items(1).size() == s1_items_0, "Isolation: Slot 1 ItemLedger untouched")
	_ok(vs.surfaces.player_state(1).get("inventory", {}) == s1_goods_0, "Isolation: Slot 1 market goods untouched")
	_ok(_companion_approval(vs, 1, "comp_alden") == s1_comp_0, "Isolation: Slot 1 companion approval untouched")
	_ok(int(vs.hub_cc.trials.bounty_by_slot.get(1, 0)) == s1_bounty_0, "Isolation: Slot 1 bounty untouched")
	_ok((vs.hub_cc.trials.crimes_by_slot.get(1, []) as Array).size() == s1_crimes_0, "Isolation: Slot 1 crime ledger untouched")
	_ok(is_equal_approx(float(vs.livelihoods.needs_disease.state_of(1).get("hunger", 0.0)), s1_hunger_0), "Isolation: Slot 1 hunger untouched")
	_ok(is_equal_approx(float(vs.livelihoods.needs_disease.state_of(1).get("fatigue", 0.0)), s1_fatigue_0), "Isolation: Slot 1 fatigue untouched")
	_ok(int(vs.livelihoods.family.state_of(1).get("generation", 1)) == s1_fam_gen_0, "Isolation: Slot 1 family generation untouched")
	_ok(vs.codex.get_slot_discovered_ids(1).size() == s1_codex_0, "Isolation: Slot 1 codex discoveries untouched")
	_ok((vs.get_hardship_record(1).get("life_events", []) as Array).size() == s1_hardship_0, "Isolation: Slot 1 hardship record untouched")
	var s1_rank_after := int(((vs.progression.faction_ledger._slots[1]["factions"] as Dictionary)[s1_fac_fid] as Dictionary).get("rank_index", 0))
	_ok(s1_rank_after == s1_rank_0, "Isolation: Slot 1 faction rank untouched")

	# ==========================================================================
	# TEARDOWN & ZERO ORPHAN NODE ASSERTION
	# ==========================================================================
	vs.release()
	vs = null
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(orphans_after <= _baseline_orphans, "Zero leaked orphan nodes", "baseline=%d after=%d" % [_baseline_orphans, orphans_after])

	print("=== test_valley_causal_ripples: %d passed, %d failed (orphans=%d) ===" % [_passed, _failed, orphans_after - _baseline_orphans])
	quit(0 if _failed == 0 else 1)


func _companion_approval(vs: ValleySession, slot: int, comp_id: String) -> int:
	var c: Dictionary = vs.progression.companion_party.get_companion(slot, comp_id)
	return int(c.get("approval", 0))


func _remove_dir_recursive(abs_path: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_path):
		return
	var dir := DirAccess.open(abs_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fn := dir.get_next()
	while fn != "":
		if fn != "." and fn != "..":
			var full := abs_path.path_join(fn)
			if dir.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		fn = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(abs_path)
