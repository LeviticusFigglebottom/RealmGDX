class_name ValleySimCommandRouter
extends RefCounted
## Authoritative Per-Slot CommandBus SIM Multiplexer for `ValleySession`.
##
## Unifies all live SIM-route `GameCommand` verbs on `game_session.bus` across:
##   - `ValleySurfaces`     (buy, sell, pay, rest, rent_room, work_shift, discover_tile, pins, fines)
##   - `ItemLedger` / M5/M9 (craft, forge_item, cook_dish, brew_potion, m9_brew, m9_exotic_forge, equip, repair, name, ...)
##   - `ProgressionWorld`   (join_faction, promote_rank, invoke_rank_verb, propose_motion, lobby_councillor,
##                           cast_council_vote, purchase_property, claim_inheritance, set_hearth_home,
##                           stash_deposit, property_pay_upkeep, recruit_companion, dismiss_companion,
##                           companion_order, record_weapon_use, set_directive -> DirectiveDesk / CompanionParty)
##   - `LivelihoodsSession` (M11 farming, fishing, full needs eat/drink/cure_disease, homesteads, business, family/heir)
##   - `M8Session`          (M8 banking, siege_start, siege_bombard, siege_lift, wall_repair, embargo_set, warband, travel)
##   - `MaritimeShippingSim` & `ShipyardArmadaSim` (coastal ferry/cargo/smuggle/salvage/escort + dockyard/marque/blockade)
##
## Reconciles the one purse (`ValleyPurse`) after every coin/inventory-touching verb so ValleySurfaces,
## ItemLedger, and PropertyDeeds stay strictly synchronized per `player_slot: int` (ZERO player singletons).

const _CausalRipples = preload("res://scenes/valley/valley_causal_ripples.gd")

const ITEM_LEDGER_OPS: Array[StringName] = [
	&"forge_item", &"cook_dish", &"brew_potion", &"add_loot_hoard",
	&"equip_item", &"unequip_item", &"store_in_container", &"remove_from_container",
	&"add_container", &"wear_item", &"corrode_item", &"repair_item",
	&"name_item", &"record_slay", &"transfer_item", &"observe_npc_craft",
	&"assay_material", &"save_pattern", &"set_discovery_mode",
	&"set_quick", &"put_away", &"take_up", &"count_shots",
]

const PROGRESSION_OPS: Array[StringName] = [
	&"record_weapon_use", &"join_faction", &"promote_rank", &"invoke_rank_verb",
	&"propose_motion", &"lobby_councillor", &"cast_council_vote",
	&"recruit_companion", &"dismiss_companion", &"companion_order",
	&"purchase_property", &"claim_inheritance", &"set_hearth_home", &"stash_deposit",
]

const M8_OPS: Array[StringName] = [
	&"mount_acquire", &"mount_up", &"dismount", &"mount_gait", &"board_ferry",
	&"warband_order", &"warband_resolve",
	&"bank_deposit", &"bank_withdraw", &"bank_issue_loc", &"bank_redeem_loc",
	&"bank_loan", &"bank_repay",
	&"siege_start", &"siege_bombard", &"siege_lift", &"wall_repair", &"embargo_set",
]

const MARITIME_OPS: Array[StringName] = [
	&"maritime_book_ferry", &"maritime_charter_cargo", &"maritime_smuggle_cove",
	&"maritime_salvage_wreck", &"maritime_escort_convoy",
]

const SHIPYARD_OPS: Array[StringName] = [
	&"shipyard_lay_keel", &"shipyard_advance_or_launch", &"shipyard_careen_refit",
	&"shipyard_admiralty_action", &"shipyard_naval_blockade",
]

const VALLEY_WARBAND_OPS: Dictionary = {
	&"valley_warband_hire": &"warband_hire",
	&"valley_warband_order": &"warband_order",
	&"valley_warband_dismiss": &"warband_dismiss",
	&"valley_warband_muster": &"warband_muster",
}

const CC_OPS: Array[StringName] = [
	&"crime_record", &"crime_pay_bounty",
	&"trial_begin", &"trial_plea", &"trial_resolve",
	&"disguise_equip", &"disguise_clear", &"disguise_check",
	&"fence_sell", &"fence_launder_start", &"fence_launder_collect",
	&"underworld_contract_accept", &"underworld_contract_complete",
	&"forge_start", &"forge_step", &"forge_strike", &"forge_quench",
	&"cook_start", &"cook_step", &"cook_stir", &"cook_pull",
]

const LIVELIHOOD_EXTRA_OPS: Array[StringName] = [
	&"farm_create_plot", &"farm_fertilize", &"fish_salt",
	&"homestead_start", &"homestead_unfurnish",
	&"business_open", &"business_stock", &"business_hire", &"business_fire", &"business_withdraw",
	&"family_register_suitor", &"family_marry", &"family_welcome_child", &"family_designate_heir",
	&"pet_adopt", &"rowboat_spawn", &"rowboat_board_sim", &"rowboat_row_sim", &"rowboat_moor", &"rowboat_load_cargo",
]

const MANOR_RANK_OPS: Array[StringName] = [
	&"manor_acquire", &"manor_hire", &"manor_collect", &"manor_call_levy", &"rank_verb_perform",
]

const STEALTH_HEIST_OPS: Array[StringName] = [
	&"stealth_pickpocket", &"stealth_plant",
	&"heist_equip_pick", &"heist_lockpick_tension", &"heist_ward_check",
	&"heist_detect_trap", &"heist_disarm_trap",
]

const M9_COMBAT_ITEM_OPS: Array[StringName] = [
	&"m9_combat_style", &"m9_combat_stance", &"m9_combat_weapon",
	&"m9_armour_equip", &"m9_armour_repair", &"m9_armour_soak",  # theme-lint: ok (M9ArmourMaterials op ids)
	&"m9_throw_flask", &"m9_alchemy_mode",
	&"consume_item", &"sell_crafted_item",
]

const STABLES_OPS: Array[StringName] = [
	&"stables_acquire", &"stables_groom", &"stables_feed", &"stables_shoe", &"stables_barding", &"stables_courier",
]

const RETINUE_OPS: Array[StringName] = [
	&"retinue_formation", &"retinue_banter", &"retinue_deed",
]

const BUBBLE_M9_OPS: Array[StringName] = [
	&"m9_guard", &"m9_feint", &"m9_cancel_guard", &"m9_strike",
]

const BUBBLE_GATHER_OPS: Array[StringName] = [
	&"dig", &"mine", &"forage", &"hunt_shot", &"field_dress", &"sneak", &"pickpocket", &"plant_item",
]

const CAMP_OPS: Array[StringName] = [
	&"camp_deploy", &"camp_cook", &"camp_sharpen", &"camp_night_watch",
]

const GATHER_OPS: Array[StringName] = [
	&"gather_forage", &"gather_mine", &"gather_hunt",
]

const ELECTION_OPS: Array[StringName] = [
	&"election_stand", &"election_lobby", &"election_bribe",
	&"election_smear", &"election_speech", &"election_tally", &"election_vote",
]

var _session: Object = null          # ValleySession (duck-typed to avoid cyclic preload)
var last_results: Dictionary = {}    # player_slot: int -> Dictionary
var command_history: Array[Dictionary] = []
var _in_ripple: bool = false


