class_name WarBandModel
extends SessionCardsModel
## P5 Personal-Scale RTS War Band Model, headless (<= 20 sworn retainers + companions, shoutable orders).
##
## Binds to `ValleySession.ensure_war_band(player_slot)` and routes all actions strictly through
## `ValleySession.submit_sim_command()` (`valley_warband_hire`, `valley_warband_order`,
## `valley_warband_dismiss`, `valley_warband_muster`) so every verb runs on `CommandBus` with one purse.

const FORMAT := "realm-war-band-model/1"
const ORDER_IDS: Array[String] = ["follow", "hold", "charge", "fall_back"]


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func _band() -> WarBand:
	if session == null or not session.has_method(&"ensure_war_band"):
		return null
	var b: Variant = session.call(&"ensure_war_band", player_slot)
	return b as WarBand if b is WarBand else null


func summary_card() -> Dictionary:
	var b := _band()
	if b == null:
		return card("warband.summary", t("warband.title"), [t("error.action.not_ready")], status("idle"), false)
	var s := b.summary(player_slot)
	var liv := int(s.get("members", b.living(player_slot).size()))
	var cap := int(s.get("cap", b.cap_for(player_slot)))
	var ord := String(s.get("order", "follow"))
	var mstate := String(s.get("morale_state", "steady"))
	var m_tone := "ready"
	if mstate == "wavering":
		m_tone = "caution"
	elif mstate == "broken" or mstate == "routed":
		m_tone = "critical"
	var ord_label := t("warband.order.%s" % ord) if strings.has_key("warband.order.%s" % ord) else ord
	var lines: Array = [
		t("warband.size_line", {"living": liv, "cap": cap}),
		t("warband.rank_cap_line", {"cap": cap}),
		t("warband.order_active", {"order": ord_label}),
		t("warband.record_line", {"kills": int(s.get("kills", 0)), "losses": int(s.get("losses", 0))}),
		purse_line(),
	]
	if liv == 0:
		lines.append(t("warband.empty"))
	var st_key := "warband.morale.%s" % mstate if strings.has_key("warband.morale.%s" % mstate) else "warband.morale.steady"
	var c := card("warband.summary", t("warband.title"), lines, status(m_tone, st_key), true)
	c["living"] = liv
	c["cap"] = cap
	c["order"] = ord
	c["morale_state"] = mstate
	c["morale_milli"] = b.morale_milli(player_slot)
	return c


func order_cards() -> Array:
	var out: Array = []
	var b := _band()
	var active_ord := b.order_of(player_slot) if b != null else "follow"
	var has_troops := b != null and not b.living(player_slot).is_empty()
	for oid: String in ORDER_IDS:
		var sel := oid == active_ord
		var c := card(
			"warband.order.%s" % oid,
			t("warband.order.%s" % oid),
			[],
			status("active", "journey.chosen") if sel else status("ready" if has_troops else "idle"),
			has_troops
		)
		c["order"] = oid
		c["selected"] = sel
		out.append(c)
	return out


func hire_cards() -> Array:
	var out: Array = []
	var b := _band()
	var full := b == null or b.living(player_slot).size() >= b.cap_for(player_slot)
	for kv: Variant in WarBandData.retainer_kinds():
		if not (kv is Dictionary):
			continue
		var k: Dictionary = kv
		var kid := String(k.get("id", ""))
		var cost := int(k.get("hire_cost", k.get("cost_cp", 35)))
		var pv := price_preview(cost)
		var can_hire := (not full) and bool(pv["affordable"])
		var st := status("ready", "warband.hire.ready")
		var why := ""
		if full:
			st = status("blocked", "warband.hire.full")
			why = t("warband.hire.full")
		elif not bool(pv["affordable"]):
			st = status("blocked", "card.short_of_funds")
			why = t("error.action.short_of_funds")
		var c := card(
			"warband.hire.%s" % kid,
			String(k.get("label", kid.capitalize())),
			[String(pv["text"])],
			st,
			can_hire,
			why
		)
		c["kind"] = kid
		c["price"] = pv
		out.append(c)
	return out


func member_cards() -> Array:
	var out: Array = []
	var b := _band()
	if b == null:
		return out
	for mv: Variant in b.members(player_slot):
		if not (mv is Dictionary):
			continue
		var m: Dictionary = mv
		var mid := String(m.get("id", ""))
		var alive := bool(m.get("alive", true))
		var hp_pct := int(round(100.0 * float(m.get("hp", 100.0)) / maxf(1.0, float(m.get("max_hp", 100.0)))))
		var tag := t("warband.member.companion_tag") if String(m.get("source", "")) == "companion" else t("warband.member.retainer_tag")
		var c := card(
			"warband.member.%s" % mid,
			String(m.get("name", mid)),
			[tag, t("warband.member.hp_line", {"hp": clampi(hp_pct, 0, 100)})],
			status("ready", "warband.member.living") if alive else status("blocked", "warband.member.down"),
			alive
		)
		c["member_id"] = mid
		c["alive"] = alive
		out.append(c)
	return out


func hire(kind: String) -> Dictionary:
	return submit("valley_warband_hire", {"kind": kind})


func shout(order_id: String) -> Dictionary:
	return submit("valley_warband_order", {"order": order_id})


func dismiss(member_id: String) -> Dictionary:
	return submit("valley_warband_dismiss", {"member": member_id})


func muster() -> Dictionary:
	return submit("valley_warband_muster", {})


func snapshot() -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"summary": summary_card(),
		"orders": order_cards(),
		"hire": hire_cards(),
		"members": member_cards(),
	}
