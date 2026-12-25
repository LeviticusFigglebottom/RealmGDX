class_name WarSeaCardsModel
extends SessionCardsModel
## M8 card models, headless (Track 3b): sieges and walls, the bank, sea passage and the shipyard, for one player
## slot. Reads the valley's M8Session (hub_m8.civic), MaritimeShippingSim and ShipyardArmadaSim; acts only through
## ValleySession.submit_sim_command (SessionCardsModel.submit).
##
##   siege_card(settlement)  walls standing, under siege, breached: wall strength, breached sections, the engine.
##   bank_card()             this slot's deposits, loans and bounty.
##   voyage_card()           this slot's port, tickets, warrants and earnings at sea.
##   vessel_cards()          this slot's hulls in the yard: stage of build and hull strength.
## Each status is colour-blind safe (tone + mark + word).

func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func home_settlement() -> int:
	if session == null:
		return 0
	var locs: Variant = session.get(&"slot_locations")
	var fallback := int(session.get(&"active_settlement_id"))
	if locs is Dictionary:
		return int((locs as Dictionary).get(player_slot, fallback))
	return fallback


func _civic() -> M8EconomySiege:
	if session == null:
		return null
	if session.has_method(&"ensure_hub_models"):
		session.call(&"ensure_hub_models", player_slot)
	var m8: Variant = session.get(&"hub_m8")
	return (m8 as M8Session).civic if m8 is M8Session else null


## Walls and siege of `settlement_id` (0 = where this slot stands).
func siege_card(settlement_id: int = 0) -> Dictionary:
	var sid := settlement_id if settlement_id != 0 else home_settlement()
	var civic := _civic()
	var st_d: Dictionary = civic.get_siege_status(sid) if civic != null else {}
	if not bool(st_d.get("ok", false)):
		var c0 := card("siege.%d" % sid, t("card.siege.title"), [t("card.siege.unknown")], status("idle", "card.siege.unknown_short"), false,
			t("error.action.not_found"))
		c0["settlement_id"] = sid
		return c0
	var lines: Array = []
	var st := status("ready", "card.siege.at_peace")
	var hp := int(round(float(st_d.get("overall_hp_pct", 0.0))))
	if not bool(st_d.get("has_walls", false)):
		lines.append(t("card.siege.no_walls"))
		st = status("idle", "card.siege.no_walls_short")
	else:
		lines.append(t("card.siege.wall_strength", {"pct": hp}))
		var breached: Array = st_d.get("breached_sections", [])
		if not breached.is_empty():
			lines.append(tp("card.siege.breaches", breached.size()))
	if bool(st_d.get("under_siege", false)):
		var eng := String(st_d.get("active_engine", ""))
		var eng_row: Dictionary = M8EconomySiege.SIEGE_ENGINES.get(eng, {})
		if not eng_row.is_empty():
			lines.append(t("card.siege.engine", {"engine": String(eng_row.get("label", eng))}))
		st = status("critical", "card.siege.breached") if bool(st_d.get("wall_breached", false)) else status("warning", "card.siege.besieged")
	elif bool(st_d.get("wall_breached", false)):
		st = status("caution", "card.siege.needs_repair")
	var c := card("siege.%d" % sid, t("card.siege.title"), lines, st, true)
	c["settlement_id"] = sid
	c["wall_pct"] = hp
	c["under_siege"] = bool(st_d.get("under_siege", false))
	c["actions"] = ["wall_repair"] if bool(st_d.get("has_walls", false)) else []
	return c


func bank_card() -> Dictionary:
	var civic := _civic()
	var b: Dictionary = civic.get_slot_bank_state(player_slot) if civic != null else {}
	var dep := int(floor(float(b.get("total_deposits", 0.0))))
	var loans: Array = b.get("loans", [])
	var bounty := int(b.get("total_bounty", 0))
	var lines: Array = [t("card.bank.deposits", {"amount": dep}), tp("card.bank.loans", loans.size())]
	var st := status("ready", "card.bank.in_good_standing")
	if bounty > 0:
		lines.append(t("card.bank.bounty", {"amount": bounty}))
		st = status("warning", "card.bank.wanted")
	elif not loans.is_empty():
		st = status("info", "card.bank.owing")
	var c := card("bank", t("card.bank.title"), lines, st, civic != null)
	c["deposits"] = dep
	c["loans"] = loans.size()
	c["bounty"] = bounty
	return c