static func register_extra_ops() -> void:
	CommandOps.register(&"property_pay_upkeep", CommandOps.Route.SIM, [])
	CommandOps.register(&"needs_consume", CommandOps.Route.SIM, ["kind"])
	CommandOps.register(&"needs_rest", CommandOps.Route.SIM, ["hours"])
	CommandOps.register(&"travel_settlement", CommandOps.Route.SIM, ["to_settlement_id"])
	CommandOps.register(&"valley_warband_hire", CommandOps.Route.SIM, ["kind"])
	CommandOps.register(&"valley_warband_order", CommandOps.Route.SIM, ["order"])
	CommandOps.register(&"valley_warband_dismiss", CommandOps.Route.SIM, ["member"])
	CommandOps.register(&"valley_warband_muster", CommandOps.Route.SIM, [])
	CommandOps.register(&"crime_record", CommandOps.Route.SIM, ["deed_kind"])
	CommandOps.register(&"crime_pay_bounty", CommandOps.Route.SIM, ["amount_cp"])
	CommandOps.register(&"site_dungeon_progress", CommandOps.Route.SIM, ["site_id", "action"])
	CommandOps.register(&"tree_felling", CommandOps.Route.SIM, ["tree", "action"])
	CommandOps.register(&"camp_deploy", CommandOps.Route.SIM, [])
	CommandOps.register(&"camp_cook", CommandOps.Route.SIM, ["recipe"])
	CommandOps.register(&"camp_sharpen", CommandOps.Route.SIM, [])
	CommandOps.register(&"camp_night_watch", CommandOps.Route.SIM, [])
	CommandOps.register(&"gather_forage", CommandOps.Route.SIM, [])
	CommandOps.register(&"gather_mine", CommandOps.Route.SIM, [])
	CommandOps.register(&"gather_hunt", CommandOps.Route.SIM, [])
	# Wave 6 full subsystem CommandOps
	M13Session.register_all_command_ops()
	PostM14Session.register_all_command_ops()
	PoliticalActions.register_command_ops()
	LivelihoodsSession.register_ops()
	SgSession.register_command_ops()
	WorldCodexModel.ensure_commands_registered()
	LairSim.register_command_ops()
	BossEncounterSim.ensure_commands_registered()
	AstronomyOmensSim.ensure_commands_registered()
	M9DirectionalCombat.register_command_ops()
	M9AlchemyForge.register_command_ops()
	SwimController.register_ops()
	CommandOps.register(&"farm_create_plot", CommandOps.Route.SIM, ["plot_id"])
	CommandOps.register(&"farm_fertilize", CommandOps.Route.SIM, ["plot_id"])
	CommandOps.register(&"fish_salt", CommandOps.Route.SIM, ["catch_id"])
	CommandOps.register(&"homestead_start", CommandOps.Route.SIM, ["homestead_id"])
	CommandOps.register(&"homestead_unfurnish", CommandOps.Route.SIM, ["homestead_id", "slot_key"])
	CommandOps.register(&"business_open", CommandOps.Route.SIM, ["business_id"])
	CommandOps.register(&"business_stock", CommandOps.Route.SIM, ["business_id", "units"])
	CommandOps.register(&"business_hire", CommandOps.Route.SIM, ["business_id", "staff_name"])
	CommandOps.register(&"business_fire", CommandOps.Route.SIM, ["business_id", "staff_id"])
	CommandOps.register(&"business_withdraw", CommandOps.Route.SIM, ["business_id"])
	CommandOps.register(&"family_register_suitor", CommandOps.Route.SIM, ["npc_id", "name"])
	CommandOps.register(&"family_marry", CommandOps.Route.SIM, ["npc_id"])
	CommandOps.register(&"family_welcome_child", CommandOps.Route.SIM, ["child_name"])
	CommandOps.register(&"family_designate_heir", CommandOps.Route.SIM, ["heir_id"])
	CommandOps.register(&"pet_adopt", CommandOps.Route.SIM, ["pet_id", "species", "pet_name"])
	CommandOps.register(&"rowboat_spawn", CommandOps.Route.SIM, [])
	CommandOps.register(&"rowboat_board_sim", CommandOps.Route.SIM, ["boat_id"])
	CommandOps.register(&"rowboat_row_sim", CommandOps.Route.SIM, ["boat_id"])
	CommandOps.register(&"rowboat_moor", CommandOps.Route.SIM, ["boat_id"])
	CommandOps.register(&"rowboat_load_cargo", CommandOps.Route.SIM, ["boat_id", "item_id"])
	CommandOps.register(&"manor_acquire", CommandOps.Route.SIM, ["tier_id"])
	CommandOps.register(&"manor_hire", CommandOps.Route.SIM, ["role"])
	CommandOps.register(&"manor_collect", CommandOps.Route.SIM, [])
	CommandOps.register(&"manor_call_levy", CommandOps.Route.SIM, [])
	CommandOps.register(&"rank_verb_perform", CommandOps.Route.SIM, ["verb"])
	CommandOps.register(&"stealth_pickpocket", CommandOps.Route.SIM, ["npc_id", "item_id"])
	CommandOps.register(&"stealth_plant", CommandOps.Route.SIM, ["npc_id", "item_id"])
	CommandOps.register(&"heist_equip_pick", CommandOps.Route.SIM, ["pick_tier"])
	CommandOps.register(&"heist_lockpick_tension", CommandOps.Route.SIM, ["lock_id"])
	CommandOps.register(&"heist_ward_check", CommandOps.Route.SIM, ["lock_id"])
	CommandOps.register(&"heist_detect_trap", CommandOps.Route.SIM, ["trap_id"])
	CommandOps.register(&"heist_disarm_trap", CommandOps.Route.SIM, ["trap_id"])
	CommandOps.register(&"m9_combat_style", CommandOps.Route.SIM, ["style"])
	CommandOps.register(&"m9_combat_stance", CommandOps.Route.SIM, ["stance"])
	CommandOps.register(&"m9_combat_weapon", CommandOps.Route.SIM, ["weapon_id"])
	CommandOps.register(&"m9_armour_equip", CommandOps.Route.SIM, ["body_slot", "material"])  # theme-lint: ok (M9ArmourMaterials op id)
	CommandOps.register(&"m9_armour_repair", CommandOps.Route.SIM, ["body_slot"])  # theme-lint: ok (M9ArmourMaterials op id)
	CommandOps.register(&"m9_armour_soak", CommandOps.Route.SIM, ["soak"])  # theme-lint: ok (M9ArmourMaterials op id)
	CommandOps.register(&"m9_throw_flask", CommandOps.Route.SIM, [])
	CommandOps.register(&"m9_alchemy_mode", CommandOps.Route.SIM, ["mode"])
	CommandOps.register(&"consume_item", CommandOps.Route.SIM, ["item_id"])
	CommandOps.register(&"sell_crafted_item", CommandOps.Route.SIM, ["item_id"])
	CommandOps.register(&"boss_engage", CommandOps.Route.SIM, ["boss_id"])
	CommandOps.register(&"astro_advance", CommandOps.Route.SIM, [])
	CommandOps.register(&"stables_acquire", CommandOps.Route.SIM, ["breed_id"])
	CommandOps.register(&"stables_groom", CommandOps.Route.SIM, [])
	CommandOps.register(&"stables_feed", CommandOps.Route.SIM, [])
	CommandOps.register(&"stables_shoe", CommandOps.Route.SIM, ["shoe_type"])
	CommandOps.register(&"stables_barding", CommandOps.Route.SIM, ["barding_tier"])
	CommandOps.register(&"stables_courier", CommandOps.Route.SIM, ["station_name"])
	CommandOps.register(&"retinue_formation", CommandOps.Route.SIM, ["formation_id"])
	CommandOps.register(&"retinue_banter", CommandOps.Route.SIM, [])
	CommandOps.register(&"retinue_deed", CommandOps.Route.SIM, ["deed_id"])
	CommandOps.register(&"puzzle_interact", CommandOps.Route.SIM, ["action"])
	CommandOps.register(&"institution_action", CommandOps.Route.SIM, ["institution", "action"])
	CommandOps.register(&"enterprise_action", CommandOps.Route.SIM, ["enterprise", "action"])
	CommandOps.register(&"civic_martial_action", CommandOps.Route.SIM, ["system", "action"])
	CommandOps.register(&"artisan_action", CommandOps.Route.SIM, ["artisan", "action"])
	CommandOps.register(&"agrarian_action", CommandOps.Route.SIM, ["agrarian", "action"])
	CommandOps.register(&"court_spectacle_action", CommandOps.Route.SIM, ["spectacle", "action"])
	CcSession.register_ops()
	ElectionCampaignSim.register_ops()
	StationCraft.register_ops()  # cloud W craft: the town's forge, kitchen and bench


func _init(p_session: Object = null) -> void:
	_session = p_session
	register_extra_ops()


func last_result(player_slot: int) -> Dictionary:
	return (last_results.get(player_slot, {}) as Dictionary).duplicate(true)


func on_bus_sim_command(cmd: GameCommand) -> void:
	if cmd == null or _session == null:
		return
	var slot := cmd.slot
	var op := cmd.op
	var res := _dispatch_internal(cmd)
	if not _in_ripple:
		_in_ripple = true
		var rip: Dictionary = _CausalRipples.after_sim_command(_session, slot, op, cmd.args, res)
		_in_ripple = false
		var r_list: Variant = rip.get("ripples", [])
		if r_list is Array and not (r_list as Array).is_empty():
			res = res.duplicate(false)
			res["causal_ripples"] = (r_list as Array).duplicate()
			_reconcile_slot_purse(slot)
	last_results[slot] = res
	command_history.append({
		"slot": slot,
		"actor_id": cmd.actor_id,
		"op": String(op),
		"ok": bool(res.get("ok", false)),
	})
	if command_history.size() > 256:
		command_history.remove_at(0)


## Authoritative headless multiplexer for `Route.BUBBLE` commands (`m9_guard/feint/strike`, `rowboat_*`,
## `swim`, `m13_voxel_*`, `dig/mine/forage/pickpocket`).
func on_bus_bubble_command(cmd: GameCommand) -> void:
	if cmd == null or _session == null:
		return
	var slot := cmd.slot
	var op := cmd.op
	var res := _dispatch_bubble(cmd)
	last_results[slot] = res
	command_history.append({
		"slot": slot,
		"actor_id": cmd.actor_id,
		"op": String(op),
		"ok": bool(res.get("ok", false)),
		"route": "bubble",
	})
	if command_history.size() > 256:
		command_history.remove_at(0)


func _dispatch_bubble(cmd: GameCommand) -> Dictionary:
	var op := cmd.op
	if op in BUBBLE_M9_OPS:
		var m9: Variant = _session.get("m9_world")
		if m9 is M9WorldState and (m9 as M9WorldState).combat != null:
			var cmb := (m9 as M9WorldState).combat
			if not cmb.has_slot(cmd.slot):
				cmb.register_slot(cmd.slot)
			return cmb.execute_command(cmd)
		return {"ok": false, "error": "m9_combat_unavailable"}
	if op == &"rowboat_board" or op == &"rowboat_row":
		return _handle_livelihoods(cmd)
	if op == &"swim":
		var sw: Variant = _session.get("swim")
		if sw is SwimController:
			(sw as SwimController).ensure_slot(cmd.slot)
			return {"ok": true, "slot": cmd.slot, "state": (sw as SwimController).state_of(cmd.slot)}
		return {"ok": false, "error": "swim_unavailable"}
	if String(op).begins_with("m13_"):
		return _handle_m13(cmd)
	if op in BUBBLE_GATHER_OPS:
		var sg: Variant = _session.call(&"ensure_gather_sim", cmd.slot)
		if sg is SgSession:
			return (sg as SgSession).execute_command(cmd)
		return {"ok": false, "error": "gather_sim_unavailable"}
	return {"ok": false, "error": "unhandled bubble op: %s" % String(op)}


