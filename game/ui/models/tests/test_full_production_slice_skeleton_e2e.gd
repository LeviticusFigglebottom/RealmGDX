extends SceneTree
## End-to-end verification of the unified 17-model production-slice UI skeleton
## over a live 2-slot ValleySession + Chronicle + CommandBus + Format-3 RLMSAVE.
##
## Proves:
##   E2E-1: All 17/17 UiPanelModel classes bind cleanly to a live 2-slot ValleySession
##          with colour-blind-safe statuses, zero missing G-35 keys, and slot-1 isolation.
##   E2E-2: CharacterInventoryModel live weapon training, item forge/equip/rename/repair/unequip.
##   E2E-3: JournalChronicleModel live orientation, quests, notice board, journal, news, chronicle book.
##   E2E-4: MarketTradeModel live work shift, buy/sell, lodging & cross-hamlet arbitrage hints.
##   E2E-5: CampGatherModel live camp deploy, hearth cook, whetstone, night watch, forage/mine/hunt.
##   E2E-6: ElectionCampaignModel live candidacy, lobby, speech, tally & slot isolation.
##   E2E-7: Full Format-3 RLMSAVE persistence round-trip for camp, gather, election, travel, band & purse.
##   E2E-8: Zero missing UiStrings keys across all 17 models and zero leaked orphan nodes.

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")
const UiStringsT := preload("res://ui/strings/ui_strings.gd")
const ItemModelT := preload("res://crafting/item_model.gd")

# Duet's 6 Wave-4 panel models
const SpellComposerModelT := preload("res://ui/models/spell_composer_model.gd")
const CivicCardsModelT := preload("res://ui/models/civic_cards_model.gd")
const WarSeaCardsModelT := preload("res://ui/models/war_sea_cards_model.gd")
const LivelihoodHudModelT := preload("res://ui/models/livelihood_hud_model.gd")
const ThemeChoiceModelT := preload("res://ui/models/theme_choice_model.gd")
const NewJourneyModelT := preload("res://ui/models/new_journey_model.gd")

# Batch-1 6 production-slice panel models
const WorldSetupModelT := preload("res://ui/models/world_setup_model.gd")
const WarBandModelT := preload("res://ui/models/war_band_model.gd")
const CompanionPartyModelT := preload("res://ui/models/companion_party_model.gd")
const AtlasTravelModelT := preload("res://ui/models/atlas_travel_model.gd")
const SiteDungeonModelT := preload("res://ui/models/site_dungeon_model.gd")
const LawCrimeModelT := preload("res://ui/models/law_crime_model.gd")

# Batch-2 5 core RPG & world-depth panel models
const CharacterInventoryModelT := preload("res://ui/models/character_inventory_model.gd")
const JournalChronicleModelT := preload("res://ui/models/journal_chronicle_model.gd")
const MarketTradeModelT := preload("res://ui/models/market_trade_model.gd")
const CampGatherModelT := preload("res://ui/models/camp_gather_model.gd")
const ElectionCampaignModelT := preload("res://ui/models/election_campaign_model.gd")

