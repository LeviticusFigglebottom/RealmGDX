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

const ITEM_LEDGER_OPS: Array[StringName] = [
	&"forge_item", &"cook_dish", &"brew_potion", &"add_loot_hoard",
	&"equip_item", &"unequip_item", &"store_in_container", &"remove_from_container",
	&"add_container", &"wear_item", &"corrode_item", &"repair_item",
	&"name_item", &"record_slay", &"transfer_item", &"observe_npc_craft",
	&"assay_material", &"save_pattern", &"set_discovery_mode",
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

const REALM_DIRECTIVE_KINDS: Array[String] = [
	"raise_taxes", "lower_taxes", "make_peace", "muster", "build_wall",
]

var _session: Object = null          # ValleySession (duck-typed to avoid cyclic preload)
var last_results: Dictionary = {}    # player_slot: int -> Dictionary
var command_history: Array[Dictionary] = []


static func register_extra_ops() -> void:
	CommandOps.register(&"property_pay_upkeep", CommandOps.Route.SIM, [])
	CommandOps.register(&"needs_consume", CommandOps.Route.SIM, ["kind"])
	CommandOps.register(&"needs_rest", CommandOps.Route.SIM, ["hours"])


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
	last_results[slot] = res
	command_history.append({
		"slot": slot,
		"actor_id": cmd.actor_id,
		"op": String(op),
		"ok": bool(res.get("ok", false)),
	})
	if command_history.size() > 256:
		command_history.remove_at(0)


func _dispatch_internal(cmd: GameCommand) -> Dictionary:
	var slot := cmd.slot
	var op := cmd.op
	var a: Dictionary = cmd.args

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
		if dir_id in REALM_DIRECTIVE_KINDS:
			var desk: Object = _session.call(&"directive_desk")
			if desk == null:
				return {"ok": false, "error": "no directive desk"}
			return desk.call(&"issue", slot, dir_id) as Dictionary
		return _handle_progression(cmd)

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

	# 10. Fallback: canonical ValleySurfaces SIM commands (buy, sell, pay, rest, rent_room, work_shift, etc.)
	var surf: Variant = _session.get("surfaces")
	if surf is ValleySurfaces:
		var vsurf := surf as ValleySurfaces
		var r: Dictionary = vsurf.handle_sim_command(cmd)
		_reconcile_slot_purse(slot)
		return r
	return {"ok": false, "error": "unhandled sim op: %s" % String(op)}


# ------------------------------------------------------------------ Handlers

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
	var res: Dictionary = led.execute_command(exec_cmd)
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
		res = af.exotic_forge(cmd.slot, a)
	_reconcile_slot_purse(cmd.slot)
	return res


func _handle_progression(cmd: GameCommand) -> Dictionary:
	var prog_v: Variant = _session.get("progression")
	if not (prog_v is ProgressionWorld):
		return {"ok": false, "error": "progression not initialized"}
	var prog := prog_v as ProgressionWorld
	_reconcile_slot_purse(cmd.slot)
	prog.current_tick = _current_tick()
	# Enforce live JourneyKnobs on upkeep & companion cap before executing
	var ov: Dictionary = _journey_overrides()
	if ov.has("player.property_upkeep"):
		prog.property_deeds.configure_upkeep(float(ov["player.property_upkeep"]))
	if ov.has("player.companion_cap") and prog.companion_party.has_method(&"configure_cap"):
		prog.companion_party.call(&"configure_cap", int(ov["player.companion_cap"]))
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
	if not liv.has_slot(slot):
		liv.on_join_slot(slot, cmd.actor_id, _current_tick())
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
	var ov: Dictionary = _journey_overrides()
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
	var res: Dictionary = shp.execute_command(cmd)
	_reconcile_slot_purse(cmd.slot)
	return res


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