func _dispatch_internal(cmd: GameCommand) -> Dictionary:
	var slot := cmd.slot
	var op := cmd.op
	var a: Dictionary = cmd.args

	# 0. A day's labour (the forge's E, the ledger's work verb): the day's bound first (ValleySkillLessons, one shift
	# a day, the clock owed its hours), then the surfaces pay it.
	if op == &"day_labour":
		return _handle_day_labour(cmd)

	# 1. Built-in `&"craft"` aliases onto forge_item / cook_dish / brew_potion via ItemLedger
	if op == &"craft":
		return _handle_craft_alias(cmd)

	# 2. M9 AlchemyForge ops (`m9_brew`, `m9_exotic_forge`)
	if op == &"m9_brew" or op == &"m9_exotic_forge":
		return _handle_m9_alchemy_forge(cmd)

	# 3. ItemLedger ops (`forge_item`, `cook_dish`, `brew_potion`, `equip_item`, `repair_item`, ...)
	if op in ITEM_LEDGER_OPS:
		return _handle_item_ledger(cmd)

	# 4. Property upkeep op (obeying JourneyKnobs `player.property_upkeep` + one purse)
	if op == &"property_pay_upkeep":
		return _handle_property_upkeep(slot, a)

	# 5. Built-in `&"set_directive"`: Chronicle DirectiveDesk for realm decrees, else CompanionParty orders
	if op == &"set_directive":
		var dir_id := String(a.get("directive", "")).strip_edges().to_lower()
		if DirectiveDesk.is_directive(dir_id):
			var desk: Object = _session.call(&"directive_desk")
			if desk == null:
				return {"ok": false, "error": "no directive desk"}
			return desk.call(&"issue", slot, dir_id) as Dictionary
		return _handle_progression(cmd)

	# 5b. Plots against a ruler (OP_P_PLOT, SIM_CONTRACT §20.12): the PlotDesk's bus command goes on to Chronicle.
	if op == PlotDesk.OP:
		var pd: Object = _session.call(&"plot_desk") if _session.has_method(&"plot_desk") else null
		if pd == null:
			return {"ok": false, "error": "no plot desk"}
		pd.call(&"route_to_chronicle", cmd)
		return {"ok": true}

	# 6. M7 ProgressionWorld ops (factions, ranks, council votes, companions, property deeds, weapon skills)
	if op in PROGRESSION_OPS:
		return _handle_progression(cmd)

	# 7. Built-in `&"eat"` + M11 Livelihoods & Full Needs ops
	if op == &"eat" or op == &"needs_consume" or op == &"needs_rest" or LivelihoodsSession.M11_OP_SPECS.has(op):
		return _handle_livelihoods(cmd)

	# 8. M8 Siege, Banking, Warband & Travel ops
	if op in M8_OPS:
		return _handle_m8(cmd)

	# 9. Maritime Shipping & Shipyard Armada ops
	if op in MARITIME_OPS:
		return _handle_maritime(cmd)
	if op in SHIPYARD_OPS:
		return _handle_shipyard(cmd)

	# 10. Multi-settlement Fast Travel, Valley WarBand (P5), Law/Crime/Trials (CcSession), and Site Dungeons
	if op == &"travel_settlement":
		return _handle_travel_settlement(cmd)
	if VALLEY_WARBAND_OPS.has(op):
		return _handle_valley_warband(cmd)
	if op in CC_OPS:
		return _handle_cc(cmd)
	if op == &"tree_felling":
		return TreeFellingSave.command(_session, cmd)
	if op == &"site_dungeon_progress":
		return _handle_site_dungeon(cmd)
	if op in CAMP_OPS:
		return _handle_campcraft(cmd)
	if op in GATHER_OPS:
		return _handle_gather(cmd)
	if op in ELECTION_OPS:
		return _handle_election(cmd)

	# 10b. Wave 6 extended SIM ops: M13 Depth, Post-M14, Notables Politics, M11 Lifecycle,
	# Manor/Rank, Stealth/Heist, M9 Combat/Armour/Item-Lifecycle, Codex, Lairs, Bosses, Astronomy, Stables, Retinue, Puzzles
	var op_s := String(op)
	if op_s.begins_with("m13_"):
		return _handle_m13(cmd)
	if op_s.begins_with("pm14_"):
		return _handle_post_m14(cmd)
	if PoliticalActions.POLITICAL_OPS.has(op):
		return _handle_political(cmd)
	if op in LIVELIHOOD_EXTRA_OPS:
		return _handle_livelihoods_extra(cmd)
	if op in MANOR_RANK_OPS:
		return _handle_manor_rank(cmd)
	if op in STEALTH_HEIST_OPS:
		return _handle_stealth_heist(cmd)
	if op in M9_COMBAT_ITEM_OPS:
		return _handle_m9_combat_item(cmd)
	if op == &"codex_discover_entry" or op == &"codex_bookmark_entry":
		return _handle_codex(cmd)
	if op == &"lair_discover" or op == &"lair_clear":
		return _handle_lair(cmd)
	if op_s.begins_with("boss_"):
		return _handle_boss(cmd)
	if op_s.begins_with("astro_"):
		return _handle_astronomy(cmd)
	if op in STABLES_OPS:
		return _handle_stables(cmd)
	if op in RETINUE_OPS:
		return _handle_retinue(cmd)
	if op == &"puzzle_interact":
		return _handle_puzzle(cmd)
	if op == &"institution_action":
		return _handle_institution_action(cmd)
	if op == &"enterprise_action":
		return _handle_enterprise_action(cmd)
	if op == &"civic_martial_action":
		return _handle_civic_martial_action(cmd)
	if op == &"artisan_action":
		return _handle_artisan_action(cmd)
	if op == &"agrarian_action":
		return _handle_agrarian_action(cmd)
	if op == &"court_spectacle_action":
		return _handle_court_spectacle_action(cmd)

	if op in StationCraft.OPS:  # cloud W craft: crafting at the town's stations (game/crafting/station_craft.gd)
		_reconcile_slot_purse(slot)
		var sc_res := StationCraft.of(_session).handle(_session, cmd)
		_reconcile_slot_purse(slot)
		return sc_res

	# 11. Fallback: canonical ValleySurfaces SIM commands (buy, sell, pay, rest, rent_room, work_shift, etc.)
	var surf: Variant = _session.get("surfaces")
	if surf is ValleySurfaces:
		var vsurf := surf as ValleySurfaces
		var r: Dictionary = vsurf.handle_sim_command(cmd)
		_reconcile_slot_purse(slot)
		return r
	return {"ok": false, "error": "unhandled sim op: %s" % String(op)}


# ------------------------------------------------------------------ Handlers

## AUDIT_1 item 4: every route to a shift ends here, so one rule bounds it: refused (nothing paid, nothing learnt)
## until the dawn after the last shift; taken, the surfaces pay the wage once and the clock is owed its hours.
func _handle_day_labour(cmd: GameCommand) -> Dictionary:
	var surf: Variant = _session.get("surfaces")
	if not (surf is ValleySurfaces):
		return {"ok": false, "error": "unhandled sim op: day_labour"}
	var bounds := ValleySkillLessons.of(_session)
	if bounds != null:
		var chk := bounds.bound_check(cmd.slot, "shift")
		if not bool(chk["ok"]):
			return {"ok": false, "error": "already worked a shift today", "reason": "worked_today", "again_at": String(chk["at"]),
				"text": bounds.refusal_line(cmd.slot, "shift")}
	var r: Dictionary = (surf as ValleySurfaces).handle_sim_command(cmd)
	_reconcile_slot_purse(cmd.slot)
	if bool(r.get("ok", false)) and bounds != null:
		var wp := StringName(str(cmd.args.get("workplace", "")))
		var hrs := int((ValleySurfaces.WORKPLACES.get(wp, {}) as Dictionary).get("hours", 6))
		bounds.bound_take(cmd.slot, "shift", hrs * 60)
	return r


func _handle_craft_alias(cmd: GameCommand) -> Dictionary:
	var a: Dictionary = cmd.args.duplicate(true)
	if a.get("spec") is Dictionary:
		return _handle_item_ledger(cmd)
	var domain := String(a.get("domain", "")).strip_edges().to_lower()
	if domain == "":
		if a.has("template"):
			domain = "cook"
		elif a.has("base") and String(a.get("base", "")).begins_with("base."):
			domain = "alchemy"
		else:
			domain = "forge"
	var mapped_op: StringName = &"forge_item"
	if domain == "cook":
		mapped_op = &"cook_dish"
		if not a.has("template"):
			a["template"] = String(a.get("recipe", "dish.stew"))
	elif domain == "alchemy":
		mapped_op = &"brew_potion"
		if not a.has("base"):
			a["base"] = String(a.get("recipe", "base.water"))
	else:
		mapped_op = &"forge_item"
		if not a.has("base"):
			a["base"] = String(a.get("recipe", "wpn.blade.arming"))
	var sub_cmd := GameCommand.make(cmd.actor_id, mapped_op, a, cmd.slot, cmd.client_seq)
	return _handle_item_ledger(sub_cmd)


