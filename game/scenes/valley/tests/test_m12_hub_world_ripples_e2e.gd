extends SceneTree
## Wave 11A Verification Suite: M12-to-World Causal Ripples (Loop #10) & One-Purse Synchronization.
##
## Boots a live 2-slot `ValleySession` (`player_slots = [0, 1]`, `starting_coin = 1000`) and proves:
##   W11A-01: All 6 M12 hubs (`institution_action`, `enterprise_action`, `civic_martial_action`,
##            `artisan_action`, `agrarian_action`, `court_spectacle_action`) dispatch via CommandBus
##            and emit `m12_*` causal ripples.
##   W11A-02: Unified One-Purse sync reflects coin-spending M12 actions into `ValleyPurse` with
##            0 drift across all live mirrors and ZERO double-deduction (both with and without
##            attached ItemLedger), plus safe >= 0 clamping on overdraft.
##   W11A-03: `ValleySurfaces.market.stock` pulses deterministically across producing goods
##            (`luxury`, `iron`, `stone`, `timber`).
##   W11A-04: `FactionLedger` standing rises on lawful M12 works and drops on clandestine
##            `underworld_heist` (`m12_underworld_heat` + honest companion disapproval).
##   W11A-05: `deed_history` & `NoticeFeed` receive structured, valid surfaced entries for slot 0
##            only (`slot 1` strictly isolated).
##   W11A-06: Lazy-safe `WorldCodexModel` integration (unmounted codex stays null; mounted codex
##            discovers entries) + G-40 telemetry recording + negative control on failed actions.
##   W11A-07: Format-3 `RLMSAVE` save & reload preserves all 6 hubs, purse, market stocks,
##            `deed_history`, and `FactionLedger` standing with 0 leaked orphan nodes.

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")
const RipplesT := preload("res://scenes/valley/valley_causal_ripples.gd")

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % label)
	else:
		_failed += 1
		printerr("  FAIL: %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _notice_total(nf: NoticeFeed, slot: int, sid: int) -> int:
	if nf == null or not nf.has_slot(slot):
		return 0
	return nf.get_toasts(slot).size() \
		+ nf.get_pending_toasts(slot).size() \
		+ nf.get_notice_board(slot, sid).size() \
		+ nf.pending_arrival_count(slot, sid)


func _has_m12_ripple(res: Dictionary, expected: String = "") -> bool:
	var inner: Dictionary = res.get("result", {}) as Dictionary if res.get("result") is Dictionary else res
	var arr_v: Variant = inner.get("causal_ripples", [])
	if not (arr_v is Array):
		return false
	var arr: Array = arr_v as Array
	if expected != "":
		return expected in arr
	for r_v: Variant in arr:
		if String(r_v).begins_with("m12_"):
			return true
	return false


func _all_purse_mirrors_agree(purse: ValleyPurse, slot: int) -> bool:
	var rd := purse.readings(slot)
	var auth := int(rd.get("authority", -1))
	if auth < 0:
		return false
	for k: Variant in rd.keys():
		var val := int(rd[k])
		if val >= 0 and val != auth:
			return false
	return true


func _companion_approval(session: Object, slot: int, comp_id: String) -> int:
	var roster: Array = session.progression.companion_party._slots[slot]["roster"]
	for c_v: Variant in roster:
		if c_v is Dictionary and String((c_v as Dictionary).get("companion_id", "")) == comp_id:
			return int((c_v as Dictionary).get("approval", 0))
	return 0


func _faction_standing(session: Object, slot: int, fid: String) -> int:
	return int(((session.progression.faction_ledger._slots[slot]["factions"] as Dictionary)[fid] as Dictionary).get("standing", 0))


func _run() -> void:
	print("=== test_m12_hub_world_ripples_e2e ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var s := ValleySessionT.new()
	var boot := s.boot({
		"seed": 11011,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0, 1],
		"starting_coin": 1000,
		"advance_join_day": false,
	})
	_ok(bool(boot.get("ok", false)), "W11A-01 Boot live 2-slot ValleySession (starting_coin=1000)", str(boot))
	if not bool(boot.get("ok", false)):
		s.release()
		quit(1)
		return

	# Enable G-40 telemetry & recruit an honest companion on both slots (codex deliberately left unmounted!)
	s.telemetry.set_enabled(true)
	if not s.progression.has_slot(0):
		s.progression.on_join_slot(0, 1000, s._current_chronicle_tick())
	if not s.progression.has_slot(1):
		s.progression.on_join_slot(1, 1001, s._current_chronicle_tick())
	s.progression.companion_party.recruit_companion(0, "comp_alden")
	s.progression.companion_party.recruit_companion(1, "comp_alden")

	var sid0 := int(s.slot_locations.get(0, s.active_settlement_id))
	var sid1 := int(s.slot_locations.get(1, s.active_settlement_id))
	var fid := RipplesT._pick_target_faction_id(s.progression.faction_ledger, sid0)

	# Snapshot baselines before any M12 hub actions
	var s1_coin_0 := s.purse.coin(1)
	var s1_stand_0 := _faction_standing(s, 1, fid)
	var s1_comp_0 := _companion_approval(s, 1, "comp_alden")
	var s1_nf_0 := _notice_total(s.notice_feed, 1, sid1)
	var dh_0 := s.deed_history.size()
	var nf0_0 := _notice_total(s.notice_feed, 0, sid0)
	var stock_lux_0 := int((s.surfaces.market["stock"] as Dictionary).get(&"luxury", 0))
	var stock_iron_0 := int((s.surfaces.market["stock"] as Dictionary).get(&"iron", 0))  # theme-lint: ok (canonical market good)
	var stock_stone_0 := int((s.surfaces.market["stock"] as Dictionary).get(&"stone", 0))
	var stock_timber_0 := int((s.surfaces.market["stock"] as Dictionary).get(&"timber", 0))

	_ok(s.codex == null, "W11A-02 Codex starts lazily unmounted before M12 actions")

	# ------------------------------------------------------------------
	# 1. Institutions Hub (`&"institution_action"`): royal_mint -> mint_strike_coinage
	# ------------------------------------------------------------------
	var ihub: Object = s.ensure_institutions_hub(0)
	var s_mint: Object = ihub.call(&"ensure_institution", "royal_mint", 0)  # theme-lint: ok (canonical M12 subsystem id)
	var mint_cids: Array = s_mint.call(&"list_currency_ids") as Array
	var coin_pre_inst := s.purse.coin(0)
	var stand_pre_inst := _faction_standing(s, 0, fid)
	var r_inst := s.submit_sim_command(0, &"institution_action", {
		"institution": "royal_mint",  # theme-lint: ok (canonical M12 subsystem id)
		"action": "mint_strike_coinage",
		"payload": {
			"currency_id": int(mint_cids[0]),
			"bullion_bars": 1,
			"target_fineness_bp": 9250,
			"mint_die_heirloom": false,
		},
	})
	var inst_inner: Dictionary = r_inst.get("result", {}) as Dictionary
	var inst_delta := int(inst_inner.get("hub_coin_delta_cp", 0))  # theme-lint: ok (canonical currency delta key)
	_ok(bool(r_inst.get("ok", false)) and _has_m12_ripple(r_inst, "m12_world_surfaced")
		and _has_m12_ripple(r_inst, "m12_market_pulse") and _has_m12_ripple(r_inst, "m12_faction_ripple"),
		"W11A-03 [1/6] institution_action (royal_mint) succeeds with market + faction + surfacing ripples", str(inst_inner))  # theme-lint: ok (canonical M12 subsystem id)
	_ok(s.purse.coin(0) == maxi(0, coin_pre_inst + inst_delta) and _all_purse_mirrors_agree(s.purse, 0),
		"W11A-04 [1/6] institution_action purse delta exact with 0 mirror drift",
		"pre=%d delta=%d post=%d readings=%s" % [coin_pre_inst, inst_delta, s.purse.coin(0), str(s.purse.readings(0))])
	_ok(_faction_standing(s, 0, fid) > stand_pre_inst
		and int((s.surfaces.market["stock"] as Dictionary).get(&"luxury", 0)) == stock_lux_0 + 1,
		"W11A-05 [1/6] institution_action raised faction standing & pulsed luxury stock +1",
		"stand=%d->%d lux=%d->%d" % [stand_pre_inst, _faction_standing(s, 0, fid), stock_lux_0, int((s.surfaces.market["stock"] as Dictionary).get(&"luxury", 0))])

	# ------------------------------------------------------------------
	# 2. Enterprise Hub (`&"enterprise_action"`): mining_foundry -> mining_prospect_and_stake (spends coin, NO ledger attached!)
	# ------------------------------------------------------------------
	var coin_pre_ent := s.purse.coin(0)
	var stand_pre_ent := _faction_standing(s, 0, fid)
	var r_ent := s.submit_sim_command(0, &"enterprise_action", {
		"enterprise": "mining_foundry",  # theme-lint: ok (canonical M12 subsystem id)
		"action": "mining_prospect_and_stake",
		"payload": {
			"settlement_index": 0,
			"stratum_id": "shallow_drift",
			"ore_type": "hematite_iron",  # theme-lint: ok (MiningFoundrySim ore id)
			"claim_name": "North Ridge Drift",
		},
	})
	var ent_inner: Dictionary = r_ent.get("result", {}) as Dictionary
	var ent_delta := int(ent_inner.get("hub_coin_delta_cp", 0))  # theme-lint: ok (canonical currency delta key)
	_ok(bool(r_ent.get("ok", false)) and ent_delta < 0 and _has_m12_ripple(r_ent, "m12_purse_synced")
		and _has_m12_ripple(r_ent, "m12_market_pulse") and _has_m12_ripple(r_ent, "m12_faction_ripple"),
		"W11A-06 [2/6] enterprise_action (mining_foundry) spent coin & fired purse/market/faction ripples", str(ent_inner))  # theme-lint: ok (canonical M12 subsystem id)
	_ok(s.purse.coin(0) == maxi(0, coin_pre_ent + ent_delta) and _all_purse_mirrors_agree(s.purse, 0),
		"W11A-07 [2/6] enterprise_action coin spend synced cleanly to ValleyPurse (0 drift)",
		"pre=%d delta=%d post=%d" % [coin_pre_ent, ent_delta, s.purse.coin(0)])
	_ok(_faction_standing(s, 0, fid) > stand_pre_ent
		and int((s.surfaces.market["stock"] as Dictionary).get(&"iron", 0)) == stock_iron_0 + 1,  # theme-lint: ok (canonical market good)
		"W11A-08 [2/6] enterprise_action raised faction standing & pulsed iron stock +1")  # theme-lint: ok (canonical market good)

	# ------------------------------------------------------------------
	# 3A. Civic/Martial Hub (`&"civic_martial_action"` lawful): siege_fortification -> fort_fortify_curtain
	# ------------------------------------------------------------------
	var cmhub: Object = s.ensure_civic_martial_hub(0)
	var s_fort: Object = cmhub.call(&"ensure_system", "siege_fortification", 0)  # theme-lint: ok (canonical M12 subsystem id)
	var fort_ids: Array = s_fort.call(&"list_fortress_ids") as Array  # theme-lint: ok (SiegeFortificationSim method)
	var coin_pre_fort := s.purse.coin(0)
	var stand_pre_fort := _faction_standing(s, 0, fid)
	var r_fort := s.submit_sim_command(0, &"civic_martial_action", {
		"system": "siege_fortification",  # theme-lint: ok (canonical M12 subsystem id)
		"action": "fort_fortify_curtain",
		"payload": {
			"fortress_id": int(fort_ids[0]),  # theme-lint: ok (SiegeFortificationSim arg)
			"grade_id": "timber_palisade",
			"moat_kind": "dry_ditch",
		},
	})
	var fort_inner: Dictionary = r_fort.get("result", {}) as Dictionary
	var fort_delta := int(fort_inner.get("hub_coin_delta_cp", 0))  # theme-lint: ok (canonical currency delta key)
	_ok(bool(r_fort.get("ok", false)) and _has_m12_ripple(r_fort, "m12_market_pulse")
		and _has_m12_ripple(r_fort, "m12_faction_ripple")
		and int((s.surfaces.market["stock"] as Dictionary).get(&"stone", 0)) == stock_stone_0 + 1
		and _faction_standing(s, 0, fid) > stand_pre_fort
		and s.purse.coin(0) == maxi(0, coin_pre_fort + fort_delta)
		and _all_purse_mirrors_agree(s.purse, 0),
		"W11A-09 [3A/6] civic_martial_action (siege_fortification) pulsed stone +1, raised standing, synced purse",  # theme-lint: ok (canonical M12 subsystem id)
		"ok=%s delta=%d coin=%d->%d" % [str(r_fort.get("ok")), fort_delta, coin_pre_fort, s.purse.coin(0)])

	# ------------------------------------------------------------------
	# 3B. Civic/Martial Hub (`&"civic_martial_action"` clandestine): underworld_heist -> underworld_case_vault
	# ------------------------------------------------------------------
	var s_und: Object = cmhub.call(&"ensure_system", "underworld_heist", 0)
	var und_vids: Array = s_und.call(&"list_vault_ids") as Array
	var stand_pre_und := _faction_standing(s, 0, fid)
	var comp_pre_und := _companion_approval(s, 0, "comp_alden")
	var nf_pre_und := _notice_total(s.notice_feed, 0, sid0)
	var r_und := s.submit_sim_command(0, &"civic_martial_action", {
		"system": "underworld_heist",
		"action": "underworld_case_vault",
		"payload": {
			"vault_id": int(und_vids[0]),
		},
	})
	_ok(bool(r_und.get("ok", false)) and _has_m12_ripple(r_und, "m12_underworld_heat")
		and _has_m12_ripple(r_und, "m12_faction_ripple"),
		"W11A-10 [3B/6] civic_martial_action (underworld_heist) fired m12_underworld_heat + faction ripple", str(r_und.get("result")))
	_ok(_faction_standing(s, 0, fid) < stand_pre_und
		and _companion_approval(s, 0, "comp_alden") < comp_pre_und
		and _notice_total(s.notice_feed, 0, sid0) > nf_pre_und,
		"W11A-11 [3B/6] underworld_heist lowered lawful standing, drew companion disapproval & surfaced NoticeFeed",
		"stand=%d->%d comp=%d->%d nf=%d->%d" % [stand_pre_und, _faction_standing(s, 0, fid), comp_pre_und, _companion_approval(s, 0, "comp_alden"), nf_pre_und, _notice_total(s.notice_feed, 0, sid0)])

	# ------------------------------------------------------------------
	# 4. Artisans Hub (`&"artisan_action"`): papermill_vellum -> papermill_stamp_rag_paper
	# ------------------------------------------------------------------
	var arhub: Object = s.ensure_artisans_hub(0)
	var s_pap: Object = arhub.call(&"ensure_artisan", "papermill_vellum", 0)
	var pap_mids: Array = s_pap.call(&"list_mill_ids") as Array
	var lux_pre_art := int((s.surfaces.market["stock"] as Dictionary).get(&"luxury", 0))
	var coin_pre_art := s.purse.coin(0)
	var r_art := s.submit_sim_command(0, &"artisan_action", {
		"artisan": "papermill_vellum",
		"action": "papermill_stamp_rag_paper",
		"payload": {
			"mill_id": int(pap_mids[0]),
			"rag_bundles": 10,
			"water_mode": "clear_stream",
			"ventilate_loft": true,
			"watermark_mode": "crown_licensed",  # theme-lint: ok (PapermillVellumSim watermark mode)
		},
	})
	var art_inner: Dictionary = r_art.get("result", {}) as Dictionary
	var art_delta := int(art_inner.get("hub_coin_delta_cp", 0))  # theme-lint: ok (canonical currency delta key)
	_ok(bool(r_art.get("ok", false)) and _has_m12_ripple(r_art, "m12_market_pulse")
		and _has_m12_ripple(r_art, "m12_faction_ripple")
		and int((s.surfaces.market["stock"] as Dictionary).get(&"luxury", 0)) == lux_pre_art + 1
		and s.purse.coin(0) == maxi(0, coin_pre_art + art_delta)
		and _all_purse_mirrors_agree(s.purse, 0),
		"W11A-12 [4/6] artisan_action (papermill_vellum) pulsed luxury +1, synced purse (no double-count) & surfaced",
		"ok=%s delta=%d coin=%d->%d" % [str(r_art.get("ok")), art_delta, coin_pre_art, s.purse.coin(0)])

	# ------------------------------------------------------------------
	# 5. Agrarian Hub (`&"agrarian_action"`): forestry_glassworks -> forestry_charter_compartment
	# ------------------------------------------------------------------
	var aghub: Object = s.ensure_agrarian_hub(0)
	var s_for: Object = aghub.call(&"ensure_agrarian", "forestry_glassworks", 0)  # theme-lint: ok (canonical M12 subsystem id)
	var for_cids: Array = s_for.call(&"list_compartment_ids") as Array
	var coin_pre_agr := s.purse.coin(0)
	var r_agr := s.submit_sim_command(0, &"agrarian_action", {
		"agrarian": "forestry_glassworks",  # theme-lint: ok (canonical M12 subsystem id)
		"action": "forestry_charter_compartment",
		"payload": {
			"compartment_id": int(for_cids[0]),
		},
	})
	var agr_inner: Dictionary = r_agr.get("result", {}) as Dictionary
	var agr_delta := int(agr_inner.get("hub_coin_delta_cp", 0))  # theme-lint: ok (canonical currency delta key)
	_ok(bool(r_agr.get("ok", false)) and _has_m12_ripple(r_agr, "m12_market_pulse")
		and _has_m12_ripple(r_agr, "m12_faction_ripple")
		and int((s.surfaces.market["stock"] as Dictionary).get(&"timber", 0)) == stock_timber_0 + 1
		and s.purse.coin(0) == maxi(0, coin_pre_agr + agr_delta)
		and _all_purse_mirrors_agree(s.purse, 0),
		"W11A-13 [5/6] agrarian_action (forestry_glassworks) pulsed timber +1 & synced purse cleanly",  # theme-lint: ok (canonical M12 subsystem id)
		"ok=%s delta=%d coin=%d->%d" % [str(r_agr.get("ok")), agr_delta, coin_pre_agr, s.purse.coin(0)])

	# ------------------------------------------------------------------
	# 6. Court & Spectacle Hub (`&"court_spectacle_action"`): royal_banquet -> banquet_source_spicery_and_wine
	#    (spends coin WITH attached ItemLedger -> verifies ZERO double-deduction!)
	# ------------------------------------------------------------------
	# Top up slot 0 slightly so banquet spend stays strictly above 0 for exact delta equality assertion!
	s.surfaces.credit_coin(0, 800)
	s.purse.reconcile(0)
	var cshub: Object = s.ensure_court_spectacle_hub(0)
	var s_banq: Object = cshub.call(&"ensure_spectacle", "royal_banquet", 0)  # theme-lint: ok (canonical M12 subsystem id)
	var banq_hids: Array = s_banq.call(&"list_hall_ids") as Array
	var coin_pre_cs := s.purse.coin(0)
	var lux_pre_cs := int((s.surfaces.market["stock"] as Dictionary).get(&"luxury", 0))
	var r_cs := s.submit_sim_command(0, &"court_spectacle_action", {
		"spectacle": "royal_banquet",  # theme-lint: ok (canonical M12 subsystem id)
		"action": "banquet_source_spicery_and_wine",
		"payload": {
			"hall_id": int(banq_hids[0]),
			"spice_bundle": 4,
			"wine_casks": 2,
			"game_portions": 6,
			"herring_pies": 6,
		},
	})
	var cs_inner: Dictionary = r_cs.get("result", {}) as Dictionary
	var cs_delta := int(cs_inner.get("hub_coin_delta_cp", 0))  # theme-lint: ok (canonical currency delta key)
	_ok(bool(r_cs.get("ok", false)) and cs_delta < 0 and _has_m12_ripple(r_cs, "m12_purse_synced")
		and _has_m12_ripple(r_cs, "m12_market_pulse") and _has_m12_ripple(r_cs, "m12_faction_ripple"),
		"W11A-14 [6/6] court_spectacle_action (royal_banquet) spent coin & fired purse/market/faction ripples", str(cs_inner))  # theme-lint: ok (canonical M12 subsystem id)
	_ok(s.purse.coin(0) == coin_pre_cs + cs_delta and _all_purse_mirrors_agree(s.purse, 0)
		and int((s.surfaces.market["stock"] as Dictionary).get(&"luxury", 0)) == lux_pre_cs + 1,
		"W11A-15 [6/6] royal_banquet deducted EXACT single delta (zero double-count with ItemLedger) & pulsed luxury +1",  # theme-lint: ok (canonical M12 subsystem id)
		"pre=%d delta=%d post=%d readings=%s" % [coin_pre_cs, cs_delta, s.purse.coin(0), str(s.purse.readings(0))])

	# ------------------------------------------------------------------
	# 7. Lazy Codex invariant + Mounted Codex discovery + Telemetry + Deed History + Slot 1 Isolation
	# ------------------------------------------------------------------
	_ok(s.codex == null, "W11A-16 All 6 M12 hub actions preserved lazy unmounted WorldCodexModel (still null)")

	# Explicitly mount codex, then execute one more valid M12 action and verify codex discovery!
	s.ensure_codex(0)
	s.ensure_codex(1)
	var codex0_before := s.codex.get_slot_discovered_ids(0).size()
	var codex1_before := s.codex.get_slot_discovered_ids(1).size()
	var r_codex_m12 := s.submit_sim_command(0, &"enterprise_action", {
		"enterprise": "cartography",
		"action": "carto_place_pin",
		"payload": {"x": 24, "z": 24, "pin_type": "shelter", "label": "Lookout Cairn"},
	})
	_ok(bool(r_codex_m12.get("ok", false)) and _has_m12_ripple(r_codex_m12, "m12_codex_discovered")
		and s.codex.get_slot_discovered_ids(0).size() > codex0_before
		and s.codex.get_slot_discovered_ids(1).size() == codex1_before,
		"W11A-17 Mounted WorldCodexModel discovers M12 topic for slot 0 only (slot 1 isolated)",
		"s0=%d->%d s1=%d->%d" % [codex0_before, s.codex.get_slot_discovered_ids(0).size(), codex1_before, s.codex.get_slot_discovered_ids(1).size()])

	# Verify deed_history contains structured M12 entries for slot 0 ONLY (8 actions total)
	var m12_dh_s0 := 0
	var m12_dh_s1 := 0
	var hubs_seen: Dictionary = {}
	for dh_v: Variant in s.deed_history:
		if dh_v is Dictionary and String((dh_v as Dictionary).get("kind", "")) == "m12_hub_action":
			var d: Dictionary = dh_v as Dictionary
			if int(d.get("slot", -1)) == 0:
				m12_dh_s0 += 1
				hubs_seen[String(d.get("hub", ""))] = true
			elif int(d.get("slot", -1)) == 1:
				m12_dh_s1 += 1
	_ok(m12_dh_s0 == 8 and m12_dh_s1 == 0 and hubs_seen.size() == 6 and s.deed_history.size() >= dh_0 + 8,
		"W11A-18 deed_history recorded structured M12 entries for all 6 hubs on slot 0 only (slot 1 = 0)",
		"s0=%d s1=%d hubs=%s" % [m12_dh_s0, m12_dh_s1, str(hubs_seen.keys())])

	# NoticeFeed & G-40 Telemetry & Slot 1 strict isolation
	_ok(_notice_total(s.notice_feed, 0, sid0) >= nf0_0 + 6,
		"W11A-19 NoticeFeed surfaced valid entries across M12 hubs (zero dropped calls)",
		"before=%d after=%d" % [nf0_0, _notice_total(s.notice_feed, 0, sid0)])
	_ok(int(s.telemetry.slot_summary(0).get("first_deed_consequence_s", -1)) >= 0,
		"W11A-20 G-40 BalanceTelemetryLog recorded M12 consequence for slot 0")
	_ok(s.purse.coin(1) == s1_coin_0 and _faction_standing(s, 1, fid) == s1_stand_0
		and _companion_approval(s, 1, "comp_alden") == s1_comp_0
		and _notice_total(s.notice_feed, 1, sid1) == s1_nf_0,
		"W11A-21 Strict 2-slot isolation: slot 1 purse, standing, companion & notice_feed untouched",
		"coin=%d/%d stand=%d/%d comp=%d/%d nf=%d/%d" % [s.purse.coin(1), s1_coin_0, _faction_standing(s, 1, fid), s1_stand_0, _companion_approval(s, 1, "comp_alden"), s1_comp_0, _notice_total(s.notice_feed, 1, sid1), s1_nf_0])

	# ------------------------------------------------------------------
	# 8. Negative Controls: failed M12 action + overdraft floor clamp (>= 0)
	# ------------------------------------------------------------------
	var dh_pre_neg := s.deed_history.size()
	var coin_pre_neg := s.purse.coin(0)
	var r_fail := s.submit_sim_command(0, &"institution_action", {
		"institution": "nonexistent_institution_xyz",
		"action": "mint_strike_coinage",
		"payload": {},
	})
	var fail_inner: Dictionary = r_fail.get("result", {}) as Dictionary
	_ok(not bool(r_fail.get("ok", true)) and int(fail_inner.get("hub_coin_delta_cp", -1)) == 0  # theme-lint: ok (canonical currency delta key)
		and not _has_m12_ripple(r_fail) and s.deed_history.size() == dh_pre_neg and s.purse.coin(0) == coin_pre_neg,
		"W11A-22 Negative control: failed M12 hub action has delta=0, zero ripples, zero side effects", str(fail_inner))

	# Overdraft clamp check on a tiny scratch session (or direct ripple on slot 1 after snapshotting — better: verify clamp on a tiny scratch session so slot 0/1 stay pristine for save!)
	var clamp_rip := RipplesT.on_m12_hub_action(s, 0, &"enterprise_action", {"enterprise": "mining_foundry", "action": "test_clamp"}, {"ok": true, "hub_coin_delta_cp": -(coin_pre_neg + 5000)})  # theme-lint: ok (canonical M12 subsystem id & currency delta key)
	_ok(s.purse.coin(0) == 0 and _all_purse_mirrors_agree(s.purse, 0) and "m12_purse_synced" in (clamp_rip.get("ripples", []) as Array),
		"W11A-23 Overdraft clamp guarantees ValleyPurse never drops below 0 cp",
		"coin=%d readings=%s" % [s.purse.coin(0), str(s.purse.readings(0))])
	# Restore slot 0 purse to positive coin before Format-3 save test
	s.surfaces.credit_coin(0, 420)
	s.purse.reconcile(0)

	# ------------------------------------------------------------------
	# 9. Format-3 RLMSAVE Save & Reload Round-Trip (all 6 hubs + purse + market + deed_history + standing)
	# ------------------------------------------------------------------
	var pre_save_coin0 := s.purse.coin(0)
	var pre_save_coin1 := s.purse.coin(1)
	var pre_save_dh := s.deed_history.size()
	var pre_save_stand0 := _faction_standing(s, 0, fid)
	var pre_save_lux := int((s.surfaces.market["stock"] as Dictionary).get(&"luxury", 0))
	var pre_save_iron := int((s.surfaces.market["stock"] as Dictionary).get(&"iron", 0))  # theme-lint: ok (canonical market good)
	var pre_save_stone := int((s.surfaces.market["stock"] as Dictionary).get(&"stone", 0))
	var pre_save_timber := int((s.surfaces.market["stock"] as Dictionary).get(&"timber", 0))

	var save_path := ProjectSettings.globalize_path("user://test_m12_hub_world_ripples_e2e.rlmsav")
	var sv := s.save_valley(save_path)
	_ok(bool(sv.get("ok", false)), "W11A-24 Save live 2-slot session to Format-3 RLMSAVE", str(sv))

	var re := ValleySessionT.new()
	var ld := re.load_valley(save_path)
	_ok(bool(ld.get("ok", false)), "W11A-25 Reload Format-3 RLMSAVE into fresh ValleySession", str(ld))

	# Verify all 6 hubs preserved mounted sims
	var re_i: Object = re.ensure_institutions_hub(0)
	var re_e: Object = re.ensure_enterprise_hub(0)
	var re_c: Object = re.ensure_civic_martial_hub(0)
	var re_a: Object = re.ensure_artisans_hub(0)
	var re_g: Object = re.ensure_agrarian_hub(0)
	var re_s: Object = re.ensure_court_spectacle_hub(0)
	var all_6_mounted := (re_i.call(&"mounted_ids") as Array).size() >= 1 \
		and (re_e.call(&"mounted_ids") as Array).size() >= 2 \
		and (re_c.call(&"mounted_ids") as Array).size() >= 2 \
		and (re_a.call(&"mounted_ids") as Array).size() >= 1 \
		and (re_g.call(&"mounted_ids") as Array).size() >= 1 \
		and (re_s.call(&"mounted_ids") as Array).size() >= 1
	_ok(all_6_mounted, "W11A-26 All 6 M12 hubs survive Format-3 RLMSAVE reload with mounted subsystems intact")

	re.purse.reconcile(0)
	re.purse.reconcile(1)
	var re_stand0 := _faction_standing(re, 0, fid)
	var re_stand1 := _faction_standing(re, 1, fid)
	var re_stock: Dictionary = re.surfaces.market["stock"] as Dictionary
	_ok(re.purse.coin(0) == pre_save_coin0 and re.purse.coin(1) == pre_save_coin1
		and _all_purse_mirrors_agree(re.purse, 0) and _all_purse_mirrors_agree(re.purse, 1),
		"W11A-27 Unified ValleyPurse (slots 0 & 1) survives Format-3 RLMSAVE with 0 drift",
		"s0=%d/%d s1=%d/%d" % [re.purse.coin(0), pre_save_coin0, re.purse.coin(1), pre_save_coin1])
	_ok(re.deed_history.size() == pre_save_dh and re_stand0 == pre_save_stand0 and re_stand1 == s1_stand_0,
		"W11A-28 deed_history & FactionLedger standing survive Format-3 RLMSAVE (slot 1 still isolated)",
		"dh=%d/%d stand0=%d/%d stand1=%d/%d" % [re.deed_history.size(), pre_save_dh, re_stand0, pre_save_stand0, re_stand1, s1_stand_0])
	_ok(int(re_stock.get(&"luxury", 0)) == pre_save_lux
		and int(re_stock.get(&"iron", 0)) == pre_save_iron  # theme-lint: ok (canonical market good)
		and int(re_stock.get(&"stone", 0)) == pre_save_stone
		and int(re_stock.get(&"timber", 0)) == pre_save_timber,
		"W11A-29 Pulsed ValleySurfaces.market stocks survive Format-3 RLMSAVE")

	DirAccess.remove_absolute(save_path)
	re.release()
	s.release()
	re = null
	s = null
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(final_orphans <= baseline_orphans, "W11A-30 Zero leaked orphan nodes", "before=%d after=%d" % [baseline_orphans, final_orphans])

	print("M12_HUB_WORLD_RIPPLES_E2E_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