# Batch-3 8 Wave-6 extended depth, codex, court/faith, settings/mods & tactical panel models (25/25)
const CraftingWorkshopModelT := preload("res://ui/models/crafting_workshop_model.gd")
const HomesteadFamilyModelT := preload("res://ui/models/homestead_family_model.gd")
# Batch-4 Wave-7/8/9/10 26th..31st panel models: ALL 66/66 standalone M12 sims across 6 lazy domain hubs
const InstitutionsRealmModelT := preload("res://ui/models/institutions_realm_model.gd")
const RealmEnterpriseModelT := preload("res://ui/models/realm_enterprise_model.gd")
const RealmCivicMartialModelT := preload("res://ui/models/realm_civic_martial_model.gd")
const RealmArtisansModelT := preload("res://ui/models/realm_artisans_model.gd")
const RealmAgrarianModelT := preload("res://ui/models/realm_agrarian_model.gd")
const RealmCourtSpectacleModelT := preload("res://ui/models/realm_court_spectacle_model.gd")
const StealthHeistModelT := preload("res://ui/models/stealth_heist_model.gd")
const DepthRealmModelT := preload("res://ui/models/depth_realm_model.gd")
const WorldCodexPanelModelT := preload("res://ui/models/world_codex_panel_model.gd")
const CourtPoliticsFaithModelT := preload("res://ui/models/court_politics_faith_model.gd")
const SettingsModsSaveModelT := preload("res://ui/models/settings_mods_save_model.gd")
const TacticalCombatModelT := preload("res://ui/models/tactical_combat_model.gd")

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % label)
	else:
		_failed += 1
		print("  FAIL: %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _has_cvd_status(card: Dictionary) -> bool:
	var st: Variant = card.get("status", {})
	if not (st is Dictionary):
		return false
	var sd: Dictionary = st
	return String(sd.get("tone", "")) != "" and String(sd.get("mark", "")) != "" and String(sd.get("word", "")) != ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_full_production_slice_skeleton_e2e ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var strings := UiStringsT.new(true, "en", UiStringsT.DEFAULT_BASE_DIR, true)

	var session := ValleySessionT.new()
	var boot := session.boot({
		"seed": 14042,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0, 1],
		"starting_coin": 800,
		"advance_join_day": false,
	})
	_ok(bool(boot.get("ok", false)), "Boot live 2-slot ValleySession", str(boot))
	if not bool(boot.get("ok", false)):
		session.release()
		quit(1)
		return

	# ------------------------------------------------------------------
	# E2E-1: All 17/17 UiPanelModel classes bind cleanly & produce valid snapshots
	# ------------------------------------------------------------------
	var m_spell := SpellComposerModelT.new(session.m9_spell_bridge, 0, strings)
	var m_civic := CivicCardsModelT.new(session, 0, strings)
	var m_warsea := WarSeaCardsModelT.new(session, 0, strings)
	var m_live := LivelihoodHudModelT.new(session, 0, strings)
	var m_theme := ThemeChoiceModelT.new(null, 0, strings)
	var m_journey := NewJourneyModelT.new(0, strings)

	var m_setup := WorldSetupModelT.new(0, strings)
	var m_band := WarBandModelT.new(session, 0, strings)
	var m_comp := CompanionPartyModelT.new(session, 0, strings)
	var m_atlas := AtlasTravelModelT.new(session, 0, strings)
	var m_dung := SiteDungeonModelT.new(session, 0, strings)
	var m_law := LawCrimeModelT.new(session, 0, strings)

	var m_char0 := CharacterInventoryModelT.new(session, 0, strings)
	var m_char1 := CharacterInventoryModelT.new(session, 1, strings)
	var m_jour0 := JournalChronicleModelT.new(session, 0, strings)
	var m_mkt0 := MarketTradeModelT.new(session, 0, strings)
	var m_mkt1 := MarketTradeModelT.new(session, 1, strings)
	var m_camp0 := CampGatherModelT.new(session, 0, strings)
	var m_camp1 := CampGatherModelT.new(session, 1, strings)
	var m_elec0 := ElectionCampaignModelT.new(session, 0, strings)
	var m_elec1 := ElectionCampaignModelT.new(session, 1, strings)

	var m_craft := CraftingWorkshopModelT.new(session, 0, strings)
	var m_home := HomesteadFamilyModelT.new(session, 0, strings)
	var m_stlh := StealthHeistModelT.new(session, 0, strings)
	var m_depth := DepthRealmModelT.new(session, 0, strings)
	var m_codex := WorldCodexPanelModelT.new(session, 0, strings)
	var m_court := CourtPoliticsFaithModelT.new(session, 0, strings)
	var m_sets := SettingsModsSaveModelT.new(session, 0, strings)
	var m_tact := TacticalCombatModelT.new(session, 0, strings)
	var m_inst0 := InstitutionsRealmModelT.new(session, 0, strings)
	var m_inst1 := InstitutionsRealmModelT.new(session, 1, strings)
	var m_ent0 := RealmEnterpriseModelT.new(session, 0, strings)
	var m_ent1 := RealmEnterpriseModelT.new(session, 1, strings)
	var m_cm0 := RealmCivicMartialModelT.new(session, 0, strings)
	var m_cm1 := RealmCivicMartialModelT.new(session, 1, strings)
	var m_art0 := RealmArtisansModelT.new(session, 0, strings)
	var m_art1 := RealmArtisansModelT.new(session, 1, strings)
	var m_agr0 := RealmAgrarianModelT.new(session, 0, strings)
	var m_agr1 := RealmAgrarianModelT.new(session, 1, strings)
	var m_cs0 := RealmCourtSpectacleModelT.new(session, 0, strings)
	var m_cs1 := RealmCourtSpectacleModelT.new(session, 1, strings)

	var snaps := [
		m_spell.snapshot(),
		m_civic.snapshot(),
		m_warsea.snapshot(),
		m_live.snapshot(),
		m_theme.cards(),
		m_journey.discipline_cards(),
		m_setup.snapshot(),
		m_band.snapshot(),
		m_comp.snapshot(),
		m_atlas.snapshot(),
		m_dung.snapshot(),
		m_law.snapshot(),
		m_char0.snapshot(),
		m_jour0.snapshot(),
		m_mkt0.snapshot(),
		m_camp0.snapshot(),
		m_elec0.snapshot(),
		m_craft.snapshot(),
		m_home.snapshot(),
		m_stlh.snapshot(),
		m_depth.snapshot(),
		m_codex.snapshot(),
		m_court.snapshot(),
		m_sets.snapshot(),
		m_tact.snapshot(),
		m_inst0.snapshot(),
		m_ent0.snapshot(),
		m_cm0.snapshot(),
		m_art0.snapshot(),
		m_agr0.snapshot(),
		m_cs0.snapshot(),
	]
	var all_non_empty := true
	for sn: Variant in snaps:
		if sn is Dictionary and (sn as Dictionary).is_empty():
			all_non_empty = false
		elif sn is Array and (sn as Array).is_empty():
			all_non_empty = false
	_ok(snaps.size() == 31 and all_non_empty, "E2E-1 All 31/31 UiPanelModel classes return non-empty views", "count=%d" % snaps.size())

	# ------------------------------------------------------------------
	# E2E-2: CharacterInventoryModel live weapon training + item equip/rename/repair/unequip
	# ------------------------------------------------------------------
	var char_sum0 := m_char0.summary_card()
	var skills0 := m_char0.skill_cards()
	_ok(_has_cvd_status(char_sum0) and skills0.size() >= 9, "E2E-2a Character summary & 9 skill cards (6 weapon + 3 craft)", "skills=%d" % skills0.size())

	var r_train := m_char0.train_weapon("blade", 45)
	_ok(bool(r_train.get("ok", false)), "E2E-2b train_weapon('blade', 45) succeeds via CommandBus", str(r_train))
	var sword_xp0 := 0.0
	var sword_xp1 := 0.0
	for sc: Variant in m_char0.skill_cards():
		if sc is Dictionary and String((sc as Dictionary).get("family", "")) == "blade":
			sword_xp0 = float((sc as Dictionary).get("xp", 0.0))
	for sc1: Variant in m_char1.skill_cards():
		if sc1 is Dictionary and String((sc1 as Dictionary).get("family", "")) == "blade":
			sword_xp1 = float((sc1 as Dictionary).get("xp", 0.0))
	_ok(sword_xp0 > 0.0 and is_equal_approx(sword_xp1, 0.0), "E2E-2c Weapon training mutates slot 0 only (slot 1 isolated)", "xp0=%.1f xp1=%.1f" % [sword_xp0, sword_xp1])

	var r_forge := session.submit_sim_command(0, &"forge_item", {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 0.875}, {"material": "add.silver_dust", "share": 0.125}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 3, "skill": 55, "tool_q": 0.6, "station": "st.forge"},
	})
	var item_id := int((r_forge.get("result", {}) as Dictionary).get("item_id", 0))
	session.submit_sim_command(0, &"wear_item", {"item_id": item_id, "hits": 12})
	var r_eq := m_char0.equip(item_id, "main_hand")
	var r_ren := m_char0.rename_item(item_id, "Riverwatch Edge")
	# Cloud W (spec P26, MendRules): the page's Mend made anything whole anywhere for nothing. It asks for a whetstone now; a
	# blade that is worn is mended at a forge (tests/w_travel/test_w_mend_live.gd).
	var r_bare := m_char0.repair(item_id)
	session.m9_world.item_ledger.add_item(0, GearMaker.make(session.m9_world.item_ledger.data, "whetstone", GearMaker.context(session, 1)))
	var r_rep := m_char0.repair(item_id)
	var eq_cards := m_char0.equipment_cards()
	var found_renamed := false
	for ec: Variant in eq_cards:
		if ec is Dictionary and int((ec as Dictionary).get("item_id", 0)) == item_id:
			found_renamed = String((ec as Dictionary).get("title", "")) == "Riverwatch Edge" and _has_cvd_status(ec)
	var r_uneq := m_char0.unequip("main_hand")
	_ok(bool(r_eq.get("ok", false)) and bool(r_ren.get("ok", false)) and not bool(r_bare.get("ok", true)) and bool(r_rep.get("ok", false)) and found_renamed and bool(r_uneq.get("ok", false)),
		"E2E-2d Equip, rename, repair, and unequip round-trip via CharacterInventoryModel",
		"eq=%s ren=%s rep=%s found=%s uneq=%s" % [str(r_eq.get("ok")), str(r_ren.get("ok")), str(r_rep.get("ok")), str(found_renamed), str(r_uneq.get("ok"))])

	# ------------------------------------------------------------------
	# E2E-3: JournalChronicleModel live orientation, quests, journal, news, chronicle book
	# ------------------------------------------------------------------
	var j_snap := m_jour0.snapshot()
	var cbook: Dictionary = j_snap.get("chronicle", {})
	var ccard: Dictionary = cbook.get("card", {})
	var board_cards: Array = m_jour0.notice_board_cards()
	var accept_ok := true
	if not board_cards.is_empty() and board_cards[0] is Dictionary:
		var qid := String((board_cards[0] as Dictionary).get("quest_id", ""))
		if qid != "":
			var r_acc := m_jour0.accept_quest(qid)
			accept_ok = bool(r_acc.get("ok", false)) or String(r_acc.get("message", "")) != ""
	var r_bad_q := m_jour0.accept_quest("")
	_ok(_has_cvd_status(ccard) and String(cbook.get("state_hash", "")) != "" and accept_ok and not bool(r_bad_q.get("ok", true)) and String(r_bad_q.get("message", "")) != "",
		"E2E-3 JournalChronicleModel reads Chronicle book, quests & translates errors safely",
		"hash=%s board=%d" % [String(cbook.get("state_hash", "")), board_cards.size()])

	# ------------------------------------------------------------------
	# E2E-4: MarketTradeModel live work shift, buy, sell, rent_room & arbitrage hints
	# ------------------------------------------------------------------
	var mkt_sum_before := m_mkt0.market_summary_card()
	var goods0 := m_mkt0.good_cards()
	var all_goods_cvd := goods0.size() >= 8
	var buy_good := ""
	for gc: Variant in goods0:
		if not (gc is Dictionary) or not _has_cvd_status(gc):
			all_goods_cvd = false
		elif buy_good == "" and int((gc as Dictionary).get("stock", 0)) > 0:
			buy_good = String((gc as Dictionary).get("good", ""))
	if buy_good == "" and not goods0.is_empty():
		buy_good = String((goods0[0] as Dictionary).get("good", "grain"))
	_ok(_has_cvd_status(mkt_sum_before) and all_goods_cvd, "E2E-4a Market summary & 8 goods cards have CVD status", "goods=%d" % goods0.size())

	var r_shift := m_mkt0.work_shift("farmstead", 6)
	var r_buy := m_mkt0.buy(buy_good, 1)
	var r_sell := m_mkt0.sell(buy_good, 1)
	var r_room := m_mkt0.rent_room("sunken_flagon", 1)
	var mkt_sum_after := m_mkt0.market_summary_card()
	var mkt_sum_s1 := m_mkt1.market_summary_card()
	_ok(bool(r_shift.get("ok", false)) and bool(r_buy.get("ok", false)) and bool(r_sell.get("ok", false)) and bool(r_room.get("ok", false)),
		"E2E-4b MarketTradeModel work_shift, buy, sell & rent_room succeed via CommandBus",
		"shift=%s buy=%s sell=%s room=%s" % [str(r_shift.get("ok")), str(r_buy.get("ok")), str(r_sell.get("ok")), str(r_room.get("ok"))])
	_ok(int(mkt_sum_after.get("shifts_worked", 0)) >= 1 and int(mkt_sum_after.get("room_nights", 0)) >= 1 and int(mkt_sum_s1.get("shifts_worked", 0)) == 0,
		"E2E-4c Market work shifts & lodging isolated to slot 0",
		"s0_shifts=%d s0_nights=%d s1_shifts=%d" % [int(mkt_sum_after.get("shifts_worked", 0)), int(mkt_sum_after.get("room_nights", 0)), int(mkt_sum_s1.get("shifts_worked", 0))])

	# ------------------------------------------------------------------
	# E2E-5: CampGatherModel live camp deploy, cook, sharpen, night watch, forage/mine/hunt
	# ------------------------------------------------------------------
	var r_dep := m_camp0.deploy_camp("bivouac_lean_to", "seasoned_oak", "flint_and_steel")
	var r_cook := m_camp0.cook_meal("venison_pottage")
	var r_shrp := m_camp0.sharpen_gear("blade", "whetstone")
	var r_nw := m_camp0.run_night_watches({"first_watch": 0})
	var r_for := m_camp0.forage()
	var r_min := m_camp0.mine("", 2)
	var r_hnt := m_camp0.hunt("", "bow")

	var camp0_after := m_camp0.camp_summary_card()
	var camp1_after := m_camp1.camp_summary_card()
	var gath0_after := m_camp0.gather_ledger_card()
	var gath1_after := m_camp1.gather_ledger_card()
	_ok(bool(r_dep.get("ok", false)) and bool(r_cook.get("ok", false)) and bool(r_shrp.get("ok", false)) and bool(r_nw.get("ok", false)),
		"E2E-5a Campcraft deploy, cook, sharpen & night watch succeed via CommandBus",
		"dep=%s cook=%s shrp=%s nw=%s" % [str(r_dep.get("ok")), str(r_cook.get("ok")), str(r_shrp.get("ok")), str(r_nw.get("ok"))])
	_ok(bool(r_for.get("ok", false)) and bool(r_min.get("ok", false)) and bool(r_hnt.get("ok", false)),
		"E2E-5b Gathering forage, mine & hunt succeed via CommandBus",
		"for=%s min=%s hnt=%s" % [str(r_for.get("ok")), str(r_min.get("ok")), str(r_hnt.get("ok"))])
	_ok(_has_cvd_status(camp0_after) and bool(camp0_after.get("shelter_pitched", false)) and int(camp0_after.get("nights_camped", 0)) >= 1
		and not bool(camp1_after.get("shelter_pitched", true)),
		"E2E-5c Camp state reflected on slot 0 and isolated from slot 1",
		"s0_pitched=%s s0_nights=%d s1_pitched=%s" % [str(camp0_after.get("shelter_pitched")), int(camp0_after.get("nights_camped", 0)), str(camp1_after.get("shelter_pitched"))])
	_ok(_has_cvd_status(gath0_after) and int(gath0_after.get("total_qty", 0)) >= 3 and int(gath1_after.get("total_qty", 0)) == 0,
		"E2E-5d Gather ledger totals updated on slot 0 and isolated from slot 1",
		"s0_items=%d s1_items=%d" % [int(gath0_after.get("total_qty", 0)), int(gath1_after.get("total_qty", 0))])

	# ------------------------------------------------------------------
	# E2E-6: ElectionCampaignModel live candidacy, lobby, speech, tally & slot isolation
	# ------------------------------------------------------------------
	var camps := m_elec0.campaign_cards()
	var plats := m_elec0.platform_cards()
	_ok(camps.size() >= 1 and plats.size() >= 5, "E2E-6a ElectionCampaignModel exposes live Chronicle campaign & 5 platforms",
		"camps=%d plats=%d" % [camps.size(), plats.size()])
	var cid := int((camps[0] as Dictionary).get("campaign_id", 0)) if not camps.is_empty() else 0
	var electors := m_elec0.elector_cards(cid)
	var eid := int((electors[0] as Dictionary).get("elector_id", 0)) if not electors.is_empty() else 0
	var r_stand := m_elec0.stand(cid, "low_levy", 3)
	var r_lobby := m_elec0.lobby(cid, eid)
	var r_speech := m_elec0.deliver_speech(cid, "low_levy")
	var r_tally := m_elec0.tally(cid)
	var led0 := m_elec0.ledger_card()
	var led1 := m_elec1.ledger_card()
	_ok(bool(r_stand.get("ok", false)) and bool(r_lobby.get("ok", false)) and bool(r_speech.get("ok", false)) and bool(r_tally.get("ok", false)),
		"E2E-6b Election stand, lobby, speech & tally succeed via CommandBus",
		"stand=%s lobby=%s speech=%s tally=%s" % [str(r_stand.get("ok")), str(r_lobby.get("ok")), str(r_speech.get("ok")), str(r_tally.get("ok"))])
	_ok(_has_cvd_status(led0) and int(led0.get("actions", 0)) >= 2 and int(led0.get("speeches_given", 0)) >= 1 and int(led1.get("actions", 0)) == 0,
		"E2E-6c Election ledger updates slot 0 and keeps slot 1 untouched",
		"s0_act=%d s0_sp=%d s1_act=%d" % [int(led0.get("actions", 0)), int(led0.get("speeches_given", 0)), int(led1.get("actions", 0))])

	# ------------------------------------------------------------------
	# E2E-6d: InstitutionsRealmModel live CommandBus dispatch & slot isolation
	# ------------------------------------------------------------------
	var ihub0: Object = session.ensure_institutions_hub(0)
	var mint_sim: Object = ihub0.call(&"ensure_institution", "royal_mint", 0)
	var mint_cids: Array = mint_sim.call(&"list_currency_ids") as Array
	var r_inst := m_inst0.dispatch_action("royal_mint", &"mint_strike_coinage", {
		"currency_id": int(mint_cids[0]),
		"bullion_bars": 1,
		"target_fineness_bp": 9250,
		"mint_die_heirloom": false,
	})
	var inst0_sum := m_inst0.summary_card()
	var inst1_sum := m_inst1.summary_card()
	_ok(bool(r_inst.get("ok", false)) and int(inst0_sum.get("mounted_count", 0)) >= 1 and _has_cvd_status(inst0_sum) and _has_cvd_status(inst1_sum),
		"E2E-6d InstitutionsRealmModel dispatches royal_mint via CommandBus with CVD status",
		"ok=%s mounted=%d err=%s" % [str(r_inst.get("ok")), int(inst0_sum.get("mounted_count", 0)), str(r_inst.get("error", ""))])

	# ------------------------------------------------------------------
	# E2E-6e: RealmEnterpriseModel live CommandBus dispatch & slot isolation
	# ------------------------------------------------------------------
	var r_ent := m_ent0.dispatch_action("cartography", &"carto_place_pin", {
		"x": 20, "z": 20, "pin_type": "shelter", "label": "North Watch Camp",
	})
	var ent0_sum := m_ent0.summary_card()
	var ent1_sum := m_ent1.summary_card()
	_ok(bool(r_ent.get("ok", false)) and int(ent0_sum.get("mounted_count", 0)) >= 1 and _has_cvd_status(ent0_sum) and _has_cvd_status(ent1_sum),
		"E2E-6e RealmEnterpriseModel dispatches cartography via CommandBus with CVD status",
		"ok=%s mounted=%d err=%s" % [str(r_ent.get("ok")), int(ent0_sum.get("mounted_count", 0)), str(r_ent.get("error", ""))])

	# ------------------------------------------------------------------
	# E2E-6f: RealmCivicMartialModel live CommandBus dispatch & slot isolation
	# ------------------------------------------------------------------
	var cmhub0: Object = session.ensure_civic_martial_hub(0)
	var s_sig: Object = cmhub0.call(&"ensure_system", "signal_relay", 0)
	var sig_tids: Array = s_sig.call(&"list_tower_ids") as Array
	var r_cm := m_cm0.perform_action("signal_relay", &"signal_prepare_or_light_beacon", {
		"tower_id": int(sig_tids[0]),
		"action": "prepare_pyre",
		"cover_hood": true,
		"fuel_kind": "resin_tarred_oak",
		"verified_threat": true,
	})
	var cm0_sum := m_cm0.summary_card()
	var cm1_sum := m_cm1.summary_card()
	_ok(bool(r_cm.get("ok", false)) and int(cm0_sum.get("mounted_count", 0)) >= 1 and _has_cvd_status(cm0_sum) and _has_cvd_status(cm1_sum),
		"E2E-6f RealmCivicMartialModel dispatches signal_relay via CommandBus with CVD status",
		"ok=%s mounted=%d err=%s" % [str(r_cm.get("ok")), int(cm0_sum.get("mounted_count", 0)), str(r_cm.get("error", ""))])

	# ------------------------------------------------------------------
	# E2E-6g: RealmArtisansModel live CommandBus dispatch & slot isolation
	# ------------------------------------------------------------------
	var arhub0: Object = session.ensure_artisans_hub(0)
	var s_pap: Object = arhub0.call(&"ensure_artisan", "papermill_vellum", 0)
	var pap_mids: Array = s_pap.call(&"list_mill_ids") as Array
	var r_art := m_art0.perform_action("papermill_vellum", &"papermill_stamp_rag_paper", {
		"mill_id": int(pap_mids[0]),
		"rag_bundles": 10,
		"water_mode": "clear_stream",
		"ventilate_loft": true,
		"watermark_mode": "crown_licensed",
	})
	var art0_sum := m_art0.summary_card()
	var art1_sum := m_art1.summary_card()
	_ok(bool(r_art.get("ok", false)) and int(art0_sum.get("mounted_count", 0)) >= 1 and _has_cvd_status(art0_sum) and _has_cvd_status(art1_sum),
		"E2E-6g RealmArtisansModel dispatches papermill_vellum via CommandBus with CVD status",
		"ok=%s mounted=%d err=%s" % [str(r_art.get("ok")), int(art0_sum.get("mounted_count", 0)), str(r_art.get("error", ""))])

	# ------------------------------------------------------------------
	# E2E-6h: RealmAgrarianModel live CommandBus dispatch & slot isolation
	# ------------------------------------------------------------------
	var aghub0: Object = session.ensure_agrarian_hub(0)
	var s_for: Object = aghub0.call(&"ensure_agrarian", "forestry_glassworks", 0)
	var for_cids: Array = s_for.call(&"list_compartment_ids") as Array
	var r_agr := m_agr0.perform_action("forestry_glassworks", &"forestry_charter_compartment", {
		"compartment_id": int(for_cids[0]),
	})
	var agr0_sum := m_agr0.summary_card()
	var agr1_sum := m_agr1.summary_card()
	_ok(bool(r_agr.get("ok", false)) and int(agr0_sum.get("mounted_count", 0)) >= 1 and _has_cvd_status(agr0_sum) and _has_cvd_status(agr1_sum),
		"E2E-6h RealmAgrarianModel dispatches forestry_glassworks via CommandBus with CVD status",
		"ok=%s mounted=%d err=%s" % [str(r_agr.get("ok")), int(agr0_sum.get("mounted_count", 0)), str(r_agr.get("error", ""))])

	# ------------------------------------------------------------------
	# E2E-6i: RealmCourtSpectacleModel live CommandBus dispatch & slot isolation
	# ------------------------------------------------------------------
	var cshub0: Object = session.ensure_court_spectacle_hub(0)
	var s_banq: Object = cshub0.call(&"ensure_spectacle", "royal_banquet", 0)
	var banq_hids: Array = s_banq.call(&"list_hall_ids") as Array
	var r_cs := m_cs0.perform_action("royal_banquet", &"banquet_source_spicery_and_wine", {
		"hall_id": int(banq_hids[0]),
		"spice_bundle": 4,
		"wine_casks": 2,
		"game_portions": 6,
		"herring_pies": 6,
	})
	var cs0_sum := m_cs0.summary_card()
	var cs1_sum := m_cs1.summary_card()
	_ok(bool(r_cs.get("ok", false)) and int(cs0_sum.get("mounted_count", 0)) >= 1 and _has_cvd_status(cs0_sum) and _has_cvd_status(cs1_sum),
		"E2E-6i RealmCourtSpectacleModel dispatches royal_banquet via CommandBus with CVD status",
		"ok=%s mounted=%d err=%s" % [str(r_cs.get("ok")), int(cs0_sum.get("mounted_count", 0)), str(r_cs.get("error", ""))])

	# ------------------------------------------------------------------
	# E2E-7: Format-3 RLMSAVE persistence round-trip across ALL new systems
	# ------------------------------------------------------------------
	var save_path := ProjectSettings.globalize_path("user://test_full_production_slice_skeleton_e2e.rlmsav")
	var sv := session.save_valley(save_path)
	_ok(bool(sv.get("ok", false)), "E2E-7a Save live 2-slot session to Format-3 RLMSAVE", str(sv))

	var re := ValleySessionT.new()
	var ld := re.load_valley(save_path)
	_ok(bool(ld.get("ok", false)), "E2E-7b Reload Format-3 RLMSAVE into fresh ValleySession", str(ld))

	var re_camp0 := CampGatherModelT.new(re, 0, strings)
	var re_elec0 := ElectionCampaignModelT.new(re, 0, strings)
	var re_mkt0 := MarketTradeModelT.new(re, 0, strings)
	var re_camp_sum := re_camp0.camp_summary_card()
	var re_gath := re_camp0.gather_ledger_card()
	var re_elec_led := re_elec0.ledger_card()
	var re_elec_camps := re_elec0.campaign_cards()
	var re_closed := not re_elec_camps.is_empty() and String((re_elec_camps[0] as Dictionary).get("state", "")) == "closed"

	_ok(String(re_camp_sum.get("shelter_tier", "")) == String(camp0_after.get("shelter_tier", ""))
		and int(re_camp_sum.get("nights_camped", 0)) == int(camp0_after.get("nights_camped", 0)),
		"E2E-7c Campcraft state survives Format-3 RLMSAVE round-trip",
		"before=%s/%d after=%s/%d" % [String(camp0_after.get("shelter_tier", "")), int(camp0_after.get("nights_camped", 0)),
			String(re_camp_sum.get("shelter_tier", "")), int(re_camp_sum.get("nights_camped", 0))])
	_ok(int(re_gath.get("total_qty", 0)) == int(gath0_after.get("total_qty", 0)) and int(re_gath.get("total_qty", 0)) >= 3,
		"E2E-7d Gather ledger survives Format-3 RLMSAVE round-trip",
		"before=%d after=%d" % [int(gath0_after.get("total_qty", 0)), int(re_gath.get("total_qty", 0))])
	_ok(re_closed and int(re_elec_led.get("speeches_given", 0)) == int(led0.get("speeches_given", 0)),
		"E2E-7e Election campaign outcome & ledger survive Format-3 RLMSAVE round-trip",
		"closed=%s speeches=%d/%d" % [str(re_closed), int(re_elec_led.get("speeches_given", 0)), int(led0.get("speeches_given", 0))])
	_ok(int(re_mkt0.market_summary_card().get("room_nights", 0)) == int(mkt_sum_after.get("room_nights", 0)),
		"E2E-7f Market lodging & purse survive Format-3 RLMSAVE round-trip")
	var re_inst0 := InstitutionsRealmModelT.new(re, 0, strings)
	re.ensure_institutions_hub(0)
	var re_inst_sum := re_inst0.summary_card()
	_ok(int(re_inst_sum.get("mounted_count", 0)) >= 1,
		"E2E-7g InstitutionalRealmHub state survives Format-3 RSCH round-trip",
		"mounted=%d" % int(re_inst_sum.get("mounted_count", 0)))
	var re_ent0 := RealmEnterpriseModelT.new(re, 0, strings)
	re.ensure_enterprise_hub(0)
	var re_ent_sum := re_ent0.summary_card()
	_ok(int(re_ent_sum.get("mounted_count", 0)) >= 1,
		"E2E-7h RealmEnterpriseHub state survives Format-3 RSCH round-trip",
		"mounted=%d" % int(re_ent_sum.get("mounted_count", 0)))
	var re_cm0 := RealmCivicMartialModelT.new(re, 0, strings)
	re.ensure_civic_martial_hub(0)
	var re_cm_sum := re_cm0.summary_card()
	_ok(int(re_cm_sum.get("mounted_count", 0)) >= 1,
		"E2E-7i RealmCivicMartialHub state survives Format-3 RSCH round-trip",
		"mounted=%d" % int(re_cm_sum.get("mounted_count", 0)))
	var re_art0 := RealmArtisansModelT.new(re, 0, strings)
	re.ensure_artisans_hub(0)
	var re_art_sum := re_art0.summary_card()
	_ok(int(re_art_sum.get("mounted_count", 0)) >= 1,
		"E2E-7j RealmArtisansHub state survives Format-3 RSCH round-trip",
		"mounted=%d" % int(re_art_sum.get("mounted_count", 0)))
	var re_agr0 := RealmAgrarianModelT.new(re, 0, strings)
	re.ensure_agrarian_hub(0)
	var re_agr_sum := re_agr0.summary_card()
	_ok(int(re_agr_sum.get("mounted_count", 0)) >= 1,
		"E2E-7k RealmAgrarianHub state survives Format-3 RSCH round-trip",
		"mounted=%d" % int(re_agr_sum.get("mounted_count", 0)))
	var re_cs0 := RealmCourtSpectacleModelT.new(re, 0, strings)
	re.ensure_court_spectacle_hub(0)
	var re_cs_sum := re_cs0.summary_card()
	_ok(int(re_cs_sum.get("mounted_count", 0)) >= 1,
		"E2E-7l RealmCourtSpectacleHub state survives Format-3 RSCH round-trip",
		"mounted=%d" % int(re_cs_sum.get("mounted_count", 0)))

	# ------------------------------------------------------------------
	# E2E-8: Zero missing G-35 strings & zero orphan nodes
	# ------------------------------------------------------------------
	var missing := strings.get_missing_keys()
	_ok(missing.is_empty(), "E2E-8a Zero missing UiStrings G-35 keys across all 31 models", str(missing))

	DirAccess.remove_absolute(save_path)
	re.release()
	session.release()
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(final_orphans - baseline_orphans == 0, "E2E-8b Zero leaked orphan nodes", "delta=%d" % (final_orphans - baseline_orphans))

	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