func _handle_item_ledger(cmd: GameCommand) -> Dictionary:
	var m9: Variant = _session.get("m9_world")
	if not (m9 is M9WorldState):
		return {"ok": false, "error": "m9_world not initialized"}
	var led: ItemLedger = (m9 as M9WorldState).item_ledger
	if led == null:
		return {"ok": false, "error": "item_ledger not initialized"}
	_reconcile_slot_purse(cmd.slot)
	led.current_tick = _current_tick()
	led.current_year = _current_year()
	if not led.is_slot_active(cmd.slot):
		led.on_join_slot(cmd.slot, cmd.actor_id, led.current_tick)
	# Enrich craft commands with live settlement/culture provenance when omitted
	var exec_cmd := cmd
	if cmd.op == &"forge_item" or cmd.op == &"cook_dish" or cmd.op == &"brew_potion":
		var a := cmd.args.duplicate(true)
		var sid := _slot_settlement(cmd.slot)
		if not a.has("origin_settlement"):
			a["origin_settlement"] = String(_session.call(&"recorded_name", sid))
		if not a.has("origin_biome"):
			a["origin_biome"] = String(_session.call(&"active_hamlet_biome"))
		if cmd.op == &"forge_item" and not a.has("culture"):
			a["culture"] = String(_session.call(&"settlement_culture", sid))
		if cmd.op == &"cook_dish" and not a.has("eater_culture"):
			a["eater_culture"] = String(_session.call(&"settlement_culture", sid))
		exec_cmd = GameCommand.make(cmd.actor_id, cmd.op, a, cmd.slot, cmd.client_seq)
	if cmd.op == &"repair_item":   # cloud W: off the forge a man has his whetstone (MendRules); the forge mends by station_mend
		var iid := int(cmd.args.get("item_id", 0))
		var no := MendRules.stone_refusal(led, cmd.slot, led.get_item(cmd.slot, iid))
		if no != "":
			return {"ok": false, "error": no}
		exec_cmd = GameCommand.make(cmd.actor_id, cmd.op, {"item_id": iid}, cmd.slot, cmd.client_seq)
	var res: Dictionary = led.execute_command(exec_cmd)
	if bool(res.get("ok", false)) and cmd.op == &"cook_dish":
		TableRules.stamp(led.get_item(cmd.slot, int(res.get("item_id", 0))), _current_tick())
	if bool(res.get("ok", false)) and cmd.op in [&"equip_item", &"unequip_item", &"put_away"]:
		if _session.has_method(&"sync_swim_armour_mass"):
			_session.call(&"sync_swim_armour_mass", cmd.slot)
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_m9_alchemy_forge(cmd: GameCommand) -> Dictionary:
	var m9: Variant = _session.get("m9_world")
	if not (m9 is M9WorldState):
		return {"ok": false, "error": "m9_world not initialized"}
	var af: M9AlchemyForge = (m9 as M9WorldState).alchemy_forge
	if af == null:
		return {"ok": false, "error": "alchemy_forge not initialized"}
	_reconcile_slot_purse(cmd.slot)
	var a: Dictionary = cmd.args
	var res: Dictionary
	if cmd.op == &"m9_brew":
		res = af.brew_alchemy(cmd.slot, a)
	else:
		res = af.forge_exotic(cmd.slot, a)
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_progression(cmd: GameCommand) -> Dictionary:
	var prog_v: Variant = _session.get("progression")
	if not (prog_v is ProgressionWorld):
		return {"ok": false, "error": "progression not initialized"}
	var prog := prog_v as ProgressionWorld
	_reconcile_slot_purse(cmd.slot)
	prog.current_tick = _current_tick()
	# Enforce live JourneyKnobs on upkeep before executing (the companion cap: ValleySession, at the start and at a load)
	var ov: Dictionary = _journey_overrides()
	if ov.has("player.property_upkeep"):
		prog.property_deeds.configure_upkeep(float(ov["player.property_upkeep"]))
	if not prog.has_slot(cmd.slot):
		prog.on_join_slot(cmd.slot, cmd.actor_id, prog.current_tick)
	var res: Dictionary = prog.execute_command(cmd)
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_property_upkeep(slot: int, args: Dictionary) -> Dictionary:
	var prog_v: Variant = _session.get("progression")
	if not (prog_v is ProgressionWorld):
		return {"ok": false, "error": "progression not initialized"}
	var prog := prog_v as ProgressionWorld
	_reconcile_slot_purse(slot)
	var ov: Dictionary = _journey_overrides()
	if ov.has("player.property_upkeep"):
		prog.property_deeds.configure_upkeep(float(ov["player.property_upkeep"]))
	var months := maxi(1, int(args.get("months", 1)))
	var res: Dictionary = prog.property_deeds.run_upkeep_cycle(slot, months)
	_reconcile_slot_purse(slot)
	return res


func _handle_livelihoods(cmd: GameCommand) -> Dictionary:
	var liv_v: Variant = _session.get("livelihoods")
	if not (liv_v is LivelihoodsSession):
		return {"ok": false, "error": "livelihoods not initialized"}
	var liv := liv_v as LivelihoodsSession
	var slot := cmd.slot
	_reconcile_slot_purse(slot)
	if not liv.has_slot(slot):
		liv.on_join_slot(slot, cmd.actor_id, _current_tick())
		_reconcile_slot_purse(slot)
	var a: Dictionary = cmd.args
	if cmd.op == &"eat":
		var nutrition := float(a.get("nutrition", a.get("kcal", 45.0)))
		var spoiled := bool(a.get("spoiled", false))
		var buff: Dictionary = a.get("cooked_buff", {}) if a.get("cooked_buff") is Dictionary else {}
		return liv.needs_disease.eat_meal(slot, nutrition, spoiled, buff, _current_tick(), _slot_settlement(slot))
	if cmd.op == &"needs_consume":
		var kind := String(a.get("kind", "food")).strip_edges().to_lower()
		if kind == "water" or kind == "drink":
			return liv.needs_disease.drink_water(slot, float(a.get("amount", 45.0)), not bool(a.get("tainted", false)), _current_tick(), _slot_settlement(slot))
		if kind == "wash":
			return liv.needs_disease.wash_clean(slot, float(a.get("amount", 65.0)))
		return liv.needs_disease.eat_meal(
			slot,
			float(a.get("nutrition", 45.0)),
			bool(a.get("spoiled", false)),
			a.get("cooked_buff", {}) if a.get("cooked_buff") is Dictionary else {},
			_current_tick(),
			_slot_settlement(slot)
		)
	if cmd.op == &"needs_rest":
		return liv.needs_disease.sleep_rest(slot, float(a.get("hours", 6.0)), float(a.get("bed_quality", 1.0)), bool(a.get("near_hearth", true)))
	var res: Dictionary = liv.execute_command(cmd)
	_reconcile_slot_purse(slot)
	return res


func _handle_m8(cmd: GameCommand) -> Dictionary:
	_session.call(&"ensure_hub_models", cmd.slot)
	var m8_v: Variant = _session.get("hub_m8")
	if not (m8_v is M8Session):
		return {"ok": false, "error": "hub_m8 not initialized"}
	var m8 := m8_v as M8Session
	_reconcile_slot_purse(cmd.slot)
	var ov: Dictionary = _journey_overrides()
	if cmd.op in [&"mount_acquire", &"mount_up"] and ov.has("travel.mounts") and not bool(ov["travel.mounts"]):
		return {"ok": false, "error": "mounts_disabled"}
	if cmd.op in [&"siege_start", &"siege_bombard"] and ov.has("politics.siege_rate") and float(ov["politics.siege_rate"]) <= 0.0:
		return {"ok": false, "error": "sieges disabled by politics.siege_rate=0"}
	var res: Dictionary = m8.execute_command(cmd)
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_maritime(cmd: GameCommand) -> Dictionary:
	var mar_v: Variant = _session.call(&"ensure_maritime_sim", cmd.slot)
	if not (mar_v is MaritimeShippingSim):
		return {"ok": false, "error": "maritime_sim not initialized"}
	var mar := mar_v as MaritimeShippingSim
	_reconcile_slot_purse(cmd.slot)
	var m9: Variant = _session.get("m9_world")
	var led: ItemLedger = (m9 as M9WorldState).item_ledger if m9 is M9WorldState else null
	var ch: Variant = _session.get("chronicle")
	var res: Dictionary = mar.submit_command(cmd.slot, cmd.op, cmd.args, led, ch as Object if ch is Object else null)
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_shipyard(cmd: GameCommand) -> Dictionary:
	var shp_v: Variant = _session.call(&"ensure_shipyard_sim", cmd.slot)
	if not (shp_v is ShipyardArmadaSim):
		return {"ok": false, "error": "shipyard_sim not initialized"}
	var shp := shp_v as ShipyardArmadaSim
	_reconcile_slot_purse(cmd.slot)
	var res: Dictionary = shp.execute_command(cmd)
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_travel_settlement(cmd: GameCommand) -> Dictionary:
	var a: Dictionary = cmd.args
	var dest := int(a.get("to_settlement_id", 0))
	var res: Dictionary = _session.call(&"travel_to_settlement", cmd.slot, dest, a)
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_valley_warband(cmd: GameCommand) -> Dictionary:
	var band_v: Variant = _session.call(&"ensure_war_band", cmd.slot)
	if not (band_v is WarBand):
		return {"ok": false, "error": "warband not initialized"}
	var band := band_v as WarBand
	var mapped: StringName = VALLEY_WARBAND_OPS[cmd.op]
	var res: Dictionary = band.submit(cmd.slot, mapped, cmd.args, cmd.actor_id, cmd.client_seq)
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_cc(cmd: GameCommand) -> Dictionary:
	_session.call(&"ensure_hub_models", cmd.slot)
	var cc_v: Variant = _session.get("hub_cc")
	if not (cc_v is CcSession):
		return {"ok": false, "error": "hub_cc not initialized"}
	var cc := cc_v as CcSession
	var slot := cmd.slot
	_reconcile_slot_purse(slot)
	cc.current_tick = _current_tick()
	var res: Dictionary
	if cmd.op == &"crime_record":
		var spec := cmd.args.duplicate(true)
		if not spec.has("tick"):
			spec["tick"] = cc.current_tick
		res = cc.trials.record_crime(slot, spec)
	elif cmd.op == &"crime_pay_bounty":
		var amt := int(cmd.args.get("amount_cp", 0))
		var jur := String(cmd.args.get("jurisdiction", ""))
		res = cc.trials.pay_bounty(slot, amt, jur, cc.current_tick)
	else:
		res = cc.execute_command(cmd)
	_reconcile_slot_purse(slot)
	return res


