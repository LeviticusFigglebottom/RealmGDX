class_name ValleyCausalRipples
extends RefCounted
## Cross-System Causal Ripple Engine for `ValleySession` (Wave 6B-2).
##
## Connects every major Living Valley simulation subsystem into 10 closed,
## deterministic, strictly per-slot causal loops:
##   1. Trial Verdicts       -> Chronicle time, needs, hardship imprint, NoticeFeed, CompanionParty, FactionLedger, Telemetry
##   2. Election Outcomes    -> FactionLedger Elder rank (DirectiveDesk unlock), NoticeFeed, CompanionParty, Codex; Bribe/Smear -> TrialSim crimes
##   3. Site Dungeons        -> Deterministic LootRoller ItemModel + coin hoard, equipped main_hand slay/promotion, bounties, CompanionParty, Codex, Telemetry
##   4. Camp/Craft/Gather    -> Camp cook/sharpen/watch -> FullNeedsDisease/ItemLedger/M9ArmourMaterials; Gather -> ValleySurfaces + ValleyPurse; Legendary promotion -> NoticeFeed/Family/Codex
##   5. War & Sea            -> Sieges -> settlement structure state + AdaptiveMusicDirector; Caught smuggling -> TrialSim crimes; Maritime/Shipyard -> deed history + Codex
##   6. Life Events          -> Bounded HardshipImprint, Telemetry defeat log, deed history, Ironman permadeath heir succession + AutosaveManager close-out
##   7. Stealth Caught       -> Pickpocket/Plant/Heist alarm -> TrialSim crime record, deed history, NoticeFeed
##   8. Daily World Sync     -> AstronomyOmensSim -> StealthSim/LairSim/BossEncounterSim/ReligionMythsSim/omens; WeatherClimateSim -> MaritimeShippingSim
##   9. Heir Succession      -> PropertyDeeds inheritance claim, ItemLedger heirloom transfer, Chronicle childhood HardshipImprint, deed history, NoticeFeed
##  10. M12 Hub Actions      -> One-Purse ValleyPurse sync, ValleySurfaces.market supply pulse, FactionLedger/CompanionParty standing & underworld heat, NoticeFeed, deed_history, lazy-safe Codex, Telemetry
##
## Guarantees:
##   - Duck-typed `session: Object` access (`has_method` / `get`) for forward/backward compatibility.
##   - Strictly MULTIPLAYER_READY: every mutation keyed by `player_slot: int` (0..254), ZERO player singletons.
##   - ZERO raw RNG (`RealmRng` exclusively), ZERO UI Controls/Nodes.
##   - Every `NoticeFeed` push guarded by `entry_for_event()` / `entry_for_deed()`.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const MAX_SLOT := 254

const ELECTION_OPS: Array[StringName] = [
	&"election_tally",
	&"election_bribe",
	&"election_smear",
]

const CRAFT_CAMP_GATHER_OPS: Array[StringName] = [
	&"camp_cook",
	&"camp_sharpen",
	&"camp_night_watch",
	&"gather_forage",
	&"gather_mine",
	&"gather_hunt",
	&"forge_item",  # theme-lint: ok (canonical ItemLedger op id)
	&"craft",
	&"m9_exotic_forge",  # theme-lint: ok (canonical M9AlchemyForge op id)
	&"m13_enchant_item",  # theme-lint: ok (canonical M13Session op id)
	&"name_item",
	&"record_slay",
]

const WAR_SEA_OPS: Array[StringName] = [
	&"siege_start",
	&"siege_bombard",
	&"wall_repair",
	&"siege_lift",
	&"maritime_smuggle_cove",
	&"maritime_salvage_wreck",
	&"maritime_escort_convoy",
	&"shipyard_advance_or_launch",
]

const STEALTH_CAUGHT_OPS: Array[StringName] = [
	&"stealth_pickpocket",
	&"stealth_plant",
	&"pickpocket",
	&"plant_item",
	&"heist_lockpick_tension",
	&"heist_disarm_trap",
]

const M12_HUB_OPS: Array[StringName] = [
	&"institution_action",
	&"enterprise_action",
	&"civic_martial_action",
	&"artisan_action",
	&"agrarian_action",
	&"court_spectacle_action",
]

const M12_HUB_OP_META := {
	&"institution_action": {"hub": "institutions", "sub_key": "institution"},
	&"enterprise_action": {"hub": "enterprise", "sub_key": "enterprise"},
	&"civic_martial_action": {"hub": "civic_martial", "sub_key": "system"},
	&"artisan_action": {"hub": "artisans", "sub_key": "artisan"},
	&"agrarian_action": {"hub": "agrarian", "sub_key": "agrarian"},
	&"court_spectacle_action": {"hub": "court_spectacle", "sub_key": "spectacle"},
}

const M12_CLANDESTINE_SUBSYSTEMS: Array[String] = [
	"underworld_heist",
	"intrigue",
	"intrigue_network",
]

const M12_MARKET_GOOD_MAP := {
	# agrarian
	"forestry_glassworks": &"timber",  # theme-lint: ok (canonical M12 subsystem id)
	"hydropower_mills": &"grain",
	"polder_dyke": &"grain",
	"viticulture": &"grain",
	"distillery_aquavitae": &"grain",
	"royal_apiary": &"grain",  # theme-lint: ok (canonical M12 subsystem id)
	"botanical_orangery": &"grain",
	"saltworks_fishery": &"meat_fish",
	"royal_icehouse": &"meat_fish",  # theme-lint: ok (canonical M12 subsystem id)
	# artisans
	"royal_armoury": &"tools_weapons",  # theme-lint: ok (canonical M12 subsystem id)
	"wheelwright_carriage": &"tools_weapons",  # theme-lint: ok (canonical M12 subsystem id)
	"horology_bell": &"tools_weapons",
	"sculptor_foundry": &"tools_weapons",  # theme-lint: ok (canonical M12 subsystem id)
	"goldsmith_lapidary": &"luxury",  # theme-lint: ok (canonical M12 subsystem id)
	"ceramics_majolica": &"luxury",
	"chandlers_perfumery": &"luxury",
	"buon_fresco": &"luxury",
	"luthier_organ": &"luxury",
	"optics_lens": &"luxury",
	"papermill_vellum": &"luxury",
	"tannery_saddlery": &"cloth",  # theme-lint: ok (canonical M12 subsystem id)
	# enterprise
	"mining_foundry": &"iron",  # theme-lint: ok (canonical M12 subsystem id & market good)
	"culinary_brewing": &"grain",
	"herbalism": &"grain",
	"manor_estate": &"grain",  # theme-lint: ok (canonical M12 subsystem id)
	"excavation": &"luxury",
	"library_press": &"luxury",
	# court_spectacle
	"textile_sumptuary": &"cloth",
	"royal_banquet": &"luxury",  # theme-lint: ok (canonical M12 subsystem id)
	"amber_coral": &"luxury",
	"pageant_fireworks": &"luxury",
	"fauna_ecology": &"meat_fish",
	"stables_falconry": &"meat_fish",
	# civic_martial
	"stone_bridge": &"stone",
	"siege_fortification": &"stone",  # theme-lint: ok (canonical M12 subsystem id)
	"canal_locks": &"stone",
	"shipwreck_salvage": &"timber",
	# institutions
	"royal_mint": &"luxury",  # theme-lint: ok (canonical M12 subsystem id)
	"market_auction": &"luxury",
	"market_auctions": &"luxury",
	"craft_guild": &"luxury",  # theme-lint: ok (canonical M12 subsystem id)
	"craft_guilds": &"luxury",  # theme-lint: ok (canonical M12 subsystem id)
}

const GATHER_GOOD_MAP := {
	"venison": &"meat_fish",
	"boar_meat": &"meat_fish",
	"rabbit_meat": &"meat_fish",
	"fowl_meat": &"meat_fish",
	"fish": &"meat_fish",
	"iron_ore": &"iron",  # theme-lint: ok (canonical market good & ore id)
	"copper_ore": &"iron",  # theme-lint: ok (canonical market good & ore id)
	"coal_seam": &"iron",  # theme-lint: ok (canonical market good & ore id)
	"tin_ore": &"iron",  # theme-lint: ok (canonical market good & ore id)
	"bog_ore": &"iron",  # theme-lint: ok (canonical market good & ore id)
	"silver_ore": &"iron",  # theme-lint: ok (canonical market good & ore id)
	"stone_ore": &"stone",
	"limestone": &"stone",
	"flint_nodule": &"stone",
	"slate_slab": &"stone",
	"clay_lump": &"stone",
	"herbs": &"grain",
	"mushrooms": &"grain",
	"wild_berries": &"grain",
	"roots": &"grain",
	"nuts": &"grain",
	"wild_grain": &"grain",
	"pelt": &"cloth",
	"tallow": &"cloth",
	"resin_bark": &"cloth",
	"hide": &"cloth",
	"flax": &"cloth",
	"wool_tuft": &"cloth",
	"timber_log": &"timber",
	"fallen_branch": &"timber",
}

const HARDSHIP_EVENT_TOKEN_MAP := {
	"defeat": "battle",
	"drowned": "flood",
	"acute_illness": "plague",
	"gaol": "sacked",
	"bankruptcy": "famine",
	"exile": "caravan_lost",
}

const COMPANION_DEED_FALLBACK := {
	"convicted": "steal",
	"acquitted": "civic_service",
	"election_won": "civic_service",
	"dungeon_cleared": "defend_town",
}


# ==============================================================================
# Top-Level Coordinator Entrypoints
# ==============================================================================

