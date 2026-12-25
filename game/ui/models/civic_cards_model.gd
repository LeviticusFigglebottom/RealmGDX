class_name CivicCardsModel
extends SessionCardsModel
## M7 card models, headless (Track 3b): forging, cooking, property, council and realm directives for one player slot.
## Reads a live ValleySession (duck-typed: purse, progression, directive_desk(), submit_sim_command) and acts only
## through ValleySession.submit_sim_command, so every verb goes over the CommandBus with this slot's sequence and
## the one purse (ValleyPurse) is reconciled after it.
##
##   property_cards()   deeds for sale (price against this slot's purse, standing needed; only a house with a door in the
##                      walked town, ValleyHomes: the roll also names dwellings that stand nowhere) and this slot's own deeds
##                      (upkeep, arrears, hearth), each a card with a colour-blind-safe status.
##   council_cards()    each faction: this slot's rank and standing, the verbs it has unlocked, the open motions.
##   directive_cards()  the realm decrees (DirectiveDesk.options) with the refusal in the player's words.
##   craft_card(op, spec) the card for a forge or cook order before it is sent.
##   submit(op, args)   sends the verb; {ok, message, funds_before, funds_after, funds_delta, error}.
##
## Raw backend errors never reach the player: they are sorted into `error.action.*` (UiPanelModel.error_message)
## and the raw text stays in `error.detail`.

const CRAFT_OPS := {"forge_item": "forge", "cook_dish": "cook", "brew_potion": "brew", "craft": "craft"}  # theme-lint: ok (CommandOps op ids)

func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ property

func _deeds() -> PropertyDeeds:
	if session == null:
		return null
	var prog: Variant = session.get(&"progression")
	return (prog as ProgressionWorld).property_deeds if prog is ProgressionWorld else null


## {for_sale: [card...], owned: [card...]}, each sorted by building id.
func property_cards() -> Dictionary:
	var sale: Array = []
	var owned: Array = []
	var pd := _deeds()
	if pd == null:
		return {"for_sale": sale, "owned": owned}
	var homes := ValleyHomes.of(session)
	var ids := pd.properties.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for id_v: Variant in ids:
		var p: Dictionary = pd.properties[id_v]
		var bid := int(p.get("building_id", id_v))
		var title := RegEx.create_from_string("\\s*#\\d+$").sub(String(p.get("label", t("card.property.untitled"))), "")   # the building's number is the register's
		if int(p.get("owner_slot", -1)) == player_slot:
			var arrears := int(p.get("tax_arrears_cp", 0))
			var upkeep := int(round(float(p.get("upkeep_cp", 0)) * pd.property_upkeep_mult))
			var lines: Array = [t("card.property.upkeep", {"cost": upkeep})]
			if arrears > 0:
				lines.append(t("card.property.arrears", {"cost": arrears}))
			if bool(p.get("hearth_home", false)):
				lines.append(t("card.property.hearth"))
			var tax := String(p.get("tax_status", "current"))
			var st := status("ready", "card.property.tax_current")
			if tax == "delinquent":
				st = status("blocked", "card.property.tax_delinquent")
			elif tax == "due" or arrears > 0:
				st = status("caution", "card.property.tax_due")
			var c := card("property.%d" % bid, title, lines, st, true)
			c["building_id"] = bid
			c["actions"] = ["property_pay_upkeep", "set_hearth_home", "stash_deposit"]
			owned.append(c)
		elif int(p.get("owner_slot", -1)) < 0 and bool(p.get("available_for_sale", false)) and homes != null and not homes.house_by_bid(bid).is_empty():
			var price := int(p.get("deed_value", 0))
			var pv := price_preview(price)
			var lines2: Array = [String(pv["text"]), t("card.property.condition", {"condition": t("card.property.condition.%s" % String(p.get("condition", "new")))})]
			var need := int(p.get("min_standing", 0))
			if need > 0:
				lines2.append(t("card.property.needs_standing", {"standing": need}))
			var ruined := String(p.get("condition", "")) == "ruined"
			var st2 := status("ready", "card.property.for_sale")
			var reason := ""
			if not bool(pv["affordable"]):
				st2 = status("blocked", "card.short_of_funds")
				reason = t("error.action.short_of_funds")
			elif ruined:
				st2 = status("blocked", "card.property.condition.ruined")
				reason = t("card.property.ruined")
			var c2 := card("property.%d" % bid, title, lines2, st2, bool(pv["affordable"]) and not ruined, reason)
			c2["building_id"] = bid
			c2["price"] = pv
			c2["actions"] = ["purchase_property"]
			sale.append(c2)
	return {"for_sale": sale, "owned": owned}


# ------------------------------------------------------------------ council

func _factions() -> FactionLedger:
	if session == null:
		return null
	var prog: Variant = session.get(&"progression")
	return (prog as ProgressionWorld).faction_ledger if prog is ProgressionWorld else null


## One card per faction (sorted by id): rank, standing, unlocked verbs, open motions this slot may vote on.
## Rank is given at the realm's hall, with its oath and dues (cloud X rank): the page says where it is and what it asks.
## Without a hall (a model alone) the op goes as before.
func seek_promotion(faction_id: String) -> Dictionary:
	var prog: Variant = session.get(&"progression") if session != null else null
	var fl: FactionLedger = (prog as ProgressionWorld).faction_ledger if prog is ProgressionWorld else null
	if fl == null or not fl.hall_fn.is_valid():
		return submit("promote_rank", {"faction": faction_id})
	var said: Dictionary = fl.hall_fn.call(player_slot, faction_id)
	return {"ok": false, "message": String(said.get("text", "")), "funds_before": coin(), "funds_after": coin(), "funds_delta": 0,
		"error": {"text": String(said.get("text", ""))}, "result": said}