func _handle_site_dungeon(cmd: GameCommand) -> Dictionary:
	var a: Dictionary = cmd.args
	var sid := String(a.get("site_id", ""))
	var act := String(a.get("action", ""))
	var arg: Variant = a.get("arg", "")
	return _session.call(&"record_site_dungeon_progress", cmd.slot, sid, act, arg) as Dictionary


func _handle_campcraft(cmd: GameCommand) -> Dictionary:
	var cc_v: Variant = _session.call(&"ensure_campcraft_sim", cmd.slot)
	if not (cc_v is CampcraftHearthSim):
		return {"ok": false, "error": "campcraft_sim not initialized"}
	var sim := cc_v as CampcraftHearthSim
	var a: Dictionary = cmd.args
	if cmd.op == &"camp_deploy":
		var sh := String(a.get("shelter", "canvas_ridge_tent"))
		var r1 := sim.pitch_shelter(cmd.slot, sh)
		var fuel := String(a.get("fuel", "seasoned_oak"))
		var ign := String(a.get("ignition", "flint_and_steel"))
		var r2 := sim.ignite_fire(cmd.slot, fuel, ign, int(a.get("bundles", 2)))
		return {"ok": bool(r1.get("ok", false)) and bool(r2.get("ok", false)), "shelter": r1, "fire": r2, "error": String(r2.get("error", r1.get("error", "")))}
	if cmd.op == &"camp_cook":
		return sim.cook_recipe(cmd.slot, String(a.get("recipe", "venison_pottage")))
	if cmd.op == &"camp_sharpen":
		var mode := String(a.get("mode", "blade")).strip_edges().to_lower()
		if mode == "armour":
			return sim.patch_armour(cmd.slot)
		if mode == "bowstring":
			return sim.wax_bowstring(cmd.slot)
		if mode == "boots":
			return sim.tallow_boots(cmd.slot)
		return sim.hone_blade(cmd.slot)
	if a.get("watch_plan") is Dictionary and not (a["watch_plan"] as Dictionary).is_empty():
		sim.assign_watch_roster(cmd.slot, a["watch_plan"])
	return sim.simulate_night(cmd.slot, a)


func _handle_gather(cmd: GameCommand) -> Dictionary:
	var kind := "forage"
	if cmd.op == &"gather_mine":
		kind = "mine"
	elif cmd.op == &"gather_hunt":
		kind = "hunt"
	return _session.call(&"perform_gather_action", cmd.slot, kind, cmd.args) as Dictionary


func _handle_election(cmd: GameCommand) -> Dictionary:
	var el_v: Variant = _session.call(&"ensure_election_sim", cmd.slot)
	if not (el_v is ElectionCampaignSim):
		return {"ok": false, "error": "election_sim not initialized"}
	var el := el_v as ElectionCampaignSim
	var a: Dictionary = cmd.args
	var cid := int(a.get("campaign_id", 0))
	if cid <= 0 and not el.campaigns.is_empty():
		var ckeys := el.campaigns.keys()
		ckeys.sort()
		cid = int(ckeys[0])
	if cmd.op == &"election_stand":
		return el.stand_candidate(cmd.slot, cid, String(a.get("platform_id", "low_levy")), int(a.get("rank", 1)), String(a.get("display_name", "Candidate")))
	if cmd.op == &"election_lobby":
		return el.lobby_elector(cmd.slot, cid, int(a.get("elector_id", 0)))
	if cmd.op == &"election_bribe":
		var offer := maxi(1, int(a.get("offer_units", 25)))
		_reconcile_slot_purse(cmd.slot)
		var purse_v: Variant = _session.get("purse")
		var avail := (purse_v as ValleyPurse).coin(cmd.slot) if purse_v is ValleyPurse else 0
		if avail < offer:
			return {"ok": false, "error": "insufficient_coin", "required": offer, "available": avail}
		var res := el.buy_vote(cmd.slot, cid, int(a.get("elector_id", 0)), offer, int(a.get("witnesses", 0)), String(a.get("for_candidate", "")))
		if bool(res.get("ok", false)):
			var surf_v: Variant = _session.get("surfaces")
			if surf_v is ValleySurfaces and (surf_v as ValleySurfaces).has_player(cmd.slot):
				(surf_v as ValleySurfaces).credit_coin(cmd.slot, -offer)
			_reconcile_slot_purse(cmd.slot)
		return res
	if cmd.op == &"election_smear":
		return el.smear_rival(cmd.slot, cid, String(a.get("target_candidate_id", "")), String(a.get("claim_tag", "corruption")), bool(a.get("exposed", false)))
	if cmd.op == &"election_speech":
		return el.deliver_speech(cmd.slot, cid, String(a.get("platform_id", "low_levy")), String(a.get("for_candidate", "")), bool(a.get("against", false)))
	if cmd.op == &"election_vote":
		return el.cast_ballot(cmd.slot, cid, String(a.get("candidate_id", "")))
	return el.tally_campaign(cid)


# ------------------------------------------------------------------ Wave 6 Extended Handlers

func _handle_m13(cmd: GameCommand) -> Dictionary:
	_session.call(&"ensure_hub_models", cmd.slot)
	var m13_v: Variant = _session.get("m13_session")
	if not (m13_v is M13Session):
		return {"ok": false, "error": "m13_session not initialized"}
	var m13 := m13_v as M13Session
	m13.current_tick = maxi(1440, _current_tick())
	if not (cmd.slot in m13.active_slots()):
		m13.on_join_slot(cmd.slot, cmd.actor_id, m13.current_tick)
	_reconcile_slot_purse(cmd.slot)
	var res: Dictionary = m13.execute_command(cmd, {"chronicle": _session.get("chronicle")})
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_post_m14(cmd: GameCommand) -> Dictionary:
	var need_ep := String(cmd.op).begins_with("pm14_epoch")
	var pm14_v: Variant = _session.call(&"ensure_post_m14_seeded", cmd.slot, need_ep)
	if not (pm14_v is PostM14Session):
		return {"ok": false, "error": "post_m14 not initialized"}
	var pm14 := pm14_v as PostM14Session
	return pm14.execute_command(cmd)