func _maritime() -> MaritimeShippingSim:
	if session == null or not session.has_method(&"ensure_maritime_sim"):
		return null
	var m: Variant = session.call(&"ensure_maritime_sim", player_slot)
	return m as MaritimeShippingSim if m is MaritimeShippingSim else null


func voyage_card() -> Dictionary:
	var mar := _maritime()
	var s: Dictionary = mar.get_slot_state(player_slot) if mar != null else {}
	var tickets: Array = s.get("ferry_tickets", []) if s.get("ferry_tickets") is Array else []
	var warrants_v: Variant = s.get("warrants", [])  # theme-lint: ok (MaritimeShippingSim slot field)
	var warrants := (warrants_v as Array).size() if warrants_v is Array else ((warrants_v as Dictionary).size() if warrants_v is Dictionary else 0)
	var earned := int(s.get("legitimate_profit_cp", 0)) + int(s.get("escort_payouts_cp", 0)) + int(s.get("salvage_value_cp", 0))
	var lines: Array = [tp("card.voyage.tickets", tickets.size()), t("card.voyage.earned", {"amount": earned})]
	var st := status("ready", "card.voyage.free_to_sail")
	if warrants > 0:
		lines.append(tp("card.voyage.wanted_count", warrants))
		st = status("warning", "card.voyage.wanted")
	var c := card("voyage", t("card.voyage.title"), lines, st, mar != null, "" if mar != null else t("error.action.not_ready"))
	c["tickets"] = tickets.size()
	c["wanted"] = warrants
	return c


func _shipyard() -> ShipyardArmadaSim:
	if session == null or not session.has_method(&"ensure_shipyard_sim"):
		return null
	var y: Variant = session.call(&"ensure_shipyard_sim", player_slot)
	return y as ShipyardArmadaSim if y is ShipyardArmadaSim else null


## This slot's hulls, sorted by id: stage of build and hull strength.
func vessel_cards() -> Array:
	var out: Array = []
	var yard := _shipyard()
	if yard == null:
		return out
	var s := yard.get_slot_state(player_slot)
	var ids: Array = (s.get("vessel_ids", []) as Array).duplicate()
	ids.sort()
	for vid_v: Variant in ids:
		var v := yard.get_vessel(int(vid_v))
		if v.is_empty():
			continue
		var stage := String(v.get("stage", "keel_laid"))
		var sidx := maxi(0, ShipyardArmadaSim.STAGE_ORDER.find(stage))
		var hp := float(v.get("hull_hp", 0.0))
		var max_hp := maxf(1.0, float(v.get("max_hull_hp", 1.0)))
		var pct := int(round(100.0 * clampf(hp / max_hp, 0.0, 1.0)))
		var launched := stage == ShipyardArmadaSim.STAGE_ORDER[ShipyardArmadaSim.STAGE_ORDER.size() - 1]
		var lines: Array = [
			t("card.vessel.stage", {"step": sidx + 1, "steps": ShipyardArmadaSim.STAGE_ORDER.size(), "stage": t("card.vessel.stage.%s" % stage)}),
		]
		if launched:
			lines.append(t("card.vessel.hull", {"pct": pct}))
		var st := status("info", "card.vessel.building")
		if launched:
			st = status("active", "card.vessel.afloat") if pct > 50 else (status("warning", "card.vessel.damaged") if pct > 20 else status("critical", "card.vessel.sinking"))
		var c := card("vessel.%d" % int(vid_v), String(v.get("vessel_label", t("card.vessel.untitled"))), lines, st, true)
		c["vessel_id"] = int(vid_v)
		c["stage_index"] = sidx
		c["hull_pct"] = pct
		c["actions"] = ["shipyard_careen_refit"] if launched else ["shipyard_advance_or_launch"]
		out.append(c)
	return out


func snapshot() -> Dictionary:
	return {
		"slot": player_slot,
		"siege": siege_card(),
		"bank": bank_card(),
		"voyage": voyage_card(),
		"vessels": vessel_cards(),
	}