func council_cards() -> Array:
	var out: Array = []
	var fl := _factions()
	if fl == null or not fl.has_slot(player_slot):
		return out
	var ids := fl.factions.keys()
	ids.sort()
	for fid_v: Variant in ids:
		var fid := String(fid_v)
		var rep := fl.get_faction_rep(player_slot, fid)
		if rep.is_empty():
			continue
		var ridx := clampi(int(rep.get("rank_index", 0)), 0, FactionLedger.RANK_LADDER.size() - 1)
		var rank_id := String(FactionLedger.RANK_LADDER[ridx]["id"])
		var verbs := fl.get_unlocked_rank_verbs(player_slot, fid)
		var motions: Array = []
		var ms: Dictionary = (fl.factions[fid] as Dictionary).get("motions", {})
		var mk := ms.keys()
		mk.sort()
		for mid_v: Variant in mk:
			var m: Dictionary = ms[mid_v]
			if String(m.get("status", "")) != "open":
				continue
			var voted := (m.get("player_votes", {}) as Dictionary).has(str(player_slot))
			motions.append({
				"motion_id": String(mid_v),
				"title": String(m.get("title", "")),
				"voted": voted,
				"status": status("idle", "card.council.voted") if voted else status("info", "card.council.open"),
			})
		var lines: Array = [
			t("card.council.rank", {"rank": t("card.council.rank.%s" % rank_id)}),
			t("card.council.standing", {"standing": int(rep.get("standing", 0))}),
			tp("card.council.verbs", verbs.size()),
		]
		var can_propose := "sponsor_decree" in verbs
		var st := status("ready", "card.council.may_propose") if can_propose else status("idle", "card.council.member")
		var c := card("council.%s" % fid, String((fl.factions[fid] as Dictionary).get("name", fid)), lines, st, true)
		c["faction_id"] = fid
		c["rank_index"] = ridx
		c["verbs"] = verbs
		c["motions"] = motions
		c["can_propose"] = can_propose
		out.append(c)
	return out


# ------------------------------------------------------------------ directives

## One card per realm decree, in the desk's order.
func directive_cards() -> Array:
	var out: Array = []
	if session == null or not session.has_method(&"directive_desk"):
		return out
	var desk: Object = session.call(&"directive_desk")
	if desk == null:
		return out
	for o_v: Variant in desk.call(&"options", player_slot):
		var o: Dictionary = o_v
		var did := String(o.get("id", ""))
		var enabled := bool(o.get("enabled", false))
		var why := String(o.get("reason", ""))
		var reason := ""
		if not enabled:
			reason = t("directive.reason.%s" % why) if strings.has_key("directive.reason.%s" % why) else String(error_message(why)["text"])
		var st := status("ready", "card.directive.may_issue") if enabled else status("blocked", "card.directive.refused")
		# A decree with a target ("declare_war:<town>") is worded by its kind and names the realm it is aimed at.
		var kind := DirectiveDesk.kind_of(did)
		var title := t("directive.kind.%s" % kind)
		var hint := t("directive.hint.%s" % kind)
		if String(o.get("realm_name", "")) != "":
			title = t("directive.target.%s" % kind, {"realm": String(o["realm_name"])})
			hint = t("directive.target_hint.%s" % kind, {"town": String(o.get("town_name", ""))})
		var lines: Array = [hint]
		if int(o.get("cost", 0)) > 0:      # the sum the Chronicle takes for it (DirectiveDesk.options)
			lines.append(t("card.directive.cost", {"cost": int(o["cost"])}))
		var c := card("directive.%s" % did, title, lines, st, enabled, reason)
		c["directive"] = did
		c["reason_code"] = why
		out.append(c)
	return out


# ------------------------------------------------------------------ crafting

## The card for a forge / cook / brew order before it goes: the station, the inputs and what it costs.
func craft_card(op: String, spec: Dictionary) -> Dictionary:
	var kind := String(CRAFT_OPS.get(op, "craft"))
	var inputs: Array = spec.get("inputs", [])
	var proc: Dictionary = spec.get("process", {}) if spec.get("process") is Dictionary else {}
	var station := String(spec.get("station", proc.get("station", "")))
	var lines: Array = [tp("card.craft.inputs", inputs.size())]
	if station != "":
		lines.append(t("card.craft.station", {"station": station.trim_prefix("st.").capitalize()}))
	var fee := int(spec.get("fee_cp", 0))
	var ok := true
	var reason := ""
	var st := status("ready", "card.craft.ready")
	if fee > 0:
		var pv := price_preview(fee)
		lines.append(String(pv["text"]))
		ok = bool(pv["affordable"])
		if not ok:
			st = status("blocked", "card.short_of_funds")
			reason = t("error.action.short_of_funds")
	if inputs.is_empty() and op != "craft":
		ok = false
		st = status("blocked", "card.craft.no_inputs")
		reason = t("card.craft.no_inputs")
	var c := card("craft.%s" % kind, t("card.craft.%s" % kind), lines, st, ok, reason)
	c["op"] = op
	return c


func snapshot() -> Dictionary:
	return {
		"slot": player_slot,
		"funds": coin(),
		"property": property_cards(),
		"council": council_cards(),
		"directives": directive_cards(),
	}