func _handle_political(cmd: GameCommand) -> Dictionary:
	_session.call(&"ensure_hub_models", cmd.slot)
	var pol_v: Variant = _session.get("hub_political")
	if not (pol_v is PoliticalActions):
		return {"ok": false, "error": "hub_political not initialized"}
	var pol := pol_v as PoliticalActions
	_reconcile_slot_purse(cmd.slot)
	var res: Dictionary = pol.execute_command(cmd)
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_livelihoods_extra(cmd: GameCommand) -> Dictionary:
	var liv_v: Variant = _session.get("livelihoods")
	if not (liv_v is LivelihoodsSession):
		return {"ok": false, "error": "livelihoods not initialized"}
	var liv := liv_v as LivelihoodsSession
	var slot := cmd.slot
	var a: Dictionary = cmd.args
	if not liv.has_slot(slot):
		liv.on_join_slot(slot, cmd.actor_id, _current_tick())
	_reconcile_slot_purse(slot)
	var res: Dictionary = {"ok": false, "error": "unhandled livelihood op"}
	match cmd.op:
		&"farm_create_plot":
			res = liv.farming_fishing.create_plot(slot, String(a.get("plot_id", "plot_1")), String(a.get("biome_id", _session.call(&"active_hamlet_biome"))), float(a.get("fertility", -1.0)))
		&"farm_fertilize":
			res = liv.farming_fishing.fertilize_plot(slot, String(a.get("plot_id", "plot_1")), float(a.get("amount", 0.25)))
		&"fish_salt":
			res = ValleyLand.salt_one(_session, slot) if int(a.get("catch_id", 1)) == ValleyLand.LEDGER_CATCH \
				else liv.farming_fishing.salt_fish(slot, int(a.get("catch_id", 1)))
		&"homestead_start":
			var h_sid := int(a.get("settlement_id", _slot_settlement(slot)))
			res = liv.homesteads.start_homestead(
				slot,
				String(a.get("homestead_id", "home_1")),
				String(a.get("plan_id", "cottage_small")),
				h_sid,
				String(a.get("site_name", _session.call(&"settlement_name", h_sid))),
				String(a.get("owner_name", "Traveller %d" % slot)),
				String(a.get("biome_id", _session.call(&"active_hamlet_biome")))
			)
		&"homestead_unfurnish":
			res = liv.homesteads.remove_furnishing(slot, String(a.get("homestead_id", "home_1")), String(a.get("slot_key", "hearth")))
		&"business_open":
			res = liv.homesteads.open_business(
				slot,
				String(a.get("business_id", "shop_1")),
				String(a.get("homestead_id", "home_1")),
				String(a.get("business_type", a.get("kind", "bakery"))),
				String(a.get("business_name", "Hearth Workshop")),
				int(a.get("initial_price_cp", -1)),
				int(a.get("starting_float_cp", 120))
			)
		&"business_stock":
			res = liv.homesteads.stock_business(slot, String(a.get("business_id", "shop_1")), int(a.get("units", 5)))
		&"business_hire":
			res = liv.homesteads.hire_staff(slot, String(a.get("business_id", "shop_1")), String(a.get("staff_name", "Hand")), String(a.get("role", "hand")), int(a.get("skill", 2)), int(a.get("daily_wage_cp", -1)))
		&"business_fire":
			res = liv.homesteads.fire_staff(slot, String(a.get("business_id", "shop_1")), int(a.get("staff_id", 1)))
		&"business_withdraw":
			var bid := String(a.get("business_id", "shop_1"))
			var hst := liv.homesteads.ensure_slot(slot)  # lane N home: the live slot, not state_of's copy (the till was never emptied)
			var biz_map: Dictionary = hst.get("businesses", {})
			if not biz_map.has(bid):
				return {"ok": false, "error": "unknown_business"}
			var biz: Dictionary = biz_map[bid]
			var avail_t := int(biz.get("treasury_cp", 0))
			var want := int(a.get("amount_cp", avail_t))
			if want <= 0 or want > avail_t:
				return {"ok": false, "error": "insufficient_treasury", "available_cp": avail_t}
			biz["treasury_cp"] = avail_t - want
			var surf_v: Variant = _session.get("surfaces")
			if surf_v is ValleySurfaces and (surf_v as ValleySurfaces).has_player(slot):
				(surf_v as ValleySurfaces).credit_coin(slot, want)
			res = {"ok": true, "business_id": bid, "withdrawn_cp": want, "treasury_after_cp": int(biz["treasury_cp"])}
		&"family_register_suitor":
			res = liv.family.register_suitor(
				slot,
				int(a.get("npc_id", 5001)),
				String(a.get("name", "Suitor")),
				String(a.get("favorite_gift", "wildflower_wreath")),
				String(a.get("disliked_gift", "rotten_fish")),
				int(a.get("initial_approval", a.get("initial_affinity", 25)))
			)
		&"family_marry":
			res = liv.family.propose_marriage(slot, int(a.get("npc_id", 5001)), liv.current_day)
		&"family_welcome_child":
			res = liv.family.welcome_child(slot, String(a.get("child_name", "Rowan")), liv.current_day, bool(a.get("allow_adoption", false)))
		&"family_designate_heir":
			res = liv.family.designate_heir(slot, String(a.get("heir_id", "")))
		&"pet_adopt":
			res = liv.family.adopt_pet(slot, String(a.get("pet_id", "pet_1")), String(a.get("species", "hound")), String(a.get("pet_name", "Bramble")), liv.current_day)
		&"rowboat_spawn":
			var pos_v: Variant = a.get("pos", Vector3.ZERO)
			var pos: Vector3 = pos_v if pos_v is Vector3 else Vector3.ZERO
			var next_bid := int(a.get("boat_id", liv.rowboats.boat_ids().size() + 1))
			res = liv.rowboats.spawn_boat(next_bid, slot, pos, float(a.get("yaw", 0.0)), String(a.get("boat_name", "River Skiff")))
		&"rowboat_board_sim":
			res = liv.rowboats.board_boat(int(a.get("boat_id", 1)), slot, StringName(String(a.get("role", "rower"))))
		&"rowboat_row_sim":
			var bid_r := int(a.get("boat_id", 1))
			var wq := Callable()
			var sw_v: Variant = _session.get("swim")
			if sw_v is SwimController and (sw_v as SwimController).water_query.is_valid():
				wq = (sw_v as SwimController).water_query
			res = liv.rowboats.step_boat(bid_r, float(a.get("dt", 0.5)), float(a.get("left_oar", 1.0)), float(a.get("right_oar", 1.0)), liv.water_field, Vector2.ZERO, wq)
		&"rowboat_moor":
			var dpos_v: Variant = a.get("dock_pos", Vector3.ZERO)
			var dpos: Vector3 = dpos_v if dpos_v is Vector3 else Vector3.ZERO
			res = liv.rowboats.moor_boat(int(a.get("boat_id", 1)), String(a.get("dock_id", "quay_01")), dpos)
		&"rowboat_load_cargo":
			res = liv.rowboats.load_cargo(int(a.get("boat_id", 1)), String(a.get("item_id", "grain")), float(a.get("weight_kg", 10.0)))
	_reconcile_slot_purse(slot)
	return res


func _handle_manor_rank(cmd: GameCommand) -> Dictionary:
	var slot := cmd.slot
	var a: Dictionary = cmd.args
	_reconcile_slot_purse(slot)
	var res: Dictionary
	if cmd.op == &"rank_verb_perform":
		var rv := ValleyRankVerbs.of(_session)
		if rv == null:
			return {"ok": false, "error": "rank_verbs not initialized"}
		res = rv.perform(String(a.get("verb", "")), slot)
	else:
		var mn := ValleyManor.of(_session)
		if mn == null:
			return {"ok": false, "error": "manor not initialized"}
		match cmd.op:
			&"manor_acquire":
				res = mn.acquire(slot, String(a.get("tier_id", "steading")))
			&"manor_hire":
				res = mn.hire(slot, String(a.get("role", "reeve")))
			&"manor_collect":
				res = mn.collect(slot)
			_:
				res = mn.call_levy(slot)
	_reconcile_slot_purse(slot)
	return res


func _handle_stealth_heist(cmd: GameCommand) -> Dictionary:
	var slot := cmd.slot
	var a: Dictionary = cmd.args
	if cmd.op == &"stealth_pickpocket" or cmd.op == &"stealth_plant":
		var sg_v: Variant = _session.call(&"ensure_gather_sim", slot)
		if not (sg_v is SgSession):
			return {"ok": false, "error": "gather_sim not initialized"}
		var sg := sg_v as SgSession
		var npc_id := int(a.get("npc_id", 1))
		var item_id := String(a.get("item_id", "coin_pouch"))
		var skill_ov := int(a.get("skill", -1))
		if cmd.op == &"stealth_pickpocket":
			return sg.cmd_pickpocket(slot, npc_id, item_id, skill_ov)
		return sg.cmd_plant(slot, npc_id, item_id, skill_ov)
	var hs_v: Variant = _session.call(&"ensure_heist_sim", slot)
	if not (hs_v is LockpickTrapStealthSim):
		return {"ok": false, "error": "heist_sim not initialized"}
	var hs := hs_v as LockpickTrapStealthSim
	match cmd.op:
		&"heist_equip_pick":
			return hs.equip_pick_tier(slot, String(a.get("pick_tier", "iron_pick")))  # theme-lint: ok (LockpickTrapStealthSim pick tier)
		&"heist_lockpick_tension":
			return hs.apply_lockpick_tension(slot, String(a.get("lock_id", "lock_strongbox_01")), int(a.get("pick_angle_mdeg", 0)), int(a.get("tension_torque_milli", 420)), a)
		&"heist_ward_check":
			return hs.attempt_arcane_ward_check(slot, String(a.get("lock_id", "lock_vault_02")), int(a.get("ward_attunement_milli", -1)))
		&"heist_detect_trap":
			return hs.detect_trap(slot, String(a.get("trap_id", "trap_tripwire_01")))
		_:
			return hs.attempt_trap_disarm_step(slot, String(a.get("trap_id", "trap_tripwire_01")), a)


func _handle_m9_combat_item(cmd: GameCommand) -> Dictionary:
	var slot := cmd.slot
	var a: Dictionary = cmd.args
	var m9_v: Variant = _session.get("m9_world")
	if not (m9_v is M9WorldState):
		return {"ok": false, "error": "m9_world not initialized"}
	var m9 := m9_v as M9WorldState
	_reconcile_slot_purse(slot)
	var res: Dictionary = {"ok": false, "error": "unhandled m9 op"}
	match cmd.op:
		&"m9_combat_style":
			res = m9.combat.set_combat_style(slot, String(a.get("style", "directional")))
		&"m9_combat_stance":
			res = m9.combat.set_stance(slot, String(a.get("stance", "guard")))
		&"m9_combat_weapon":
			res = m9.combat.set_weapon(slot, String(a.get("weapon_id", "wpn.blade.arming")))
		&"m9_armour_equip":  # theme-lint: ok (M9ArmourMaterials op id)
			var a_opts: Dictionary = a.get("opts", {}) if a.get("opts") is Dictionary else {}
			if a.get("treatments") is Array and not a_opts.has("treatments"):
				a_opts = a_opts.duplicate(true)
				a_opts["treatments"] = a["treatments"]
			res = m9.armour.equip_piece(slot, String(a.get("body_slot", "torso")), String(a.get("construction", "con.brigandine")), String(a.get("material", "leather")), a_opts)
			if bool(res.get("ok", false)) and _session.has_method(&"sync_swim_armour_mass"):
				_session.call(&"sync_swim_armour_mass", slot)
		&"m9_armour_repair":  # theme-lint: ok (M9ArmourMaterials op id)
			res = m9.armour.repair_piece(slot, String(a.get("body_slot", "torso")), float(a.get("amount", 1.0)), bool(a.get("clear_dents", true)))
		&"m9_armour_soak":  # theme-lint: ok (M9ArmourMaterials op id)
			res = m9.armour.set_soak(slot, float(a.get("soak", 0.0)), String(a.get("liquid_name", "water")))
		&"m9_throw_flask":
			var arena_v: Variant = a.get("arena", null)
			var arena: M9SpellComposer.MatterArena = arena_v as M9SpellComposer.MatterArena if arena_v is M9SpellComposer.MatterArena else null
			if arena == null:
				arena = M9SpellComposer.MatterArena.new()
			var prof: Dictionary = a.get("brew_profile", a) if a.get("brew_profile") is Dictionary else a
			var imp_v: Variant = a.get("impact_cell", Vector3(6.0, 2.0, 6.0))
			var imp: Vector3 = imp_v if imp_v is Vector3 else Vector3(6.0, 2.0, 6.0)
			res = m9.alchemy_forge.throw_alchemical_flask(slot, arena, prof, imp)
		&"m9_alchemy_mode":
			res = m9.alchemy_forge.set_slot_mode(slot, String(a.get("mode", "standard")))
		&"consume_item":
			res = _consume_ledger_item(slot, m9.item_ledger, int(a.get("item_id", 0)), a)
		&"sell_crafted_item":
			res = _sell_ledger_item(slot, m9.item_ledger, int(a.get("item_id", 0)), a)
	_reconcile_slot_purse(slot)
	return res