static func after_sim_command(
	session: Object,
	slot: int,
	op: StringName,
	args: Dictionary,
	res: Dictionary
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null or not _is_valid_slot(slot) or not (res is Dictionary):
		return {"ripples": ripples, "details": details}

	var eff_res := _unwrap_result(res)
	var a: Dictionary = args if args is Dictionary else {}

	if op == &"trial_resolve":
		_merge_outcome(ripples, details, on_trial_resolved(session, slot, a, eff_res))
	elif op in ELECTION_OPS:
		_merge_outcome(ripples, details, on_election_event(session, slot, op, a, eff_res))
	elif op in CRAFT_CAMP_GATHER_OPS:
		_merge_outcome(ripples, details, on_craft_camp_gather(session, slot, op, a, eff_res))
	elif op in WAR_SEA_OPS:
		_merge_outcome(ripples, details, on_war_sea_event(session, slot, op, a, eff_res))
	elif op in STEALTH_CAUGHT_OPS:
		_merge_outcome(ripples, details, on_stealth_caught(session, slot, op, a, eff_res))
	elif op == &"heir_succeed":
		_merge_outcome(ripples, details, on_heir_succession(session, slot, a, eff_res))
	elif op in M12_HUB_OPS:
		_merge_outcome(ripples, details, on_m12_hub_action(session, slot, op, a, res))

	return {"ripples": ripples, "details": details}


static func after_site_dungeon(
	session: Object,
	slot: int,
	site_id: String,
	action: String,
	arg: Variant,
	res: Dictionary
) -> Dictionary:
	return on_site_dungeon_event(session, slot, site_id, action, arg, res)


static func on_day_advanced(
	session: Object,
	days: int,
	weather: String = ""
) -> Dictionary:
	return on_day_world_sync(session, days, weather)


# ==============================================================================
# Loop 1: Trial Verdict Causal Ripple
# ==============================================================================

static func on_trial_resolved(
	session: Object,
	slot: int,
	args: Dictionary,
	res: Dictionary
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null or not _is_valid_slot(slot) or not bool(res.get("ok", false)):
		return {"ripples": ripples, "details": details}

	var docket: Dictionary = res["docket"] if res.get("docket") is Dictionary else res
	var verdict := String(docket.get("verdict", res.get("verdict", ""))).strip_edges().to_lower()
	if verdict == "":
		return {"ripples": ripples, "details": details}

	var gaol_days := maxi(0, int(docket.get("gaol_days", res.get("gaol_days", 0))))
	var fine_due_cp := maxi(0, int(docket.get("fine_due_cp", res.get("fine_due_cp", 0))))
	var fine_paid_cp := maxi(0, int(docket.get("fine_paid_cp", res.get("fine_paid_cp", 0))))
	var jurisdiction := String(docket.get("jurisdiction", res.get("jurisdiction", args.get("jurisdiction", ""))))
	var sid := _slot_settlement(session, slot)
	var tick := _current_tick(session)

	details["verdict"] = verdict
	details["jurisdiction"] = jurisdiction

	match verdict:
		"gaol_sentence":
			if gaol_days > 0:
				var ch: Object = _get_obj(session, &"chronicle")
				if ch != null and ch.has_method(&"advance_days"):
					ch.call(&"advance_days", gaol_days)
					details["chronicle_advanced_days"] = gaol_days
				if session.has_method(&"sync_all"):
					session.call(&"sync_all")
				var liv: Object = _ensure_livelihoods_slot(session, slot)
				if liv != null:
					var w_dict := {"weather": _current_weather(session)}
					var step_days := mini(gaol_days, 30)
					if liv.has_method(&"advance_slot_day"):
						for _i in step_days:
							liv.call(&"advance_slot_day", slot, w_dict)
						details["livelihoods_days_stepped"] = step_days
					var nd: Object = _get_obj(liv, &"needs_disease")
					if nd != null and nd.has_method(&"tick_hours"):
						nd.call(&"tick_hours", slot, float(gaol_days) * 24.0, {
							"ambient_temp_c": 11.0,
							"exertion": 0.65,
							"dirty_work": 0.4,
							"tick": _current_tick(session),
							"settlement_id": sid,
						})
						details["needs_hours_ticked"] = float(gaol_days) * 24.0
				var life_out := on_life_event(session, slot, "gaol", {
					"gaol_days": gaol_days,
					"jurisdiction": jurisdiction,
					"settlement_id": sid,
					"severity": clampf(float(gaol_days) / 7.0, 0.5, 2.5),
				})
				details["life_event"] = life_out
				_append_deed_history(session, {
					"tick": _current_tick(session),
					"slot": slot,
					"settlement_id": sid,
					"deed_kind": "trial_gaol_sentence",
					"source": "causal_ripple",
					"gaol_days": gaol_days,
					"jurisdiction": jurisdiction,
				})
				var notice_ok := _push_notice_event(session, slot, "Verdict", {  # l10n: ok (kinds of deeds, as the Chronicle files them)
					"settlement_id": sid,
					"tick": _current_tick(session),
					"importance": 0.85,
					"player_caused": true,
					"text": ScreenWords.w("valley.causal_ripples.you_served_in_the_lock_up", {"count": VoiceWords.count(gaol_days, "day")}),
				})
				details["notice_pushed"] = notice_ok
				details["companion"] = _apply_companion_deed(session, slot, "convicted", 0.9, {
					"settlement_id": sid,
					"verdict": verdict,
					"gaol_days": gaol_days,
				})
				_record_telemetry_consequence(session, slot, "trial_resolve", "gaol_sentence")
				ripples.append("trial_gaol_sentence")

		"fined", "stocks_pillory":
			_append_deed_history(session, {
				"tick": tick,
				"slot": slot,
				"settlement_id": sid,
				"deed_kind": "trial_" + verdict,
				"source": "causal_ripple",
				"fine_due_cp": fine_due_cp,
				"fine_paid_cp": fine_paid_cp,
				"jurisdiction": jurisdiction,
			})
			_push_notice_event(session, slot, "Verdict", {  # l10n: ok (kinds of deeds, as the Chronicle files them)
				"settlement_id": sid,
				"tick": tick,
				"importance": 0.72,
				"player_caused": true,
				"text": ScreenWords.w("valley.causal_ripples.the_court_you_paid", {"verdict": ScreenWords.w("valley.causal_ripples.put_you_in_the_stocks_and_fined") if verdict == "stocks_pillory" else ScreenWords.w("valley.causal_ripples.fined_you"), "money": VoiceWords.money(fine_due_cp), "money2": VoiceWords.money(fine_paid_cp)}),
			})
			if fine_due_cp > 0 and fine_paid_cp < fine_due_cp:
				var shortfall := fine_due_cp - fine_paid_cp
				var bank_out := on_life_event(session, slot, "bankruptcy", {
					"fine_due_cp": fine_due_cp,
					"fine_paid_cp": fine_paid_cp,
					"shortfall_cp": shortfall,
					"jurisdiction": jurisdiction,
					"settlement_id": sid,
					"severity": clampf(float(shortfall) / 100.0, 0.5, 2.5),
				})
				details["bankruptcy_life_event"] = bank_out
				_record_telemetry_consequence(session, slot, "trial_resolve", "bankruptcy")
				ripples.append("trial_fine_bankruptcy")
			else:
				_record_telemetry_consequence(session, slot, "trial_resolve", verdict)
				ripples.append("trial_" + verdict)

		"exiled_outlaw":
			var fac_res := _apply_exile_faction_penalty(session, slot, sid, jurisdiction)
			details["faction_penalty"] = fac_res
			var exile_out := on_life_event(session, slot, "exile", {
				"jurisdiction": jurisdiction,
				"settlement_id": sid,
				"severity": 1.6,
			})
			details["life_event"] = exile_out
			_append_deed_history(session, {
				"tick": tick,
				"slot": slot,
				"settlement_id": sid,
				"deed_kind": "trial_exiled_outlaw",
				"source": "causal_ripple",
				"jurisdiction": jurisdiction,
			})
			var pushed_ex := _push_notice_event(session, slot, "Exile", {  # l10n: ok (kinds of deeds, as the Chronicle files them)
				"settlement_id": sid,
				"tick": tick,
				"importance": 0.90,
				"player_caused": true,
				"text": ScreenWords.w("valley.causal_ripples.the_court_proclaimed_you"),
			})
			if not pushed_ex:
				pushed_ex = _push_notice_event(session, slot, "Verdict", {  # l10n: ok (kinds of deeds, as the Chronicle files them)
					"settlement_id": sid,
					"tick": tick,
					"importance": 0.90,
					"player_caused": true,
					"text": ScreenWords.w("valley.causal_ripples.the_court_proclaimed_you_an"),
				})
			details["notice_pushed"] = pushed_ex
			details["companion"] = _apply_companion_deed(session, slot, "convicted", 1.1, {
				"settlement_id": sid,
				"verdict": verdict,
			})
			_record_telemetry_consequence(session, slot, "trial_resolve", "exiled_outlaw")
			ripples.append("trial_exiled_outlaw")

		"acquitted":
			var pushed_p := _push_notice_event(session, slot, "Pardon", {  # l10n: ok (kinds of deeds, as the Chronicle files them)
				"settlement_id": sid,
				"tick": tick,
				"importance": 0.72,
				"player_caused": true,
				"text": ScreenWords.w("valley.causal_ripples.the_bench_cleared_you_of_the"),
			})
			details["notice_pushed"] = pushed_p
			details["companion"] = _apply_companion_deed(session, slot, "acquitted", 0.35, {
				"settlement_id": sid,
				"verdict": verdict,
			})
			_append_deed_history(session, {
				"tick": tick,
				"slot": slot,
				"settlement_id": sid,
				"deed_kind": "trial_acquitted",
				"source": "causal_ripple",
				"jurisdiction": jurisdiction,
			})
			_record_telemetry_consequence(session, slot, "trial_resolve", "acquitted")
			ripples.append("trial_acquitted")

	_reconcile_purse(session, slot)
	return {"ripples": ripples, "details": details}


# ==============================================================================
# Loop 2: Election Outcomes & Political Crime Forwarding
# ==============================================================================

static func on_election_event(
	session: Object,
	slot: int,
	op: StringName,
	args: Dictionary,
	res: Dictionary
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null or not _is_valid_slot(slot):
		return {"ripples": ripples, "details": details}

	var sid := _slot_settlement(session, slot)
	var tick := _current_tick(session)

	if op == &"election_tally":
		if not bool(res.get("ok", false)):
			return {"ripples": ripples, "details": details}
		var winner_id := String(res.get("winner_id", ""))
		var expected_id := "slot_%d" % slot
		if winner_id != expected_id:
			return {"ripples": ripples, "details": details}

		var promo := _promote_slot_to_elder(session, slot, sid, tick)
		details["faction_promotion"] = promo
		_append_deed_history(session, {
			"tick": tick,
			"slot": slot,
			"settlement_id": sid,
			"deed_kind": "election_won",
			"source": "causal_ripple",
			"campaign_id": int(res.get("campaign_id", args.get("campaign_id", 0))),
			"winner_id": winner_id,
			"faction_id": String(promo.get("faction_id", "")),
			"rank_index": int(promo.get("rank_index", 0)),
		})
		var pushed := _push_notice_event(session, slot, ScreenWords.w("valley.causal_ripples.election"), {
			"settlement_id": sid,
			"tick": tick,
			"importance": 0.88,
			"player_caused": true,
			"text": ScreenWords.w("valley.causal_ripples.you_won_the_councils_vote_and", {"rank_id": String(promo.get("rank_id", "elder")).capitalize()}),
		})
		details["notice_pushed"] = pushed
		details["companion"] = _apply_companion_deed(session, slot, "election_won", 0.85, {
			"settlement_id": sid,
			"campaign_id": int(res.get("campaign_id", 0)),
		})
		details["codex"] = _discover_codex_for_topic(
			session,
			slot,
			["election", "council", "directive", "chron_realm"],
			WorldCodexModel.CHAPTER_INSTITUTIONS,
			WorldCodexModel.CHAPTER_HERALDRY,
			"election_victory"
		)
		_record_telemetry_consequence(session, slot, "election_tally", "election_won")
		ripples.append("election_victory_elder_promoted")
		return {"ripples": ripples, "details": details}

	if op == &"election_bribe":
		var deed_b: Dictionary = res.get("deed", {}) if res.get("deed") is Dictionary else {}
		var witnessed := bool(deed_b.get("witnessed", res.get("witnessed", false))) or bool(res.get("caught", false))
		if not witnessed and not deed_b.has("witnessed") and int(args.get("witnesses", 0)) > 0 and bool(res.get("ok", false)):
			witnessed = true
		if witnessed:
			var bounty := maxi(65, int(res.get("bribe_bp", args.get("offer_units", 80))))
			var cr := _record_trial_crime(session, slot, {
				"deed_kind": "Bribery",  # l10n: ok (kinds of deeds, as the Chronicle files them)
				"subtype": "election_bribe",
				"bounty_delta": bounty,
				"confidence": 230,
				"witness_ids": [9100 + slot],
				"tick": tick,
			})
			details["crime"] = cr
			_append_deed_history(session, {
				"tick": tick,
				"slot": slot,
				"settlement_id": sid,
				"deed_kind": "election_bribe_caught",
				"source": "causal_ripple",
				"bounty_delta": bounty,
			})
			ripples.append("election_bribe_crime")
		return {"ripples": ripples, "details": details}

	if op == &"election_smear":
		var deed_s: Dictionary = res.get("deed", {}) if res.get("deed") is Dictionary else {}
		var exposed := bool(deed_s.get("exposed", res.get("exposed", false)))
		if exposed:
			var cr_s := _record_trial_crime(session, slot, {
				"deed_kind": "Fraud",  # l10n: ok (kinds of deeds, as the Chronicle files them)
				"subtype": "election_smear",
				"bounty_delta": 85,
				"confidence": 220,
				"witness_ids": [9200 + slot],
				"tick": tick,
			})
			details["crime"] = cr_s
			_append_deed_history(session, {
				"tick": tick,
				"slot": slot,
				"settlement_id": sid,
				"deed_kind": "election_smear_exposed",
				"source": "causal_ripple",
			})
			ripples.append("election_smear_crime")
		return {"ripples": ripples, "details": details}

	return {"ripples": ripples, "details": details}


# ==============================================================================
# Loop 3: Site Dungeon Loot, Slay, Legend Promotion & Bounties
# ==============================================================================

static func on_site_dungeon_event(
	session: Object,
	slot: int,
	site_id: String,
	action: String,
	arg: Variant,
	res: Dictionary
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null or not _is_valid_slot(slot) or not bool(res.get("ok", false)):
		return {"ripples": ripples, "details": details}

	var events: Array = res.get("events", []) if res.get("events") is Array else []
	var is_first := bool(res.get("first", false))
	var rewarded := bool(res.get("rewarded", false))
	var sid := _slot_settlement(session, slot)
	var tick := _current_tick(session)
	var year := _current_year(session)
	var wseed := _world_seed(session)
	var act_low := action.strip_edges().to_lower()

	# 3A. Loot Reward -> Deterministic LootRoller ItemModel + Coin Hoard (40..120 cp)
	if act_low == "loot_reward" and not res.has("loot") and (is_first or rewarded or ("looted" in events)):   # cloud DB loot answered: no second roll
		var led := _ensure_item_ledger_slot(session, slot)
		var loot_eid := RealmRng.hash_string("site_loot:%s:%s:%d" % [site_id, String(arg), slot])
		var hoard_cp := RealmRng.draw_int_range(wseed, loot_eid, RealmRng.STREAM_CNT_LOOT, tick, slot, 40, 120)
		var item_added_id := 0

		if led != null and led.data != null:
			var biome := _valid_loot_biome(session, led.data)
			var sname := _settlement_name(session, sid)
			var w_tiers: Array[String] = ["poor", "middling", "rich"]
			var tier_idx := RealmRng.draw_int_range(wseed, loot_eid, RealmRng.STREAM_CNT_LOOT, tick, 1, 0, w_tiers.size() - 1)
			var w_bases: Array = LootRoller.HEIRLOOM_WEAPONS
			var base_idx := RealmRng.draw_int_range(wseed, loot_eid, RealmRng.STREAM_CNT_LOOT, tick, 2, 0, w_bases.size() - 1)
			var npc_id := 70000 + int(RealmRng.draw_int_range(wseed, loot_eid, RealmRng.STREAM_CNT_LOOT, tick, 3, 1, 9000))
			var rolled := LootRoller.roll_npc_weapon(
				led.data,
				biome,
				sname,
				npc_id,
				ScreenWords.w("valley.causal_ripples.site_guardian"),
				w_tiers[tier_idx],
				wseed,
				year,
				tick,
				String(w_bases[base_idx])
			)
			if bool(rolled.get("ok", false)) and rolled.get("item") is ItemModel:
				var it: ItemModel = rolled["item"] as ItemModel
				if led.get_item(slot, it.item_id) != null:
					var salt_seq := led.list_items(slot).size() + 1
					it.item_id = RealmRng.draw_u64(wseed, loot_eid ^ slot, RealmRng.STREAM_CNT_LOOT, tick + salt_seq, 9010) & 0x7FFFFFFFFFFFFFFF
				var pid := _slot_person_id(session, slot)
				it.holder_id = pid
				it.owner_of_record = pid
				var add_res := led.add_item(slot, it, "")
				if bool(add_res.get("ok", false)):
					item_added_id = it.item_id
					details["loot_item_id"] = it.item_id
					details["loot_item_name"] = it.display_name

		_credit_coin(session, slot, hoard_cp)
		_reconcile_purse(session, slot)
		details["hoard_coin_cp"] = hoard_cp  # theme-lint: ok (canonical currency unit key)
		_append_deed_history(session, {
			"tick": tick,
			"slot": slot,
			"settlement_id": sid,
			"deed_kind": "site_dungeon_loot_reward",
			"source": "causal_ripple",
			"site_id": site_id,
			"item_id": item_added_id,
			"coin_cp": hoard_cp,  # theme-lint: ok (canonical currency key)
		})
		ripples.append("site_dungeon_loot_reward")

	# 3B. Boss Slain / Site Cleared -> Equipped main_hand record_slay + Bounty + Companion + Codex + Telemetry
	var boss_slain := "boss_slain" in events
	var cleared := "cleared" in events
	if boss_slain or cleared:
		var bounty_cp := (150 if boss_slain else 0) + (100 if cleared else 0)
		# cloud DB life after: a place cleared before (now retaken, haunted or reinforced) pays the town's thanks once
		# per clearing, not the first bounty again (SiteAfter caps a site at 4 changes, so this stays bounded).
		if int(SiteAfterLive.row(session, site_id).get("clears", 0)) >= 1:
			bounty_cp = int(SiteAfter.cap("reclear_thanks_cp")) if cleared else 0
			details["reclear"] = true
		var led2 := _ensure_item_ledger_slot(session, slot)
		if led2 != null:
			var st: Dictionary = led2.slot_state(slot)
			var eq: Dictionary = st.get("equipment", {}) if st.get("equipment") is Dictionary else {}
			var main_iid := int(eq.get("main_hand", 0))
			if main_iid > 0:
				var it_eq: ItemModel = led2.get_item(slot, main_iid)
				var was_promoted := it_eq.promoted if it_eq != null else false
				var victim_name := String(arg).strip_edges()
				var boss_name := _db_boss_victim(session, site_id, action, String(arg))   # cloud DB: the boss's own name
				if boss_name != "":
					victim_name = boss_name
				if victim_name == "":
					victim_name = ScreenWords.w("valley.causal_ripples.site_guardian_of", {"site_id": site_id})
				var slay_res := led2.submit_command(slot, "record_slay", {
					"item_id": main_iid,
					"victim_name": victim_name,
					"place": _db_place(session, site_id),
				})
				details["weapon_slay"] = slay_res
				var now_promoted := bool(slay_res.get("promoted", false))
				if it_eq != null and it_eq.promoted:
					now_promoted = true
				if now_promoted and (not was_promoted or bool(slay_res.get("ok", false))):
					var leg := _on_legendary_item_promoted(session, slot, it_eq, "site_dungeon_slay", site_id)
					details["legendary_promotion"] = leg
					ripples.append("legendary_item_promoted")

		if bounty_cp > 0:
			_credit_coin(session, slot, bounty_cp)
			_reconcile_purse(session, slot)
			details["bounty_cp"] = bounty_cp

		details["companion"] = _apply_companion_deed(session, slot, "dungeon_cleared", 0.9, {
			"settlement_id": sid,
			"site_id": site_id,
			"boss_slain": boss_slain,
			"cleared": cleared,
		})
		_append_deed_history(session, {
			"tick": tick,
			"slot": slot,
			"settlement_id": sid,
			"deed_kind": "site_dungeon_cleared" if cleared else "site_dungeon_boss_slain",
			"source": "causal_ripple",
			"site_id": site_id,
			"boss_slain": boss_slain,
			"cleared": cleared,
			"bounty_cp": bounty_cp,
		})
		details["codex"] = _discover_codex_for_topic(
			session,
			slot,
			[site_id, "sunken_vault", "vault", "dungeon"],
			WorldCodexModel.CHAPTER_LANDMARKS,
			WorldCodexModel.CHAPTER_WILDLIFE,
			"site_dungeon_clear"
		)
		var tel: Object = _get_obj(session, &"telemetry")
		if tel != null and tel.has_method(&"record_combat"):
			tel.call(&"record_combat", slot, tick * 60, true, 18000)
			details["telemetry_combat_logged"] = true
		if boss_slain:
			ripples.append("site_dungeon_boss_slain")
		if cleared:
			ripples.append("site_dungeon_cleared")

	return {"ripples": ripples, "details": details}


# ==============================================================================
# Loop 4: Campcraft, Gathering & Legendary Craft Promotion
# ==============================================================================

static func on_craft_camp_gather(
	session: Object,
	slot: int,
	op: StringName,
	args: Dictionary,
	res: Dictionary
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null or not _is_valid_slot(slot) or not bool(res.get("ok", false)):
		return {"ripples": ripples, "details": details}

	var sid := _slot_settlement(session, slot)
	var tick := _current_tick(session)

	if op == &"camp_cook":
		var liv: Object = _ensure_livelihoods_slot(session, slot)
		if liv != null:
			var nd: Object = _get_obj(liv, &"needs_disease")
			if nd != null and nd.has_method(&"eat_meal"):
				var meal: Dictionary = res["meal"] if res.get("meal") is Dictionary else res
				var quality := float(meal.get("quality", 0.65))
				var nutrition := clampf(36.0 + quality * 28.0, 20.0, 75.0)
				var spoiled := bool(meal.get("spoiled", false))
				var buff := {
					"name": String(meal.get("label", meal.get("recipe_id", "camp_meal"))),
					"stamina_bonus": clampf(float(meal.get("stamina_buff_milli", 120)) / 1000.0, 0.02, 0.35),
					"warmth_bonus": clampf(float(meal.get("warmth_milli_c", 2000)) / 8000.0, 0.02, 0.50),
					"remaining_hours": 6.0,
				}
				var eat_res: Variant = nd.call(&"eat_meal", slot, nutrition, spoiled, buff, tick, sid)
				details["eat_meal"] = eat_res
				ripples.append("camp_cook_fed_needs")
		return {"ripples": ripples, "details": details}

	if op == &"camp_sharpen":
		var mode := String(args.get("mode", "blade")).strip_edges().to_lower()  # theme-lint: ok (CampcraftHearthSim sharpen mode)
		var m9: Object = _get_obj(session, &"m9_world")
		var repaired_weapon := false
		var repaired_armour: Array[String] = []  # theme-lint: ok (local var mirrors M9ArmourMaterials)

		if m9 != null:
			var led: Object = _get_obj(m9, &"item_ledger")
			if led is ItemLedger and mode != "armour":  # theme-lint: ok (CampcraftHearthSim sharpen mode)
				var iled := led as ItemLedger
				if iled.is_slot_active(slot):
					var st: Dictionary = iled.slot_state(slot)
					var eq: Dictionary = st.get("equipment", {}) if st.get("equipment") is Dictionary else {}
					var target_iid := int(eq.get("main_hand", 0))
					if target_iid <= 0:
						for it: ItemModel in iled.list_items(slot):
							var cur_dur := int(it.condition.get("durability_hits", 0))
							var max_dur := int(it.condition.get("max_durability_hits", 0))
							if cur_dur > 0 and cur_dur < max_dur and MendRules.stone_will_do(it):
								target_iid = it.item_id
								break
					var hone := iled.get_item(slot, target_iid) if target_iid > 0 else null
					if hone != null and MendRules.stone_will_do(hone):   # cloud W: a stone at the fire keeps an edge; a worn blade wants the forge
						var rep_w := iled.submit_command(slot, "repair_item", {"item_id": target_iid})
						details["weapon_repair"] = rep_w
						repaired_weapon = bool(rep_w.get("ok", false))

			var arm: Object = _get_obj(m9, &"armour")  # theme-lint: ok (M9WorldState.armour property)
			if arm != null and arm.has_method(&"get_slot_armour") and arm.has_method(&"repair_piece"):  # theme-lint: ok (M9ArmourMaterials API)
				var ast: Variant = arm.call(&"get_slot_armour", slot)  # theme-lint: ok (M9ArmourMaterials API)
				if ast is Dictionary:
					var pieces: Dictionary = (ast as Dictionary).get("pieces", {}) if (ast as Dictionary).get("pieces") is Dictionary else {}
					var pkeys := pieces.keys()
					pkeys.sort()
					for pk_v: Variant in pkeys:
						var pk := String(pk_v)
						var piece: Dictionary = pieces[pk_v]
						var needs_fix := float(piece.get("condition", 1.0)) < 1.0 or int(piece.get("dents", 0)) > 0 or int(piece.get("corrosion_steps", 0)) > 0
						if mode == "armour" or needs_fix:  # theme-lint: ok (CampcraftHearthSim sharpen mode)
							var rep_a: Variant = arm.call(&"repair_piece", slot, pk, 0.25, true)
							if rep_a is Dictionary and bool((rep_a as Dictionary).get("ok", false)):
								repaired_armour.append(pk)
					if not repaired_armour.is_empty():
						details["armour_repaired_slots"] = repaired_armour  # theme-lint: ok (canonical M9ArmourMaterials result key)

		if repaired_weapon or not repaired_armour.is_empty():
			ripples.append("camp_sharpen_repaired_gear")
		return {"ripples": ripples, "details": details}

	if op == &"camp_night_watch":
		var liv_w: Object = _ensure_livelihoods_slot(session, slot)
		if liv_w != null:
			var nd_w: Object = _get_obj(liv_w, &"needs_disease")
			if nd_w != null and nd_w.has_method(&"sleep_rest"):
				var hrs := clampf(float(res.get("sleep_hours", res.get("hours", 8.0))), 4.0, 10.0)
				var bed_q := clampf(float(res.get("shelter_quality", 0.9)), 0.5, 1.4)
				var near_hearth := bool(res.get("fire_lit", res.get("near_hearth", true)))
				var slp_res: Variant = nd_w.call(&"sleep_rest", slot, hrs, bed_q, near_hearth)
				details["sleep_rest"] = slp_res
				ripples.append("camp_night_watch_rested")
		return {"ripples": ripples, "details": details}

	if op in [&"gather_forage", &"gather_mine", &"gather_hunt"]:
		var raw_item := String(res.get("item_id", "")).strip_edges().to_lower()
		var qty := maxi(0, int(res.get("qty", 0)))
		if bool(res.get("in_ledger", false)):
			# Cloud W ledger: the pick already lies in the ItemLedger as goods; crediting a market good for it too
			# would count it twice (one thing owned, one place).
			details["gathered_item"] = raw_item
			details["in_ledger_qty"] = qty
			ripples.append("gather_into_ledger")
		elif qty > 0:
			var good_sn := _map_gather_good(op, raw_item)
			var surf: Object = _get_obj(session, &"surfaces")
			if surf != null and surf.has_method(&"has_player") and bool(surf.call(&"has_player", slot)) and surf.has_method(&"credit_goods"):
				surf.call(&"credit_goods", slot, good_sn, qty)
				_reconcile_purse(session, slot)
				details["gathered_item"] = raw_item
				details["credited_good"] = String(good_sn)
				details["credited_qty"] = qty
				ripples.append("gather_credited_market_goods")
		return {"ripples": ripples, "details": details}

	# Legendary / promoted craft checks: forge_item, craft, m9_exotic_forge, m13_enchant_item, name_item, record_slay
	var item_obj: ItemModel = null
	if res.get("item") is ItemModel:
		item_obj = res["item"] as ItemModel
	else:
		var iid := int(res.get("item_id", args.get("item_id", 0)))
		if iid > 0:
			var led_c := _ensure_item_ledger_slot(session, slot)
			if led_c != null:
				item_obj = led_c.get_item(slot, iid)

	var is_promoted := bool(res.get("promoted", false)) or bool(res.get("legendary", false))
	if item_obj != null and item_obj.promoted:
		is_promoted = true
	if is_promoted:
		var leg_res := _on_legendary_item_promoted(
			session,
			slot,
			item_obj,
			String(op),
			String(res.get("display_name", res.get("name", "")))
		)
		details["legendary_promotion"] = leg_res
		ripples.append("legendary_item_promoted")

	return {"ripples": ripples, "details": details}


# ==============================================================================
# Loop 5: Siege Warfare & Maritime / Shipyard Ripples
# ==============================================================================

static func on_war_sea_event(
	session: Object,
	slot: int,
	op: StringName,
	args: Dictionary,
	res: Dictionary
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null or not _is_valid_slot(slot):
		return {"ripples": ripples, "details": details}

	var sid := int(res.get("settlement_id", args.get("settlement_id", _slot_settlement(session, slot))))
	if sid <= 0:
		sid = _slot_settlement(session, slot)
	var tick := _current_tick(session)

	if op in [&"siege_start", &"siege_bombard", &"wall_repair", &"siege_lift"]:
		if not bool(res.get("ok", false)):
			return {"ripples": ripples, "details": details}
		var siege_st: Dictionary = {}
		var m8: Object = _get_obj(session, &"hub_m8")
		if m8 != null:
			var civic: Object = _get_obj(m8, &"civic")
			if civic != null and civic.has_method(&"get_siege_status"):
				var raw_st: Variant = civic.call(&"get_siege_status", sid)
				if raw_st is Dictionary and bool((raw_st as Dictionary).get("ok", false)):
					siege_st = raw_st as Dictionary

		var breaches := 0
		if siege_st.get("breached_sections") is Array:
			breaches = (siege_st["breached_sections"] as Array).size()
		if bool(res.get("wall_breached", false)) or bool(res.get("section_breached", false)):
			breaches = maxi(breaches, 1)
		var under_siege := false
		if op == &"siege_lift":
			under_siege = false
		elif op in [&"siege_start", &"siege_bombard"]:
			under_siege = true
		else:
			under_siege = bool(siege_st.get("under_siege", false))

		if session.has_method(&"get_structure_state"):
			var st_v: Variant = session.call(&"get_structure_state", sid)
			if st_v is Dictionary:
				var st: Dictionary = st_v as Dictionary
				var cur_cond := int(st.get("granary_condition", 100))
				if op == &"siege_bombard":
					var volleys := maxi(1, int(res.get("volleys", args.get("volleys", 1))))
					var dmg := maxi(4, volleys * 6 + (10 if bool(res.get("section_breached", false)) else 0))
					cur_cond = clampi(cur_cond - dmg, 0, 100)
				elif op == &"wall_repair":
					var restored := maxi(5, int(round(float(res.get("hp_restored", 20.0)) * 0.4)))
					cur_cond = clampi(cur_cond + restored, 0, 100)
				elif op == &"siege_lift":
					cur_cond = clampi(cur_cond + 4, 0, 100)
				st["granary_condition"] = cur_cond
				st["siege_breaches"] = breaches
				st["under_siege"] = under_siege
				details["granary_condition"] = cur_cond
				details["siege_breaches"] = breaches
				details["under_siege"] = under_siege

		_append_deed_history(session, {
			"tick": tick,
			"slot": slot,
			"settlement_id": sid,
			"deed_kind": String(op),
			"source": "causal_ripple",
			"siege_breaches": breaches,
			"under_siege": under_siege,
		})
		if session.has_method(&"sync_music_context"):
			var threat := 0.15
			if op == &"siege_bombard" or breaches > 0:
				threat = 0.90
			elif op == &"siege_start" or under_siege:
				threat = 0.75
			details["music_context"] = session.call(&"sync_music_context", slot, {
				"threat": threat,
				"in_settlement": true,
				"under_siege": under_siege,
			})
		ripples.append("siege_world_state_updated")
		return {"ripples": ripples, "details": details}

	if op == &"maritime_smuggle_cove":
		var caught := bool(res.get("caught", false)) or bool(res.get("confiscated", false)) or bool(res.get("intercepted", false))
		if caught:
			var bounty := maxi(60, int(res.get("bounty_cp", res.get("fine_cp", 120))))
			var cr := _record_trial_crime(session, slot, {
				"deed_kind": "Smuggling",  # l10n: ok (kinds of deeds, as the Chronicle files them)
				"subtype": "maritime_smuggle_cove",
				"bounty_delta": bounty,
				"confidence": 240,
				"witness_ids": [9300 + slot],
				"tick": tick,
			})
			details["crime"] = cr
			_append_deed_history(session, {
				"tick": tick,
				"slot": slot,
				"settlement_id": sid,
				"deed_kind": "maritime_smuggle_caught",
				"source": "causal_ripple",
				"bounty_delta": bounty,
			})
			ripples.append("maritime_smuggle_crime")
		return {"ripples": ripples, "details": details}

	if op in [&"maritime_salvage_wreck", &"maritime_escort_convoy", &"shipyard_advance_or_launch"]:
		if not bool(res.get("ok", false)):
			return {"ripples": ripples, "details": details}
		_append_deed_history(session, {
			"tick": tick,
			"slot": slot,
			"settlement_id": sid,
			"deed_kind": String(op),
			"source": "causal_ripple",
		})
		details["codex"] = _discover_codex_for_topic(
			session,
			slot,
			["shipyard", "maritime", "sea", "waypost"],
			WorldCodexModel.CHAPTER_ALMANAC,
			WorldCodexModel.CHAPTER_LANDMARKS,
			String(op)
		)
		ripples.append("maritime_deed_recorded")
		return {"ripples": ripples, "details": details}

	return {"ripples": ripples, "details": details}


# ==============================================================================
# Loop 6: Life Events, HardshipImprint & Ironman Permadeath Succession
# ==============================================================================

static func on_life_event(
	session: Object,
	slot: int,
	kind: String,
	ctx: Dictionary = {}
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null or not _is_valid_slot(slot):
		return {"ripples": ripples, "details": details}

	var norm_kind := kind.strip_edges().to_lower()
	if norm_kind == "":
		return {"ripples": ripples, "details": details}

	var sid := int(ctx.get("settlement_id", _slot_settlement(session, slot)))
	var tick := _current_tick(session)
	var cur_yr := _current_year(session)
	var wseed := _world_seed(session)
	var is_fatal := bool(ctx.get("fatal", false))

	# 6A. Evaluate & persist bounded HardshipImprint for slot
	var rec: Dictionary = {}
	if session.has_method(&"record_life_hardship"):
		var raw_rec: Variant = session.call(&"record_life_hardship", slot, norm_kind, ctx)
		if raw_rec is Dictionary:
			rec = (raw_rec as Dictionary).duplicate(true)

	var enabled := bool(rec.get("enabled", true))
	var existing_imprint: Dictionary = rec.get("imprint", {}) if rec.get("imprint") is Dictionary else {}
	var existing_matched: Array = existing_imprint.get("matched_hardships", []) if existing_imprint.get("matched_hardships") is Array else []

	if enabled and existing_matched.is_empty():
		var life_events: Array = (rec.get("life_events", []) as Array).duplicate(true) if rec.get("life_events") is Array else []
		if life_events.is_empty():
			life_events.append({
				"kind": norm_kind,
				"source_kind": norm_kind,
				"place": sid,
				"tick": tick,
				"year": cur_yr,
				"severity": clampf(float(ctx.get("severity", 1.0)), 0.1, 3.0),
			})
		var eval_events: Array = []
		for le_v: Variant in life_events:
			if not (le_v is Dictionary):
				continue
			var le: Dictionary = le_v as Dictionary
			var src_k := String(le.get("source_kind", le.get("kind", norm_kind))).strip_edges().to_lower()
			var tok := String(HARDSHIP_EVENT_TOKEN_MAP.get(src_k, src_k))
			eval_events.append({
				"year": int(le.get("year", cur_yr)),
				"place": int(le.get("place", sid)),
				"event_kind": tok,
				"kind_token": tok,
			})
		var ch: Object = _get_obj(session, &"chronicle")
		if ch != null:
			for cev: Variant in HardshipImprint.events_from_chronicle(ch):
				eval_events.append(cev)
		var person := {
			"id": _slot_person_id(session, slot),
			"birth_year": maxi(1, cur_yr - 8),
			"residence": sid,
			"settlement_id": sid,
			"traits": {},
		}
		var evaluated := HardshipImprint.evaluate(wseed, person, eval_events)
		var barks: Array = []
		var bark_s := String(evaluated.get("bark", "")).strip_edges()
		if bark_s != "":
			barks.append(bark_s)
		rec["slot"] = slot
		rec["enabled"] = true
		rec["life_events"] = life_events
		rec["imprint"] = evaluated
		rec["trait_deltas"] = (evaluated.get("trait_deltas", {}) as Dictionary).duplicate(true)
		rec["barks"] = barks
		rec["last_kind"] = norm_kind
		rec["last_tick"] = tick
		_store_hardship_record(session, slot, rec)

	details["hardship"] = rec
	ripples.append("life_hardship_imprinted")

	# 6B. Telemetry defeat/life-event record
	var tel: Object = _get_obj(session, &"telemetry")
	if tel != null and tel.has_method(&"record_defeat"):
		tel.call(&"record_defeat", slot, tick * 60, norm_kind, is_fatal)
		details["telemetry_defeat_logged"] = true

	# 6C. Append deed_history
	var imp_d: Dictionary = rec.get("imprint", {}) if rec.get("imprint") is Dictionary else {}
	_append_deed_history(session, {
		"tick": tick,
		"slot": slot,
		"settlement_id": sid,
		"deed_kind": "life_event_" + norm_kind,
		"source": "causal_ripple",
		"kind": norm_kind,
		"fatal": is_fatal,
		"primary_imprint": String(imp_d.get("primary_imprint", "")),
	})

	# 6D. Ironman fatal permadeath -> heir succession + AutosaveManager close-out
	var gs: Object = _get_obj(session, &"game_session")
	var is_ironman := (gs != null and bool(gs.get("ironman")))
	if is_ironman and is_fatal and (norm_kind == "defeat" or norm_kind == "drowned"):
		var liv: Object = _get_obj(session, &"livelihoods")
		if liv != null:
			var fam: Object = _get_obj(liv, &"family")
			if fam != null and fam.has_method(&"state_of") and fam.has_method(&"execute_heir_succession"):
				var fst_v: Variant = fam.call(&"state_of", slot)
				if fst_v is Dictionary and not ((fst_v as Dictionary).get("children", []) as Array).is_empty():
					var cur_day := int(liv.get("current_day")) if liv.get("current_day") != null else 0
					var hs_obj: Variant = liv.get("homesteads")
					var succ_v: Variant = fam.call(&"execute_heir_succession", slot, "permadeath", cur_day, hs_obj)
					if succ_v is Dictionary and bool((succ_v as Dictionary).get("ok", false)):
						details["ironman_heir_succession"] = succ_v
						var succ_rip := on_heir_succession(session, slot, {"cause": "permadeath", "fatal": true}, succ_v as Dictionary)
						details["heir_succession_ripple"] = succ_rip
						ripples.append("ironman_heir_succeeded")

		var am: Object = _get_obj(session, &"autosave_manager")
		if am == null and gs != null:
			am = _get_obj(gs, &"autosave_manager")
		if am != null and am.has_method(&"on_player_death_ironman"):
			var wid := String(gs.get("world_id")).strip_edges() if gs.get("world_id") != null else ""
			if wid == "":
				wid = "valley_world"
			var close_res: Variant = am.call(&"on_player_death_ironman", wid, true, norm_kind)
			details["ironman_closed"] = close_res
			ripples.append("ironman_permadeath_closed")

	return {"ripples": ripples, "details": details}


# ==============================================================================
# Loop 7: Stealth / Pickpocket / Heist Caught -> TrialSim Crime
# ==============================================================================

static func on_stealth_caught(
	session: Object,
	slot: int,
	op: StringName,
	args: Dictionary,
	res: Dictionary
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null or not _is_valid_slot(slot):
		return {"ripples": ripples, "details": details}

	var caught := bool(res.get("caught", false))
	var alarm := bool(res.get("alarm", false)) or bool(res.get("alarmed", false))
	var detected := bool(res.get("detected", false))
	var guard_state := String(res.get("guard_state", "")).strip_edges().to_lower()
	if guard_state == "alarmed":
		alarm = true
	var noise_v: Variant = res.get("noise", null)
	if noise_v is Dictionary:
		var nd: Dictionary = noise_v as Dictionary
		if bool(nd.get("alarmed", false)) or int(nd.get("alarmed_count", 0)) > 0:
			alarm = true
		elif nd.get("alarmed_guards") is Array and not (nd["alarmed_guards"] as Array).is_empty():
			alarm = true

	if not (caught or alarm or detected):
		return {"ripples": ripples, "details": details}

	var sid := _slot_settlement(session, slot)
	var tick := _current_tick(session)
	var is_pickpocket := (op == &"stealth_pickpocket" or op == &"pickpocket")
	var deed_kind := "Pickpocket" if is_pickpocket else "Theft"  # l10n: ok (kinds of deeds, as the Chronicle files them)

	var bounty_delta := 45 if is_pickpocket else 65
	var witness_ids: Array = []
	if res.get("crime") is Dictionary:
		var cd: Dictionary = res["crime"] as Dictionary
		bounty_delta = maxi(20, int(cd.get("bounty_delta", cd.get("fine_cp", bounty_delta))))
		if cd.get("witness_ids") is Array:
			witness_ids = (cd["witness_ids"] as Array).duplicate()
	if witness_ids.is_empty():
		var npc_id := int(args.get("npc_id", 0))
		witness_ids = [npc_id if npc_id > 0 else (9400 + slot)]

	var cr := _record_trial_crime(session, slot, {
		"deed_kind": deed_kind,
		"subtype": String(op),
		"bounty_delta": bounty_delta,
		"confidence": 235,
		"hops": 0,
		"traced": true,
		"witness_ids": witness_ids,
		"tick": tick,
	})
	details["crime"] = cr
	_append_deed_history(session, {
		"tick": tick,
		"slot": slot,
		"settlement_id": sid,
		"deed_kind": "stealth_caught_" + String(op),
		"source": "causal_ripple",
		"caught": caught,
		"alarm": alarm,
		"detected": detected,
		"bounty_delta": bounty_delta,
	})

	var notice_pushed := _push_notice_event(session, slot, "CrimeCommitted", {
		"settlement_id": sid,
		"tick": tick,
		"importance": 0.84,
		"player_caused": true,
		"toast_when_override": true,
		"text": ScreenWords.w("valley.causal_ripples.you_were_seen_the_watch_knows", {"is_pickpocket": ScreenWords.w("valley.causal_ripples.picking_a_pocket") if is_pickpocket else "stealing", "money": VoiceWords.money(bounty_delta)}),
	})
	if not notice_pushed:
		notice_pushed = _push_notice_deed(session, slot, deed_kind, {
			"settlement_id": sid,
			"tick": tick,
			"importance": 0.84,
			"player_caused": true,
			"toast_when_override": true,
			"text": ScreenWords.w("valley.causal_ripples.you_were_seen_the_watch_knows", {"is_pickpocket": ScreenWords.w("valley.causal_ripples.picking_a_pocket") if is_pickpocket else "stealing", "money": VoiceWords.money(bounty_delta)}),
		})
	details["notice_pushed"] = notice_pushed
	ripples.append("stealth_caught_crime_recorded")
	return {"ripples": ripples, "details": details}


# ==============================================================================
# Loop 8: Daily World Sync (Astronomy Couplings + Maritime Weather Sync)
# ==============================================================================

static func on_day_world_sync(
	session: Object,
	days: int,
	weather: String = ""
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null:
		return {"ripples": ripples, "details": details}

	var n_days := maxi(1, days)
	var tick := _current_tick(session)
	var sid := int(session.get("active_settlement_id")) if session.get("active_settlement_id") != null else 1
	var eff_weather := weather.strip_edges().to_lower()
	if eff_weather == "":
		eff_weather = _current_weather(session)

	# 8A. Astronomy coupling into StealthSim, LairSim, BossEncounterSim, ReligionMythsSim & Omen notices
	var astro: Object = _get_obj(session, &"astronomy_sim")
	if astro != null:
		var astro_tick := tick
		if astro.get("current_tick") != null:
			astro_tick = maxi(tick, int(astro.get("current_tick")))
		if astro.has_method(&"set_time"):
			astro.call(&"set_time", astro_tick, eff_weather)

		var coupled: Array[String] = []
		var stealth_obj: Object = _get_obj(session, &"stealth_sim")
		if stealth_obj == null:
			var gsim: Object = _get_obj(session, &"gather_sim")
			if gsim != null:
				stealth_obj = _get_obj(gsim, &"stealth")
		if stealth_obj != null and astro.has_method(&"apply_to_stealth_sim"):
			details["astronomy_stealth"] = astro.call(&"apply_to_stealth_sim", stealth_obj, astro_tick, eff_weather)
			coupled.append("stealth")

		var lair_obj: Object = _get_obj(session, &"lair_sim")
		if lair_obj != null and astro.has_method(&"apply_to_lair_sim"):
			details["astronomy_lair"] = astro.call(&"apply_to_lair_sim", lair_obj, 1.2, 1.25, astro_tick)
			coupled.append("lair")

		var boss_obj: Object = _get_obj(session, &"boss_sim")
		if boss_obj != null and astro.has_method(&"apply_to_boss_sim"):
			details["astronomy_boss"] = astro.call(&"apply_to_boss_sim", boss_obj, astro_tick)
			coupled.append("boss")

		var rel_obj: Object = _get_obj(session, &"religion_sim")
		if rel_obj == null:
			var pm14: Object = _get_obj(session, &"post_m14")
			if pm14 != null:
				rel_obj = _get_obj(pm14, &"religion")
		if rel_obj != null and astro.has_method(&"apply_to_religion_sim"):
			details["astronomy_religion"] = astro.call(&"apply_to_religion_sim", rel_obj, astro_tick)
			coupled.append("religion")

		var nf: Object = _get_obj(session, &"notice_feed")
		if nf != null and astro.get("notice_feed") == null and astro.has_method(&"attach_notice_feed"):
			astro.call(&"attach_notice_feed", nf)
		if astro.has_method(&"emit_omen_notices"):
			var omen_res: Variant = astro.call(&"emit_omen_notices", sid, [], astro_tick)
			details["astronomy_omens"] = omen_res
			if omen_res is Dictionary and int((omen_res as Dictionary).get("count", 0)) > 0:
				ripples.append("astronomy_omens_emitted")

		details["astronomy_coupled"] = coupled
		details["days"] = n_days
		ripples.append("astronomy_world_synced")

	# 8B. Maritime weather sync from WeatherClimateSim
	var mar: Object = _get_obj(session, &"maritime_sim")
	var wsim: Object = _get_obj(session, &"weather_sim")
	if mar != null and wsim != null and mar.has_method(&"sync_weather_from_climate"):
		details["maritime_weather"] = mar.call(&"sync_weather_from_climate", wsim)
		ripples.append("maritime_weather_synced")

	return {"ripples": ripples, "details": details}


# ==============================================================================
# Loop 9: Heir Succession (Property Deeds, Heirlooms, Childhood HardshipImprint)
# ==============================================================================

static func on_heir_succession(
	session: Object,
	slot: int,
	args: Dictionary,
	res: Dictionary
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null or not _is_valid_slot(slot) or not bool(res.get("ok", false)):
		return {"ripples": ripples, "details": details}

	var heir_pid := int(res.get("heir_person_id", 0))
	var heir_name := String(res.get("heir_full_name", ScreenWords.w("valley.causal_ripples.heir")))
	var generation := int(res.get("generation", 2))
	var cause := String(res.get("cause", args.get("cause", "retirement")))
	var sid := _slot_settlement(session, slot)
	var tick := _current_tick(session)
	var cur_yr := _current_year(session)
	var wseed := _world_seed(session)

	# 9A. Transfer probated/willed properties via PropertyDeeds.claim_inheritance
	var claimed_buildings: Array[int] = []
	var retained_buildings: Array[int] = []
	var prog: Object = _get_obj(session, &"progression")
	var liv: Object = _get_obj(session, &"livelihoods")
	var fam: Object = _get_obj(liv, &"family") if liv != null else null

	if prog != null:
		var pd: Object = _get_obj(prog, &"property_deeds")
		if pd != null:
			if prog.has_method(&"has_slot") and not bool(prog.call(&"has_slot", slot)) and prog.has_method(&"on_join_slot"):
				prog.call(&"on_join_slot", slot, heir_pid if heir_pid > 0 else _slot_person_id(session, slot), tick)
			_reconcile_purse(session, slot)
			var candidates: Array[int] = []
			if args.has("building_id") and int(args["building_id"]) > 0:
				candidates.append(int(args["building_id"]))
			var props_v: Variant = pd.get("properties")
			if props_v is Dictionary:
				var bids := (props_v as Dictionary).keys()
				bids.sort()
				for bid_v: Variant in bids:
					var bid := int(bid_v)
					var prop: Dictionary = (props_v as Dictionary)[bid_v]
					var owner_sl := int(prop.get("owner_slot", -1))
					if owner_sl == slot:
						retained_buildings.append(bid)
						if fam != null and fam.has_method(&"add_deed"):
							fam.call(&"add_deed", slot, "deed_%d" % bid)
					elif owner_sl < 0 and bool(prop.get("probate_open", false)) and not bool(prop.get("npc_alive", true)) and int(prop.get("will_heir_slot", -1)) == slot:
						if not (bid in candidates):
							candidates.append(bid)
			var tax_rate := clampf(float(args.get("inheritance_tax_rate", 0.10)), 0.0, 0.50)
			if pd.has_method(&"claim_inheritance"):
				for bid: int in candidates:
					var cl_v: Variant = pd.call(&"claim_inheritance", slot, bid, tax_rate, true, tick)
					if cl_v is Dictionary and bool((cl_v as Dictionary).get("ok", false)):
						claimed_buildings.append(bid)
						if fam != null and fam.has_method(&"add_deed"):
							fam.call(&"add_deed", slot, "deed_%d" % bid)
			_reconcile_purse(session, slot)

	details["claimed_buildings"] = claimed_buildings
	details["retained_buildings"] = retained_buildings

	# 9B. Transfer ItemLedger items & heirlooms to heir_person_id
	var transferred_heirlooms: Array[int] = []
	var led := _ensure_item_ledger_slot(session, slot)
	if led != null and led.is_slot_active(slot):
		var st: Dictionary = led.slot_state(slot)
		if heir_pid > 0:
			st["person_id"] = heir_pid
		if heir_name != "":
			st["name"] = heir_name
		var sname := _settlement_name(session, sid)
		for it: ItemModel in led.list_items(slot):
			if heir_pid > 0:
				it.holder_id = heir_pid
				it.owner_of_record = heir_pid
			if it.promoted or not it.quirks.is_empty() or it.custom_name != "":
				it.record_event(
					"traded",
					tick,
					cur_yr,
					heir_pid if heir_pid > 0 else _slot_person_id(session, slot),
					heir_name,
					sname,
					ScreenWords.w("valley.causal_ripples.passed_by_succession_to", {"heir_name": heir_name, "generation": generation})
				)
				_register_family_heirloom(session, slot, it)
				transferred_heirlooms.append(it.item_id)
	details["transferred_heirlooms"] = transferred_heirlooms

	# 9C. Evaluate heir childhood HardshipImprint from Chronicle get_poi_events()
	var ch: Object = _get_obj(session, &"chronicle")
	var chron_events: Array = HardshipImprint.events_from_chronicle(ch) if ch != null else []
	var heir_birth_yr := int(args.get("birth_year", maxi(1, cur_yr - 14)))
	var heir_person := {
		"id": heir_pid if heir_pid > 0 else _slot_person_id(session, slot),
		"birth_year": heir_birth_yr,
		"residence": sid,
		"settlement_id": sid,
		"traits": {},
	}
	var heir_imprint := HardshipImprint.evaluate(wseed, heir_person, chron_events)
	var existing_rec := _read_hardship_record(session, slot)
	existing_rec["slot"] = slot
	existing_rec["heir_imprint"] = heir_imprint
	existing_rec["heir_generation"] = generation
	existing_rec["heir_person_id"] = heir_pid
	_store_hardship_record(session, slot, existing_rec)
	details["heir_hardship_imprint"] = heir_imprint

	# 9D. Append deed_history + NoticeFeed Succession (& Inheritance if buildings claimed)
	_append_deed_history(session, {
		"tick": tick,
		"slot": slot,
		"settlement_id": sid,
		"deed_kind": "heir_succession",
		"source": "causal_ripple",
		"generation": generation,
		"heir_person_id": heir_pid,
		"heir_full_name": heir_name,
		"cause": cause,
		"claimed_buildings": claimed_buildings,
		"transferred_heirlooms": transferred_heirlooms,
	})
	var notice_ok := _push_notice_event(session, slot, "Succession", {  # l10n: ok (kinds of deeds, as the Chronicle files them)
		"settlement_id": sid,
		"tick": tick,
		"importance": 0.90,
		"player_caused": true,
		"text": ScreenWords.w("valley.causal_ripples.the_family_line_passes_to", {"heir_name": heir_name, "generation": generation}),
	})
	if not claimed_buildings.is_empty():
		_push_notice_event(session, slot, ScreenWords.w("valley.causal_ripples.inheritance"), {
			"settlement_id": sid,
			"tick": tick,
			"importance": 0.72,
			"player_caused": true,
			"text": ScreenWords.w("valley.causal_ripples.claimed_the_deeds_to", {"heir_name": heir_name, "count": VoiceWords.count(claimed_buildings.size(), ScreenWords.w("valley.causal_ripples.inherited_building"))}),
		})
	details["notice_pushed"] = notice_ok
	ripples.append("heir_succession_completed")
	return {"ripples": ripples, "details": details}


# ==============================================================================
# Loop 10: M12 Domain Hub Actions -> One-Purse Sync, Market Pulse, Standing & Surfacing
# ==============================================================================

static func on_m12_hub_action(
	session: Object,
	slot: int,
	op: StringName,
	args: Dictionary,
	res: Dictionary
) -> Dictionary:
	var ripples: Array[String] = []
	var details: Dictionary = {}
	if session == null or not _is_valid_slot(slot) or not (res is Dictionary):
		return {"ripples": ripples, "details": details}

	var inner: Dictionary = res["result"] as Dictionary if res.get("result") is Dictionary else {}
	var is_ok := bool(res.get("ok", inner.get("ok", false)))
	if not is_ok:
		return {"ripples": ripples, "details": details}

	var meta: Dictionary = M12_HUB_OP_META.get(op, {}) as Dictionary
	var hub_name := String(meta.get("hub", String(op)))
	var sub_key := String(meta.get("sub_key", "subsystem"))
	var subsystem := String(args.get(sub_key, res.get(sub_key, ""))).strip_edges().to_lower()
	var action_name := String(args.get("action", res.get("op", inner.get("op", "")))).strip_edges().to_lower()
	var sid := _slot_settlement(session, slot)
	var tick := _current_tick(session)

	details["hub"] = hub_name
	details["subsystem"] = subsystem
	details["action"] = action_name

	# 10A. Unified One-Purse Sync (ValleyPurse + ValleySurfaces; clamps >= 0; zero double-count)
	var delta_cp := int(res.get("hub_coin_delta_cp", inner.get("hub_coin_delta_cp", 0)))  # theme-lint: ok (canonical currency delta key)
	var ledger_synced_cp := int(res.get("hub_ledger_coin_delta_cp", inner.get("hub_ledger_coin_delta_cp", 0)))  # theme-lint: ok (canonical currency delta key)
	if delta_cp != 0:
		if ledger_synced_cp != 0:
			_reconcile_purse(session, slot)
		var residual_cp := delta_cp - ledger_synced_cp
		if residual_cp != 0:
			var surf_p: Object = _get_obj(session, &"surfaces")
			var safe_delta := residual_cp
			if safe_delta < 0 and surf_p != null and surf_p.has_method(&"coin_of"):
				var avail_cp := int(surf_p.call(&"coin_of", slot))
				if avail_cp >= 0:
					safe_delta = maxi(-avail_cp, safe_delta)
			_credit_coin(session, slot, safe_delta)
		_reconcile_purse(session, slot)
		details["purse_delta_cp"] = delta_cp
		ripples.append("m12_purse_synced")

	# 10B. Settlement Market Supply Pulse (ValleySurfaces.market.stock)
	if M12_MARKET_GOOD_MAP.has(subsystem):
		var good_sn: StringName = M12_MARKET_GOOD_MAP[subsystem] as StringName
		var pulse := _pulse_market_supply(session, good_sn, 1)
		if bool(pulse.get("ok", false)):
			details["market_good"] = String(good_sn)
			details["market_pulse"] = pulse
			ripples.append("m12_market_pulse")

	# 10C. Faction Standing & Underworld/Law Ripple (ProgressionWorld.faction_ledger + CompanionParty)
	var is_clandestine := subsystem in M12_CLANDESTINE_SUBSYSTEMS
	var canonical_deed := _m12_canonical_deed(hub_name, subsystem, is_clandestine)
	var mag := 0.40 if is_clandestine else 0.25
	var fac_res := _apply_m12_faction_deed(session, slot, sid, tick, canonical_deed, mag, {
		"note": "m12_%s_%s" % [hub_name, subsystem],
		"hub": hub_name,
		"subsystem": subsystem,
		"action": action_name,
	})
	details["clandestine"] = is_clandestine
	details["canonical_deed"] = canonical_deed
	details["faction_deed"] = fac_res
	if bool(fac_res.get("ok", false)):
		ripples.append("m12_faction_ripple")

	var comp_res := _apply_companion_deed(session, slot, canonical_deed, mag, {
		"settlement_id": sid,
		"hub": hub_name,
		"subsystem": subsystem,
		"action": action_name,
	})
	details["companion"] = comp_res
	if is_clandestine:
		ripples.append("m12_underworld_heat")

	# 10D. World Surfacing: deed_history + NoticeFeed + lazy-safe WorldCodexModel + G-40 Telemetry
	_append_deed_history(session, {
		"kind": "m12_hub_action",
		"deed_kind": "m12_%s_%s" % [hub_name, subsystem],
		"source": "causal_ripple",
		"hub": hub_name,
		"subsystem": subsystem,
		"action": action_name,
		"slot": slot,
		"settlement_id": sid,
		"tick": tick,
		"coin_delta_cp": delta_cp,  # theme-lint: ok (canonical currency delta key)
	})

	var notice_ok := _push_m12_notice(session, slot, sid, tick, hub_name, subsystem, action_name, is_clandestine)
	details["notice_pushed"] = notice_ok

	if _get_obj(session, &"codex") != null:
		var ch_pair := _m12_codex_chapters(hub_name)
		var codex_res := _discover_codex_for_topic(
			session,
			slot,
			[subsystem, hub_name, action_name],
			String(ch_pair[0]),
			String(ch_pair[1]),
			"m12_%s" % hub_name
		)
		details["codex"] = codex_res
		if bool(codex_res.get("ok", false)):
			ripples.append("m12_codex_discovered")

	_record_telemetry_consequence(session, slot, String(op), "%s:%s" % [hub_name, subsystem])
	ripples.append("m12_world_surfaced")
	return {"ripples": ripples, "details": details}


# ==============================================================================
# Shared Internal Helpers (Pure Static, Strictly Per-Slot, Zero Singletons)
# ==============================================================================

static func _is_valid_slot(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return slot >= 0 and slot <= MAX_SLOT


static func _unwrap_result(res: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if res.get("result") is Dictionary and not res.has("docket") and not res.has("winner_id"):
		var inner: Dictionary = res["result"] as Dictionary
		if not inner.is_empty():
			return inner
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _unwrap_result:1611")
	return res


static func _merge_outcome(ripples: Array[String], details: Dictionary, sub: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	for r_v: Variant in (sub.get("ripples", []) as Array):
		var rs := String(r_v)
		if rs != "" and not (rs in ripples):
			ripples.append(rs)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _merge_outcome:1619")
	var sub_d: Variant = sub.get("details", {})
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _merge_outcome:1620")
	if sub_d is Dictionary:
		for k: Variant in (sub_d as Dictionary).keys():
			details[k] = (sub_d as Dictionary)[k]


static func _get_obj(target: Object, prop: StringName) -> Object:
	var zzt := Time.get_ticks_usec()
	if target == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _get_obj:1628")
	var v: Variant = target.get(prop)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _get_obj:1629")
	if v is Object:
		return v as Object
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _get_obj:1631")
	return null


static func _world_seed(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return 1
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _world_seed:1637")
	var v: Variant = session.get(&"world_seed")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _world_seed:1638")
	if v is int:
		return int(v)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _world_seed:1640")
	return 1


static func _current_tick(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _current_tick:1646")
	if session.has_method(&"_current_chronicle_tick"):
		return int(session.call(&"_current_chronicle_tick"))
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _current_tick:1648")
	var ch: Object = _get_obj(session, &"chronicle")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _current_tick:1649")
	if ch != null and ch.has_method(&"get_tick"):
		return int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _current_tick:1651")
	return 0


static func _current_year(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var ch: Object = _get_obj(session, &"chronicle")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _current_year:1656")
	if ch != null and ch.has_method(&"get_year"):
		return int(ch.call(&"get_year"))
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _current_year:1658")
	return 100


static func _slot_settlement(session: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return 1
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _slot_settlement:1664")
	var locs: Variant = session.get(&"slot_locations")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _slot_settlement:1665")
	if locs is Dictionary and (locs as Dictionary).has(slot):
		var sid := int((locs as Dictionary)[slot])
		if sid > 0:
			return sid
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _slot_settlement:1669")
	var act: Variant = session.get(&"active_settlement_id")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _slot_settlement:1670")
	if act is int and int(act) > 0:
		return int(act)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _slot_settlement:1672")
	return 1


static func _settlement_name(session: Object, sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	if session != null and session.has_method(&"settlement_name"):
		return String(session.call(&"settlement_name", sid))
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _settlement_name:1678")
	return ScreenWords.w("valley.causal_ripples.settlement", {"sid": sid})


static func _slot_person_id(session: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var gs: Object = _get_obj(session, &"game_session")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _slot_person_id:1683")
	if gs != null:
		var sls: Object = _get_obj(gs, &"slots")
		if sls != null and sls.has_method(&"is_active") and bool(sls.call(&"is_active", slot)) and sls.has_method(&"person_of"):
			var pid := int(sls.call(&"person_of", slot))
			if pid > 0:
				return pid
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _slot_person_id:1689")
	return 1000 + slot


static func _current_weather(session: Object) -> String:
	var zzt := Time.get_ticks_usec()
	var wsim: Object = _get_obj(session, &"weather_sim")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _current_weather:1694")
	if wsim != null and wsim.get(&"weather_state") != null:
		var ws := String(wsim.get(&"weather_state")).strip_edges().to_lower()
		if ws != "":
			return ws
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _current_weather:1698")
	return "clear"


static func _reconcile_purse(session: Object, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var purse: Object = _get_obj(session, &"purse")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _reconcile_purse:1703")
	if purse != null and purse.has_method(&"reconcile"):
		purse.call(&"reconcile", slot)


static func _credit_coin(session: Object, slot: int, delta_cp: int) -> void:
	var zzt := Time.get_ticks_usec()
	if delta_cp == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _credit_coin:1710")
	var surf: Object = _get_obj(session, &"surfaces")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _credit_coin:1711")
	if surf != null and surf.has_method(&"has_player") and bool(surf.call(&"has_player", slot)) and surf.has_method(&"credit_coin"):
		surf.call(&"credit_coin", slot, delta_cp)


## Cloud DB: the name a slay of the boss pack (or a boss ending that slays) records on the weapon, "" otherwise.
static func _db_boss_victim(session: Object, site_id: String, action: String, arg: String) -> String:
	var zzt := Time.get_ticks_usec()
	var r: Variant = session.get(&"site_dungeon_roster") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _db_boss_victim:1718")
	if not (r is Dictionary):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _db_boss_victim:1720")
	var plan: Dictionary = ((r as Dictionary).get("plans_by_site_id", {}) as Dictionary).get(site_id, {})
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _db_boss_victim:1721")
	var near: Dictionary = ((r as Dictionary).get("near_by_site_id", {}) as Dictionary).get(site_id, {})
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _db_boss_victim:1722")
	if plan.is_empty():             # the barrow stands on no roster
		plan = DbBarrow.plan_in(session, site_id)
		near = DbBarrow.near_in(session)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _db_boss_victim:1725")
	return DbBossLive.victim_name(plan, near, action, arg) if not plan.is_empty() else ""


## The barrow's own name, for what is written on a weapon (cloud DB); a roster site keeps its id as before.
static func _db_place(session: Object, site_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var r: Variant = session.get(&"site_dungeon_roster") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _db_place:1731")
	var ros: Dictionary = r if r is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _db_place:1732")
	var plan: Dictionary = (ros.get("plans_by_site_id", {}) as Dictionary).get(site_id, {})
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _db_place:1733")
	var near: Dictionary = (ros.get("near_by_site_id", {}) as Dictionary).get(site_id, {})
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _db_place:1734")
	if plan.is_empty():             # the barrow stands on no roster
		plan = DbBarrow.plan_in(session, site_id)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _db_place:1736")
	return SiteDungeonStory.name(plan, near) if not plan.is_empty() else site_id


static func _append_deed_history(session: Object, entry: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _append_deed_history:1742")
	var dh: Variant = session.get(&"deed_history")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _append_deed_history:1743")
	if dh is Array:
		(dh as Array).append(entry)


static func _push_notice_event(session: Object, slot: int, event_kind: String, ctx: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var nf: Object = _get_obj(session, &"notice_feed")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_event:1749")
	if nf == null or not nf.has_method(&"entry_for_event") or not nf.has_method(&"push_event"):
		return false
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_event:1751")
	var spec: Variant = nf.call(&"entry_for_event", event_kind)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_event:1752")
	if not (spec is Dictionary) or (spec as Dictionary).is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_event:1754")
	if nf.has_method(&"has_slot") and not bool(nf.call(&"has_slot", slot)) and nf.has_method(&"register_slot"):
		nf.call(&"register_slot", slot)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_event:1756")
	nf.call(&"push_event", slot, event_kind, ctx)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_event:1757")
	return true


static func _push_notice_deed(session: Object, slot: int, deed_kind: String, ctx: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var nf: Object = _get_obj(session, &"notice_feed")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_deed:1762")
	if nf == null or not nf.has_method(&"entry_for_deed") or not nf.has_method(&"push_deed"):
		return false
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_deed:1764")
	var spec: Variant = nf.call(&"entry_for_deed", deed_kind)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_deed:1765")
	if not (spec is Dictionary) or (spec as Dictionary).is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_deed:1767")
	if nf.has_method(&"has_slot") and not bool(nf.call(&"has_slot", slot)) and nf.has_method(&"register_slot"):
		nf.call(&"register_slot", slot)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_deed:1769")
	nf.call(&"push_deed", slot, deed_kind, ctx)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _push_notice_deed:1770")
	return true


static func _ensure_livelihoods_slot(session: Object, slot: int) -> Object:
	var zzt := Time.get_ticks_usec()
	var liv: Object = _get_obj(session, &"livelihoods")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_livelihoods_slot:1775")
	if liv == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_livelihoods_slot:1777")
	if liv.has_method(&"has_slot") and not bool(liv.call(&"has_slot", slot)) and liv.has_method(&"on_join_slot"):
		liv.call(&"on_join_slot", slot, _slot_person_id(session, slot), _current_tick(session))
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_livelihoods_slot:1779")
	return liv


static func _ensure_item_ledger_slot(session: Object, slot: int) -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	var m9: Object = _get_obj(session, &"m9_world")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_item_ledger_slot:1784")
	if m9 == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_item_ledger_slot:1786")
	var led_v: Variant = m9.get(&"item_ledger")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_item_ledger_slot:1787")
	if not (led_v is ItemLedger):
		return null
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_item_ledger_slot:1789")
	var led := led_v as ItemLedger
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_item_ledger_slot:1790")
	led.current_tick = _current_tick(session)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_item_ledger_slot:1791")
	led.current_year = _current_year(session)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_item_ledger_slot:1792")
	if not led.is_slot_active(slot):
		led.on_join_slot(slot, _slot_person_id(session, slot), led.current_tick)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _ensure_item_ledger_slot:1794")
	return led


static func _record_trial_crime(session: Object, slot: int, spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {"ok": false, "error": "no_session"}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1800")
	if session.has_method(&"ensure_hub_models"):
		session.call(&"ensure_hub_models", slot)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1802")
	var cc: Object = _get_obj(session, &"hub_cc")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1803")
	if cc == null:
		return {"ok": false, "error": "hub_cc_unavailable"}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1805")
	var trials: Object = _get_obj(cc, &"trials")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1806")
	if trials == null or not trials.has_method(&"record_crime"):
		return {"ok": false, "error": "trials_unavailable"}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1808")
	var clean_spec := spec.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1809")
	if not clean_spec.has("faction_id") or String(clean_spec["faction_id"]).strip_edges() == "":
		clean_spec["faction_id"] = "crown_watch"  # theme-lint: ok (canonical TrialSim default jurisdiction)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1811")
	if not clean_spec.has("tick"):
		clean_spec["tick"] = _current_tick(session)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1813")
	var out: Variant = trials.call(&"record_crime", slot, clean_spec)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1814")
	if out is Dictionary:
		return out as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_trial_crime:1816")
	return {"ok": false, "error": "invalid_crime_result"}


static func _apply_companion_deed(
	session: Object,
	slot: int,
	semantic_kind: String,
	magnitude: float,
	ctx: Dictionary = {}
) -> Dictionary:
	var prog: Object = _get_obj(session, &"progression")
	if prog == null:
		return {"ok": false, "skipped": true}
	var cp: Object = _get_obj(prog, &"companion_party")
	if cp == null or not cp.has_method(&"apply_deed"):
		return {"ok": false, "skipped": true}
	if cp.has_method(&"has_slot") and not bool(cp.call(&"has_slot", slot)):
		if prog.has_method(&"on_join_slot"):
			prog.call(&"on_join_slot", slot, _slot_person_id(session, slot), _current_tick(session))
		elif cp.has_method(&"register_slot"):
			cp.call(&"register_slot", slot)
	var effective_kind := semantic_kind
	if cp.has_method(&"resolve_canonical_deed"):
		var resolved := String(cp.call(&"resolve_canonical_deed", semantic_kind))
		if resolved == "":
			effective_kind = String(COMPANION_DEED_FALLBACK.get(semantic_kind, "civic_service"))
	var full_ctx := ctx.duplicate(true)
	full_ctx["note"] = semantic_kind
	var res: Variant = cp.call(&"apply_deed", slot, effective_kind, magnitude, full_ctx)
	if res is Dictionary:
		return res as Dictionary
	return {"ok": false}


static func _apply_exile_faction_penalty(session: Object, slot: int, sid: int, jurisdiction: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prog: Object = _get_obj(session, &"progression")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1852")
	if prog == null:
		return {"ok": false, "skipped": true}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1854")
	var fl: Object = _get_obj(prog, &"faction_ledger")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1855")
	if fl == null or not fl.has_method(&"record_deed"):
		return {"ok": false, "skipped": true}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1857")
	if fl.has_method(&"has_slot") and not bool(fl.call(&"has_slot", slot)):
		return {"ok": false, "skipped": true}

	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1860")
	var target_fid := _pick_target_faction_id(fl, sid)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1861")
	if target_fid == "":
		return {"ok": false, "skipped": true}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1863")
	var setl_arg := sid
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1864")
	var setls_v: Variant = fl.get(&"settlements")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1865")
	if not (setls_v is Dictionary) or not (setls_v as Dictionary).has(sid):
		setl_arg = 0
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1867")
	var out: Variant = fl.call(&"record_deed", slot, target_fid, "betray_ally", setl_arg, 1.5, {
		"note": "exiled_outlaw",
		"jurisdiction": jurisdiction,
	})
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1871")
	if out is Dictionary:
		return out as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _apply_exile_faction_penalty:1873")
	return {"ok": false}


static func _promote_slot_to_elder(session: Object, slot: int, sid: int, tick: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prog: Object = _get_obj(session, &"progression")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1878")
	if prog == null:
		return {"ok": false, "error": "progression_unavailable"}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1880")
	var fl: Object = _get_obj(prog, &"faction_ledger")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1881")
	if fl == null:
		return {"ok": false, "error": "faction_ledger_unavailable"}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1883")
	if fl.has_method(&"has_slot") and not bool(fl.call(&"has_slot", slot)):
		if prog.has_method(&"on_join_slot"):
			prog.call(&"on_join_slot", slot, _slot_person_id(session, slot), tick)
		elif fl.has_method(&"register_slot"):
			fl.call(&"register_slot", slot)

	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1889")
	var target_fid := _pick_target_faction_id(fl, sid)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1890")
	if target_fid == "":
		return {"ok": false, "error": "no_faction_available"}

	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1893")
	var slots_map: Variant = fl.get(&"_slots")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1894")
	var facs_map: Variant = fl.get(&"factions")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1895")
	if not (slots_map is Dictionary) or not (slots_map as Dictionary).has(slot):
		return {"ok": false, "error": "slot_not_in_faction_ledger"}

	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1898")
	var sdata: Dictionary = (slots_map as Dictionary)[slot]
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1899")
	var fdict: Dictionary = sdata.get("factions", {})
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1900")
	if not fdict.has(target_fid):
		return {"ok": false, "error": "faction_rep_missing"}

	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1903")
	var frep: Dictionary = fdict[target_fid]
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1904")
	var fac: Dictionary = (facs_map as Dictionary).get(target_fid, {}) if facs_map is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1905")
	var max_inf := int(fac.get("max_infamy_for_rank", 350))
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1906")
	if int(frep.get("standing", 0)) < 650:
		frep["standing"] = 650
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1908")
	if int(frep.get("trust", 0)) < 380:
		frep["trust"] = 380
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1910")
	if int(frep.get("positive_deeds", 0)) < 6:
		frep["positive_deeds"] = 6
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1912")
	if bool(fac.get("lawful", true)) and int(frep.get("infamy", 0)) > max_inf:
		frep["infamy"] = max_inf

	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1915")
	var last_promo: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1916")
	var guard_iters := 0
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1917")
	while int(frep.get("rank_index", 0)) < 4 and guard_iters < 8:
		guard_iters += 1
		if not fl.has_method(&"promote_rank"):
			break
		var pr: Variant = fl.call(&"promote_rank", slot, target_fid, false, tick)
		if pr is Dictionary and bool((pr as Dictionary).get("ok", false)):
			last_promo = pr as Dictionary
		else:
			break

	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _promote_slot_to_elder:1927")
	return {
		"ok": int(frep.get("rank_index", 0)) >= 4,
		"faction_id": target_fid,
		"rank_index": int(frep.get("rank_index", 0)),
		"rank_id": String(frep.get("rank_id", "")),
		"last_promote": last_promo,
	}


static func _pick_target_faction_id(fl: Object, sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var setls_v: Variant = fl.get(&"settlements")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pick_target_faction_id:1938")
	var facs_v: Variant = fl.get(&"factions")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pick_target_faction_id:1939")
	if not (facs_v is Dictionary) or (facs_v as Dictionary).is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pick_target_faction_id:1941")
	var facs: Dictionary = facs_v as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pick_target_faction_id:1942")
	if setls_v is Dictionary and (setls_v as Dictionary).has(sid):
		var ctrl := String(((setls_v as Dictionary)[sid] as Dictionary).get("controlling_faction", ""))
		if ctrl != "" and facs.has(ctrl):
			return ctrl
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pick_target_faction_id:1946")
	var fkeys := facs.keys()
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pick_target_faction_id:1947")
	fkeys.sort()
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pick_target_faction_id:1948")
	for fk_v: Variant in fkeys:
		var fk := String(fk_v)
		if fk.begins_with("chron_realm_"):
			return fk
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pick_target_faction_id:1952")
	return String(fkeys[0])


static func _valid_loot_biome(session: Object, data: CraftingData) -> String:
	var zzt := Time.get_ticks_usec()
	if session != null and session.has_method(&"active_hamlet_biome"):
		var raw_b := String(session.call(&"active_hamlet_biome")).strip_edges().to_lower()
		if data.biome_profiles.has(raw_b):
			return raw_b
		if raw_b.find("meadow") >= 0 and data.biome_profiles.has("meadow"):
			return "meadow"
		if raw_b.find("forest") >= 0 and data.biome_profiles.has("forest"):
			return "forest"
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _valid_loot_biome:1964")
	var bkeys := data.biome_profiles.keys()
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _valid_loot_biome:1965")
	bkeys.sort()
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _valid_loot_biome:1966")
	return String(bkeys[0]) if not bkeys.is_empty() else "meadow"


static func _map_gather_good(op: StringName, item_id: String) -> StringName:
	var zzt := Time.get_ticks_usec()
	if GATHER_GOOD_MAP.has(item_id):
		return GATHER_GOOD_MAP[item_id] as StringName
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _map_gather_good:1972")
	if op == &"gather_hunt":
		return &"meat_fish"
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _map_gather_good:1974")
	if op == &"gather_mine":
		return &"stone"
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _map_gather_good:1976")
	return &"grain"


static func _on_legendary_item_promoted(
	session: Object,
	slot: int,
	it: ItemModel,
	source_op: String,
	fallback_name: String = ""
) -> Dictionary:
	var sid := _slot_settlement(session, slot)
	var tick := _current_tick(session)
	var item_name := fallback_name
	var item_id := 0
	var value_cp := 180
	if it != null:
		item_id = it.item_id
		if it.custom_name != "":
			item_name = it.custom_name
		elif it.display_name != "":
			item_name = it.display_name
		value_cp = _item_value_cp(it)
	if item_name == "":
		item_name = ScreenWords.w("valley.causal_ripples.renowned_work")

	var notice_ctx := {
		"settlement_id": sid,
		"tick": tick,
		"importance": 0.90,
		"player_caused": true,
		"toast_when_override": true,
		"text": ScreenWords.w("valley.causal_ripples.word_of_your_work_spreads_is", {"item_name": item_name}),
	}
	var pushed_art := _push_notice_event(session, slot, "ArtifactForged", notice_ctx)  # theme-lint: ok (canonical event lookup)
	var pushed_craft := false
	var pushed_tech := false
	if not pushed_art:
		pushed_craft = _push_notice_event(session, slot, ScreenWords.w("valley.causal_ripples.crafted"), notice_ctx)
		pushed_tech = _push_notice_event(session, slot, "TechniqueLearned", notice_ctx)

	_append_deed_history(session, {
		"tick": tick,
		"slot": slot,
		"settlement_id": sid,
		"deed_kind": "legendary_item_promoted",
		"source": "causal_ripple",
		"source_op": source_op,
		"item_id": item_id,
		"item_name": item_name,
	})

	var heirloom_registered := false
	if it != null:
		heirloom_registered = _register_family_heirloom(session, slot, it)
	else:
		heirloom_registered = _register_family_heirloom_raw(session, slot, "hl_%s_%d" % [source_op, tick], item_name, value_cp)

	var codex_res := _discover_codex_for_topic(
		session,
		slot,
		[source_op, "craft", "arcana", "reliquary"],
		WorldCodexModel.CHAPTER_CRAFTWORKS,
		WorldCodexModel.CHAPTER_ARCANA,
		"legendary_promotion"
	)

	return {
		"ok": true,
		"item_id": item_id,
		"item_name": item_name,
		"notice_pushed": pushed_art or pushed_craft or pushed_tech,
		"heirloom_registered": heirloom_registered,
		"codex": codex_res,
	}


static func _item_value_cp(it: ItemModel) -> int:
	var zzt := Time.get_ticks_usec()
	if it == null:
		return 150
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _item_value_cp:2055")
	var stats: Dictionary = it.craft_profile.get("stats", {}) if it.craft_profile.get("stats") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _item_value_cp:2056")
	var raw_v := int(stats.get("value_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _item_value_cp:2057")
	if raw_v > 0:
		return maxi(100, raw_v)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _item_value_cp:2059")
	var qual := float(stats.get("quality", 1.0))
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _item_value_cp:2060")
	return maxi(120, int(round(qual * 160.0)))


static func _register_family_heirloom(session: Object, slot: int, it: ItemModel) -> bool:
	var zzt := Time.get_ticks_usec()
	if it == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _register_family_heirloom:2066")
	var label := it.custom_name if it.custom_name != "" else it.display_name
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _register_family_heirloom:2067")
	if label == "":
		label = ScreenWords.w("valley.causal_ripples.heirloom", {"item_id": int(it.item_id)})
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _register_family_heirloom:2069")
	return _register_family_heirloom_raw(session, slot, "item_%d" % it.item_id, label, _item_value_cp(it))


static func _register_family_heirloom_raw(
	session: Object,
	slot: int,
	heirloom_id: String,
	label: String,
	value_cp: int
) -> bool:
	var liv: Object = _ensure_livelihoods_slot(session, slot)
	if liv == null:
		return false
	var fam: Object = _get_obj(liv, &"family")
	if fam == null or not fam.has_method(&"add_heirloom"):
		return false
	if fam.has_method(&"state_of"):
		var fst_v: Variant = fam.call(&"state_of", slot)
		if fst_v is Dictionary:
			for hv: Variant in ((fst_v as Dictionary).get("heirlooms", []) as Array):
				if hv is Dictionary and String((hv as Dictionary).get("id", "")) == heirloom_id:
					return true
	return bool(fam.call(&"add_heirloom", slot, heirloom_id, label, maxi(1, value_cp)))


static func _discover_codex_for_topic(
	session: Object,
	slot: int,
	hints: Array[String],
	primary_chapter: String,
	fallback_chapter: String,
	source: String
) -> Dictionary:
	var cx: Object = _resolve_codex(session, slot)
	if cx == null or not cx.has_method(&"discover_entry"):
		return {"ok": false, "skipped": true}

	var tick := _current_tick(session)
	if cx.has_method(&"resolve_entry_id"):
		for h: String in hints:
			if h.strip_edges() == "":
				continue
			for ch_name: String in [primary_chapter, fallback_chapter, ""]:
				var resolved := String(cx.call(&"resolve_entry_id", h, ch_name))
				if resolved != "":
					var d_res: Variant = cx.call(&"discover_entry", slot, resolved, source, tick, ch_name)
					if d_res is Dictionary and bool((d_res as Dictionary).get("ok", false)):
						return d_res as Dictionary

	if cx.has_method(&"get_chapter_entry_ids"):
		for ch_name: String in [primary_chapter, fallback_chapter, WorldCodexModel.CHAPTER_LANDMARKS, WorldCodexModel.CHAPTER_ARCHITECTURE]:
			var ids_v: Variant = cx.call(&"get_chapter_entry_ids", ch_name)
			if ids_v is Array and not (ids_v as Array).is_empty():
				var chosen := String((ids_v as Array)[0])
				if cx.has_method(&"is_discovered"):
					for cand_v: Variant in (ids_v as Array):
						var cand := String(cand_v)
						if not bool(cx.call(&"is_discovered", slot, cand, ch_name)):
							chosen = cand
							break
				var f_res: Variant = cx.call(&"discover_entry", slot, chosen, source, tick, ch_name)
				if f_res is Dictionary and bool((f_res as Dictionary).get("ok", false)):
					return f_res as Dictionary

	return {"ok": false, "skipped": true}


static func _resolve_codex(session: Object, slot: int) -> Object:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _resolve_codex:2139")
	var existing: Object = _get_obj(session, &"codex")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _resolve_codex:2140")
	if existing != null:
		if existing.has_method(&"has_slot") and not bool(existing.call(&"has_slot", slot)) and existing.has_method(&"register_slot"):
			existing.call(&"register_slot", slot)
		return existing
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _resolve_codex:2144")
	if session.has_method(&"ensure_codex"):
		var arity := _method_arg_count(session, &"ensure_codex")
		var res: Variant = session.call(&"ensure_codex", slot) if arity >= 1 else session.call(&"ensure_codex")
		if res is Object:
			return res as Object
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _resolve_codex:2149")
	return null


static func _method_arg_count(obj: Object, method_name: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	for m: Dictionary in obj.get_method_list():
		if StringName(String(m.get("name", ""))) == method_name:
			var args_v: Variant = m.get("args", [])
			if args_v is Array:
				return (args_v as Array).size()
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _method_arg_count:2158")
	return 0


static func _read_hardship_record(session: Object, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _read_hardship_record:2164")
	if session.has_method(&"get_hardship_record"):
		var v: Variant = session.call(&"get_hardship_record", slot)
		if v is Dictionary:
			return (v as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _read_hardship_record:2168")
	var m: Variant = session.get(&"hardship_imprints_by_slot")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _read_hardship_record:2169")
	if m is Dictionary and (m as Dictionary).get(slot) is Dictionary:
		return ((m as Dictionary)[slot] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _read_hardship_record:2171")
	if session.has_meta(&"hardship_imprints_by_slot"):
		var mm: Variant = session.get_meta(&"hardship_imprints_by_slot")
		if mm is Dictionary and (mm as Dictionary).get(slot) is Dictionary:
			return ((mm as Dictionary)[slot] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _read_hardship_record:2175")
	return {"slot": slot, "life_events": [], "imprint": {}, "trait_deltas": {}, "barks": []}


static func _store_hardship_record(session: Object, slot: int, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _store_hardship_record:2181")
	var m: Variant = session.get(&"hardship_imprints_by_slot")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _store_hardship_record:2182")
	if m is Dictionary:
		(m as Dictionary)[slot] = rec.duplicate(true)
		return
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _store_hardship_record:2185")
	var mm: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _store_hardship_record:2186")
	if session.has_meta(&"hardship_imprints_by_slot") and session.get_meta(&"hardship_imprints_by_slot") is Dictionary:
		mm = session.get_meta(&"hardship_imprints_by_slot") as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _store_hardship_record:2188")
	mm[slot] = rec.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _store_hardship_record:2189")
	session.set_meta(&"hardship_imprints_by_slot", mm)


static func _record_telemetry_consequence(session: Object, slot: int, deed_kind: String, consequence_kind: String) -> void:
	var zzt := Time.get_ticks_usec()
	var tel: Object = _get_obj(session, &"telemetry")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _record_telemetry_consequence:2194")
	if tel != null and tel.has_method(&"record_deed_consequence"):
		tel.call(&"record_deed_consequence", slot, _current_tick(session) * 60, deed_kind, consequence_kind)


static func _pulse_market_supply(session: Object, good: StringName, units: int = 1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if good == &"" or units <= 0:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2201")
	var surf: Object = _get_obj(session, &"surfaces")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2202")
	if surf == null:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2204")
	var mk_v: Variant = surf.get(&"market")
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2205")
	if not (mk_v is Dictionary):
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2207")
	var mk: Dictionary = mk_v as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2208")
	var stock_v: Variant = mk.get("stock", null)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2209")
	if not (stock_v is Dictionary):
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2211")
	var stock: Dictionary = stock_v as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2212")
	var before := int(stock.get(good, 0))
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2213")
	var after := clampi(before + units, 0, ValleySurfaces.MAX_QTY)
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2214")
	stock[good] = after
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _pulse_market_supply:2215")
	return {"ok": true, "good": String(good), "before": before, "after": after, "delta": after - before}


static func _m12_canonical_deed(hub_name: String, subsystem: String, is_clandestine: bool) -> String:
	var zzt := Time.get_ticks_usec()
	if is_clandestine:
		if subsystem == "intrigue" or subsystem == "intrigue_network":
			return "deed.Lie"
		return "deed.Theft"
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _m12_canonical_deed:2223")
	if subsystem == "plague_medicine" or subsystem == "alpine_hospice" or subsystem == "thermal_bathhouse":
		return "deed.Heal"
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _m12_canonical_deed:2225")
	if subsystem == "caravan_routes" or subsystem == "post_roads" or subsystem == "caravanserai" or subsystem == "signal_relay":
		return "deed.Escort"
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _m12_canonical_deed:2227")
	if subsystem == "royal_banquet" or subsystem == "festival_tourney" or subsystem == "troupe" or subsystem == "pageant_fireworks" or subsystem == "royal_menagerie":  # theme-lint: ok (canonical M12 subsystem ids)
		return "deed.Gift"
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _m12_canonical_deed:2229")
	if hub_name == "artisans" or hub_name == "agrarian":
		return "deed.Repair"
	zzt = LoadTrace.zz(zzt, "valley_causal_ripples.gd _m12_canonical_deed:2231")
	return "deed.Build"


static func _apply_m12_faction_deed(
	session: Object,
	slot: int,
	sid: int,
	tick: int,
	deed_kind: String,
	magnitude: float,
	opts: Dictionary = {}
) -> Dictionary:
	var prog: Object = _get_obj(session, &"progression")
	if prog == null:
		return {"ok": false, "skipped": true}
	var fl: Object = _get_obj(prog, &"faction_ledger")
	if fl == null or not fl.has_method(&"record_deed"):
		return {"ok": false, "skipped": true}
	if fl.has_method(&"has_slot") and not bool(fl.call(&"has_slot", slot)):
		if prog.has_method(&"on_join_slot"):
			prog.call(&"on_join_slot", slot, _slot_person_id(session, slot), tick)
		elif fl.has_method(&"register_slot"):
			fl.call(&"register_slot", slot)
	var target_fid := _pick_target_faction_id(fl, sid)
	if target_fid == "":
		return {"ok": false, "skipped": true}
	var setl_arg := sid
	var setls_v: Variant = fl.get(&"settlements")
	if not (setls_v is Dictionary) or not (setls_v as Dictionary).has(sid):
		setl_arg = 0
	var out: Variant = fl.call(&"record_deed", slot, target_fid, deed_kind, setl_arg, magnitude, opts)
	if out is Dictionary:
		return out as Dictionary
	return {"ok": false}


static func _push_m12_notice(
	session: Object,
	slot: int,
	sid: int,
	tick: int,
	hub_name: String,
	subsystem: String,
	action_name: String,
	is_clandestine: bool
) -> bool:
	var sub_label := subsystem.replace("_", " ") if subsystem != "" else hub_name
	var act_label := action_name.replace("_", " ") if action_name != "" else "action"
	var ctx := {
		"settlement_id": sid,
		"tick": tick,
		"importance": 0.72 if is_clandestine else 0.58,
		"player_caused": true,
		"is_actor": true,
		"witnessed": is_clandestine,
		"toast_when_override": is_clandestine,
		"text": ScreenWords.w("valley.causal_ripples.recorded_work", {"sub_label": sub_label, "act_label": act_label}),
	}
	if is_clandestine:
		if subsystem == "intrigue" or subsystem == "intrigue_network":
			ctx["text"] = ScreenWords.w("valley.causal_ripples.clandestine_whispers_stir", {"sub_label": sub_label, "act_label": act_label})
			if _push_notice_event(session, slot, "PlotRevealed", ctx):
				return true
		ctx["text"] = ScreenWords.w("valley.causal_ripples.underworld_activity_reported_in", {"sub_label": sub_label, "act_label": act_label})
		return _push_notice_deed(session, slot, "Theft", ctx)  # l10n: ok (kinds of deeds, as the Chronicle files them)

	var event_kind := "PolicyEnacted"
	match hub_name:
		"institutions":
			event_kind = "PolicyEnacted"
		"enterprise":
			event_kind = "OreStrike" if (subsystem == "mining_foundry" or subsystem == "excavation") else ScreenWords.w("valley.causal_ripples.founded")  # theme-lint: ok (canonical M12 subsystem id)
		"civic_martial":
			if subsystem == "shipwreck_salvage":
				event_kind = "Shipwreck"  # l10n: ok (kinds of deeds, as the Chronicle files them)
			elif subsystem == "stone_bridge" or subsystem == "siege_fortification" or subsystem == "canal_locks":  # theme-lint: ok (canonical M12 subsystem id)
				event_kind = "Rebuilt"  # l10n: ok (kinds of deeds, as the Chronicle files them)
			else:
				event_kind = "OfficeGranted"
		"artisans":
			event_kind = "TechniqueLearned"
		"agrarian":
			event_kind = "Rebuilt"  # l10n: ok (kinds of deeds, as the Chronicle files them)
		"court_spectacle":
			event_kind = "OfficeGranted"
	return _push_notice_event(session, slot, event_kind, ctx)


static func _m12_codex_chapters(hub_name: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	match hub_name:
		"institutions":
			return [WorldCodexModel.CHAPTER_INSTITUTIONS, WorldCodexModel.CHAPTER_HERALDRY]
		"enterprise":
			return [WorldCodexModel.CHAPTER_LIVELIHOODS, WorldCodexModel.CHAPTER_INSTITUTIONS]
		"civic_martial":
			return [WorldCodexModel.CHAPTER_HERALDRY, WorldCodexModel.CHAPTER_LANDMARKS]
		"artisans":
			return [WorldCodexModel.CHAPTER_CRAFTWORKS, WorldCodexModel.CHAPTER_ARCHITECTURE]
		"agrarian":
			return [WorldCodexModel.CHAPTER_LIVELIHOODS, WorldCodexModel.CHAPTER_BIOMES]
		"court_spectacle":
			return [WorldCodexModel.CHAPTER_HERALDRY, WorldCodexModel.CHAPTER_ALMANAC]
		_:
			return [WorldCodexModel.CHAPTER_INSTITUTIONS, WorldCodexModel.CHAPTER_LANDMARKS]