func _remove_ledger_item(slot: int, led: ItemLedger, item_id: int) -> void:
	if led != null and led.is_slot_active(slot):
		led.remove_item(slot, item_id)


func _consume_ledger_item(slot: int, led: ItemLedger, item_id: int, args: Dictionary) -> Dictionary:
	if led == null or item_id <= 0:
		return {"ok": false, "error": "invalid_item_id"}
	var it: ItemModel = led.get_item(slot, item_id)
	if it == null:
		return {"ok": false, "error": "item_not_found"}
	var kind := String(it.template_kind).strip_edges().to_lower()
	if not (kind in ["dish", "drink", "potion", "meal", "tonic", "remedy"]) and not (GearCatalog.use_of(it) in ["bind", "light"]):
		return {"ok": false, "error": "item_not_consumable", "kind": kind}
	var liv_v: Variant = _session.get("livelihoods")
	var effect: Dictionary = {}
	var prof: Dictionary = it.craft_profile if it.craft_profile is Dictionary else {}
	var cond: Dictionary = it.condition if it.condition is Dictionary else {}
	if liv_v is LivelihoodsSession:
		var liv := liv_v as LivelihoodsSession
		if not liv.has_slot(slot):
			liv.on_join_slot(slot, 1000 + slot, _current_tick())
		var fresh_v: Variant = cond.get("freshness", "fresh")
		var fresh_state := str(fresh_v.get("state", "fresh")) if fresh_v is Dictionary else str(fresh_v)
		if kind in ["potion", "tonic", "remedy"]:
			var rem_id := String(args.get("remedy_id", "herbal_infusion"))
			effect = liv.needs_disease.apply_remedy(slot, rem_id, String(args.get("target_disease", "")), _current_tick(), _slot_settlement(slot))
		elif kind == "drink":
			effect = liv.needs_disease.drink_water(slot, float(prof.get("hydration", 45.0)), fresh_state != "spoiled", _current_tick(), _slot_settlement(slot))
		elif kind != "tool":
			var nutr := float(prof.get("nutrition", prof.get("kcal", maxf(8.0, GearCatalog.food_of(it))))) * SiteLoot.meal_k(led, slot)
			var spoiled := fresh_state == "spoiled"
			var buff: Dictionary = prof.get("buff", {}) if prof.get("buff") is Dictionary else {}
			var dish := TableRules.is_dish(it)
			var share := TableRules.food_share(led, it, _current_tick())
			if dish:                     # cloud W: a cooked dish: its own strength, and what the days have left of it
				spoiled = TableRules.spoilt(led, it, _current_tick())
				buff = TableRules.effect(led, it, _current_tick())
				nutr = GearCatalog.food_of(it) * share * SiteLoot.meal_k(led, slot)
			effect = liv.needs_disease.eat_meal(slot, nutr, spoiled, buff, _current_tick(), _slot_settlement(slot))
			if dish:
				effect["meal"] = {"food_share": share, "spoilt": spoiled, "line": (TableRules.word("spoilt_ate") + " " if spoiled else "") + TableRules.effect_line(buff)}
	_remove_ledger_item(slot, led, item_id)
	return {"ok": true, "consumed_item_id": item_id, "kind": kind, "effect": effect}


func _sell_ledger_item(slot: int, led: ItemLedger, item_id: int, args: Dictionary) -> Dictionary:
	if led == null or item_id <= 0:
		return {"ok": false, "error": "invalid_item_id"}
	var it: ItemModel = led.get_item(slot, item_id)
	if it == null:
		return {"ok": false, "error": "item_not_found"}
	var allow_fence := bool(args.get("via_fence", false))
	var stolen := (it.owner_of_record > 0 and it.holder_id > 0 and it.owner_of_record != it.holder_id) or bool(it.craft_spec.get("stolen", false))
	if stolen and not allow_fence:
		return {"ok": false, "error": "stolen_item_requires_fence", "item_id": item_id}
	if it.craft_spec.has(ItemTrade.MARK_KEY):      # lane N: let go cheap to be used (a warden's bow), not to be sold on
		return {"ok": false, "error": "marked_not_for_sale", "item_id": item_id}
	# Cloud W craft: an honest sale of a kind one of the town's craft buyers takes (smith, innkeeper, wise-woman) goes to
	# that buyer by the same bounded rules as the walked stations (town price band, glut, sales a day, the buyer's purse),
	# so the Crafting page is no unbounded way round them.
	if not allow_fence:
		var sc := StationCraft.of(_session)
		var st_id := StationCraft.station_for_kind(String(it.template_kind))
		if sc != null and st_id != "":
			var sold := sc.sell_item(_session, slot, st_id, item_id)
			if bool(sold.get("ok", false)):
				sold["payout_cp"] = int(sold.get("price_cp", 0))
				sold["via_fence"] = false
			return sold
	# One price for a thing everywhere (GearCatalog); a buyer pays a little over half, a fence less.
	var base_val := int(it.craft_profile.get("value_cp", GearCatalog.price_cp(it)))
	var mult := ItemTrade.FENCE_PAYS if allow_fence else ItemTrade.SHOP_PAYS
	var payout := maxi(1, int(round(float(base_val) * mult)))
	_remove_ledger_item(slot, led, item_id)
	var surf_v: Variant = _session.get("surfaces")
	if surf_v is ValleySurfaces and (surf_v as ValleySurfaces).has_player(slot):
		(surf_v as ValleySurfaces).credit_coin(slot, payout)
	return {"ok": true, "sold_item_id": item_id, "payout_cp": payout, "via_fence": allow_fence}


func _handle_codex(cmd: GameCommand) -> Dictionary:
	var cx_v: Variant = _session.call(&"ensure_codex", cmd.slot)
	if not (cx_v is WorldCodexModel):
		return {"ok": false, "error": "codex not initialized"}
	var cx := cx_v as WorldCodexModel
	var a: Dictionary = cmd.args
	var eid := String(a.get("entry_id", ""))
	if cmd.op == &"codex_discover_entry":
		return cx.discover_entry(cmd.slot, eid, String(a.get("source", "exploration")), _current_tick())
	return cx.toggle_bookmark(cmd.slot, eid, String(a.get("chapter", "")))


func _handle_lair(cmd: GameCommand) -> Dictionary:
	var lr_v: Variant = _session.call(&"ensure_lair_sim", cmd.slot)
	if not (lr_v is LairSim):
		return {"ok": false, "error": "lair_sim not initialized"}
	return (lr_v as LairSim).execute_command(cmd)


func _handle_boss(cmd: GameCommand) -> Dictionary:
	var bs_v: Variant = _session.call(&"ensure_boss_sim", cmd.slot)
	if not (bs_v is BossEncounterSim):
		return {"ok": false, "error": "boss_sim not initialized"}
	var bs := bs_v as BossEncounterSim
	var mapped_op := &"boss_challenge" if cmd.op == &"boss_engage" else cmd.op
	var m9_v: Variant = _session.get("m9_world")
	var led: ItemLedger = (m9_v as M9WorldState).item_ledger if m9_v is M9WorldState else null
	return bs.submit_command(cmd.slot, mapped_op, cmd.args, led)


func _handle_astronomy(cmd: GameCommand) -> Dictionary:
	var as_v: Variant = _session.call(&"ensure_astronomy_sim", cmd.slot)
	if not (as_v is AstronomyOmensSim):
		return {"ok": false, "error": "astronomy_sim not initialized"}
	var ast := as_v as AstronomyOmensSim
	if cmd.op == &"astro_advance":
		return ast.advance_ticks(maxi(60, int(cmd.args.get("delta_ticks", 1440))), String(cmd.args.get("weather", "")))
	return ast.execute_command(cmd)


func _handle_stables(cmd: GameCommand) -> Dictionary:
	var hs_v: Variant = _session.call(&"ensure_horsemanship", cmd.slot)
	if not (hs_v is HorsemanshipStablesSim):
		return {"ok": false, "error": "horsemanship_sim not initialized"}
	var hs := hs_v as HorsemanshipStablesSim
	var a: Dictionary = cmd.args
	var mid := int(a.get("mount_id", 0))
	match cmd.op:
		&"stables_acquire":
			var ov := _journey_overrides()
			if ov.has("travel.mounts") and not bool(ov["travel.mounts"]):
				return {"ok": false, "error": "mounts_disabled"}
			return hs.acquire_mount(cmd.slot, String(a.get("breed_id", "courser_swift")), String(a.get("mount_name", "")), a)
		&"stables_groom":   # the day's bound, shared with the Royal Stables' card (ValleySkillLessons "groom")
			var bl := ValleySkillLessons.of(_session)
			if bl != null and not bool(bl.bound_check(cmd.slot, "groom")["ok"]):
				return {"ok": false, "error": "already groomed today", "text": bl.refusal_line(cmd.slot, "groom")}
			var gr := hs.groom_mount(cmd.slot, mid)
			if bool(gr.get("ok", false)) and bl != null:
				bl.bound_take(cmd.slot, "groom", ValleySkillLessons.GROOM_MINUTES)
			return gr
		&"stables_feed":
			return hs.feed_mount(cmd.slot, mid, String(a.get("ration_type", "oat_bag")))
		&"stables_shoe":
			return hs.farrier_hot_shoe(cmd.slot, mid, String(a.get("shoe_type", "tempered_steel_shoes")))
		&"stables_barding":
			return hs.equip_barding(cmd.slot, mid, String(a.get("barding_tier", "leather_caparison")))
		_:
			return hs.issue_courier_voucher(cmd.slot, String(a.get("station_name", "Relay Post")), String(a.get("relay_breed", "courser_swift")), int(a.get("silver_fee", 15)))


func _handle_retinue(cmd: GameCommand) -> Dictionary:
	var rt_v: Variant = _session.call(&"ensure_retinue", cmd.slot)
	if not (rt_v is CompanionRetinueSim):
		return {"ok": false, "error": "retinue_sim not initialized"}
	var rt := rt_v as CompanionRetinueSim
	var a: Dictionary = cmd.args
	match cmd.op:
		&"retinue_formation":
			return rt.set_formation(cmd.slot, String(a.get("formation_id", "shield_wall")))
		&"retinue_banter":
			return rt.trigger_campfire_banter(cmd.slot, String(a.get("pair_id", "")))
		_:
			return rt.apply_player_deed(cmd.slot, String(a.get("deed_id", "helped_villager")), int(a.get("intensity_milli", 1000)))


func _handle_puzzle(cmd: GameCommand) -> Dictionary:
	var pz_v: Variant = _session.call(&"ensure_puzzle_engine", cmd.slot)
	if not (pz_v is DungeonPuzzleEngine):
		return {"ok": false, "error": "puzzle_engine not initialized"}
	var pz := pz_v as DungeonPuzzleEngine
	var a: Dictionary = cmd.args
	var act := String(a.get("action", "inspect_obelisk")).strip_edges().to_lower()
	match act:
		"inspect_obelisk":
			return pz.inspect_rune_obelisk(cmd.slot)
		"turn_rune_ring":
			return pz.turn_rune_ring(cmd.slot, int(a.get("ring_index", 0)), int(a.get("delta_steps", 1)))
		"ignite_brazier":
			return pz.ignite_brazier(cmd.slot)
		"rotate_mirror":
			return pz.rotate_mirror(cmd.slot, String(a.get("mirror_id", "mirror_a")), int(a.get("step_delta", 1)))
		"turn_sluice":
			return pz.turn_sluice_valve(cmd.slot, String(a.get("valve_id", "valve_in")), int(a.get("transfer_mm", 200)))
		"step_flagstone":
			return pz.step_flagstone(cmd.slot, String(a.get("stone_id", "stone_1")))
		_:
			return pz.inspect_acoustic_frieze(cmd.slot)


func _handle_institution_action(cmd: GameCommand) -> Dictionary:
	return _execute_m12_hub_action(
		cmd,
		"institution",
		&"ensure_institutions_hub",
		&"ensure_institution",
		&"institution_snapshot",
		"institutions_hub_unavailable",
		"invalid institution result"
	)


func _handle_enterprise_action(cmd: GameCommand) -> Dictionary:
	return _execute_m12_hub_action(
		cmd,
		"enterprise",
		&"ensure_enterprise_hub",
		&"ensure_enterprise",
		&"enterprise_snapshot",
		"enterprise_hub_unavailable",
		"invalid enterprise result"
	)


func _handle_civic_martial_action(cmd: GameCommand) -> Dictionary:
	return _execute_m12_hub_action(
		cmd,
		"system",
		&"ensure_civic_martial_hub",
		&"ensure_system",
		&"system_snapshot",
		"civic_martial_hub_unavailable",
		"invalid civic_martial result"
	)


func _handle_artisan_action(cmd: GameCommand) -> Dictionary:
	return _execute_m12_hub_action(
		cmd,
		"artisan",
		&"ensure_artisans_hub",
		&"ensure_artisan",
		&"artisan_snapshot",
		"artisans_hub_unavailable",
		"invalid artisan result"
	)


func _handle_agrarian_action(cmd: GameCommand) -> Dictionary:
	return _execute_m12_hub_action(
		cmd,
		"agrarian",
		&"ensure_agrarian_hub",
		&"ensure_agrarian",
		&"agrarian_snapshot",
		"agrarian_hub_unavailable",
		"invalid agrarian result"
	)


func _handle_court_spectacle_action(cmd: GameCommand) -> Dictionary:
	return _execute_m12_hub_action(
		cmd,
		"spectacle",
		&"ensure_court_spectacle_hub",
		&"ensure_spectacle",
		&"spectacle_snapshot",
		"court_spectacle_hub_unavailable",
		"invalid court_spectacle result"
	)


func _execute_m12_hub_action(
	cmd: GameCommand,
	sub_arg_key: String,
	session_ensure_method: StringName,
	hub_ensure_sub_method: StringName,
	hub_snapshot_method: StringName,
	unavailable_err: String,
	invalid_res_err: String
) -> Dictionary:
	var a: Dictionary = cmd.args
	var sub_id := String(a.get(sub_arg_key, "")).strip_edges().to_lower()
	var action_s := String(a.get("action", "")).strip_edges()
	var payload: Dictionary = (a.get("payload", {}) as Dictionary).duplicate(true) if a.get("payload") is Dictionary else {}
	if sub_id == "" or action_s == "":
		return {"ok": false, "error": "missing %s or action" % sub_arg_key}
	var hub_v: Variant = _session.call(session_ensure_method, cmd.slot)
	if hub_v == null or not (hub_v is Object) or not (hub_v as Object).has_method(&"execute_action"):
		return {"ok": false, "error": unavailable_err}
	var hub: Object = hub_v as Object
	_reconcile_slot_purse(cmd.slot)
	var ledger_coin_before := _read_ledger_coin(cmd.slot)
	var hub_coin_before: int = int(hub.call(&"slot_coin_cp", cmd.slot)) if hub.has_method(&"slot_coin_cp") else 0
	var sub_before := _read_m12_sub_coin(hub, cmd.slot, sub_id, hub_ensure_sub_method, hub_snapshot_method, true)
	var res: Variant = hub.call(&"execute_action", cmd.slot, sub_id, StringName(action_s), payload)
	if res is Dictionary:
		var out: Dictionary = (res as Dictionary).duplicate(false)
		var ledger_coin_after := _read_ledger_coin(cmd.slot)
		var hub_coin_after: int = int(hub.call(&"slot_coin_cp", cmd.slot)) if hub.has_method(&"slot_coin_cp") else hub_coin_before
		var sub_after := _read_m12_sub_coin(hub, cmd.slot, sub_id, &"", hub_snapshot_method, false)
		var ledger_delta := (ledger_coin_after - ledger_coin_before) if (ledger_coin_before >= 0 and ledger_coin_after >= 0) else 0
		var coin_before := int(sub_before["coin"]) if bool(sub_before["has"]) else hub_coin_before
		var coin_after := coin_before
		if bool(out.get("ok", false)):
			if bool(sub_before["has"]) and bool(sub_after["has"]) and int(sub_after["coin"]) != int(sub_before["coin"]):
				coin_before = int(sub_before["coin"])
				coin_after = int(sub_after["coin"])
			elif hub_coin_after != hub_coin_before:
				coin_before = hub_coin_before
				coin_after = hub_coin_after
			elif ledger_delta != 0:
				coin_before = ledger_coin_before
				coin_after = ledger_coin_after
		out["hub_coin_before_cp"] = coin_before
		out["hub_coin_after_cp"] = coin_after
		out["hub_coin_delta_cp"] = coin_after - coin_before
		if ledger_delta != 0:
			out["hub_ledger_coin_delta_cp"] = ledger_delta
		return out
	return {"ok": false, "error": invalid_res_err}


func _read_m12_sub_coin(
	hub: Object,
	slot: int,
	sub_id: String,
	ensure_sub_method: StringName,
	snapshot_method: StringName,
	allow_mount: bool
) -> Dictionary:
	if hub == null or slot < 0 or slot > 254:
		return {"has": false, "coin": 0}
	if allow_mount and ensure_sub_method != &"" and hub.has_method(ensure_sub_method):
		var valid_slot := (not hub.has_method(&"is_valid_slot")) or bool(hub.call(&"is_valid_slot", slot))
		if valid_slot:
			hub.call(ensure_sub_method, sub_id, slot)
	if snapshot_method != &"" and hub.has_method(snapshot_method):
		var snap_v: Variant = hub.call(snapshot_method, sub_id, slot, false)
		if snap_v is Dictionary and bool((snap_v as Dictionary).get("mounted", false)):
			var metrics_v: Variant = (snap_v as Dictionary).get("metrics", {})
			if metrics_v is Dictionary and (metrics_v as Dictionary).has("funds_cp"):
				return {"has": true, "coin": int((metrics_v as Dictionary)["funds_cp"])}
	return {"has": false, "coin": 0}


func _read_ledger_coin(slot: int) -> int:
	var m9: Variant = _session.get("m9_world")
	if not (m9 is M9WorldState):
		return -1
	var led: ItemLedger = (m9 as M9WorldState).item_ledger
	if led == null or not led.is_slot_active(slot):
		return -1
	return int(led.slot_state(slot).get("coin", 0))


# ------------------------------------------------------------------ Helpers

func _reconcile_slot_purse(slot: int) -> void:
	var p_v: Variant = _session.get("purse")
	if p_v is ValleyPurse:
		(p_v as ValleyPurse).reconcile(slot)


func _current_tick() -> int:
	return int(_session.call(&"_current_chronicle_tick"))


func _current_year() -> int:
	var ch: Variant = _session.get("chronicle")
	if ch is Object and (ch as Object).has_method(&"get_year"):
		return int((ch as Object).call(&"get_year"))
	return 100


func _slot_settlement(slot: int) -> int:
	var locs: Variant = _session.get("slot_locations")
	if locs is Dictionary and (locs as Dictionary).has(slot):
		return int((locs as Dictionary)[slot])
	return int(_session.get("active_settlement_id"))


func _journey_overrides() -> Dictionary:
	var gs: Variant = _session.get("game_session")
	if gs is GameSession:
		return (gs as GameSession).config_overrides
	return {}
