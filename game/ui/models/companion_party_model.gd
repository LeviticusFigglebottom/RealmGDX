class_name CompanionPartyModel
extends SessionCardsModel
## M7 Companion Party Model, headless (Party of up to `player.companion_cap`, 8-axis traits, approval & perks).
##
## Binds live to `ValleySession.progression.companion_party` and submits `recruit_companion`,
## `dismiss_companion`, and `companion_order` strictly over `ValleySession.submit_sim_command()`.

const FORMAT := "realm-companion-party-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func _party() -> CompanionParty:
	if session == null:
		return null
	var prog: Variant = session.get(&"progression")
	return (prog as ProgressionWorld).companion_party if prog is ProgressionWorld else null


func _approval_tier(score: int) -> Array:
	if score >= CompanionParty.LOYAL_THRESHOLD:
		return ["ready", "companion.approval.loyal"]
	if score >= CompanionParty.WARM_THRESHOLD:
		return ["active", "companion.approval.warm"]
	if score <= CompanionParty.BROKEN_THRESHOLD:
		return ["critical", "companion.approval.broken"]
	if score <= CompanionParty.STRAINED_THRESHOLD:
		return ["warning", "companion.approval.strained"]
	return ["info", "companion.approval.neutral"]


func summary_card() -> Dictionary:
	var cp := _party()
	if cp == null:
		return card("companion.summary", t("companion.title"), [t("error.action.not_ready")], status("idle"), false)
	var roster := cp.get_party(player_slot)
	var cap := cp.companion_cap
	var lines: Array = [t("companion.size_line", {"count": roster.size(), "cap": cap})]
	if roster.is_empty():
		lines.append(t("companion.empty"))
	var st := status("active", "companion.in_party") if not roster.is_empty() else status("idle")
	var c := card("companion.summary", t("companion.title"), lines, st, true)
	c["count"] = roster.size()
	c["cap"] = cap
	return c


func party_cards() -> Array:
	var out: Array = []
	var cp := _party()
	if cp == null:
		return out
	var perks_by_id := {}
	for pk_v: Variant in cp.get_active_loyalty_perks(player_slot):
		if pk_v is Dictionary:
			perks_by_id[String((pk_v as Dictionary).get("companion_id", ""))] = String((pk_v as Dictionary).get("perk_name", ""))
	for m: Dictionary in cp.get_party(player_slot):
		var cid := String(m.get("companion_id", ""))
		var score := int(m.get("approval", 0))
		var tier := _approval_tier(score)
		var ord := String(m.get("order", "follow"))
		var ord_txt := t("companion.order.%s" % ord) if strings.has_key("companion.order.%s" % ord) else ord
		var lines: Array = [
			t("companion.approval_score", {"score": score}),
			t("companion.order_line", {"order": ord_txt}),
		]
		var tw := _trait_summary(m.get("traits", {}))
		if tw != "":
			lines.append(t("companion.traits_line", {"traits": tw}))
		if perks_by_id.has(cid) and String(perks_by_id[cid]) != "":
			lines.append(t("companion.perk_line", {"perk": String(perks_by_id[cid])}))
		var c := card(
			"companion.active.%s" % cid,
			String(m.get("name", cid)),
			lines,
			status(String(tier[0]), String(tier[1])),
			true
		)
		c["companion_id"] = cid
		c["approval"] = score
		c["order"] = ord
		out.append(c)
	return out


func recruit_cards() -> Array:
	var out: Array = []
	var cp := _party()
	if cp == null:
		return out
	var active_ids := {}
	for m: Dictionary in cp.get_party(player_slot):
		active_ids[String(m.get("companion_id", ""))] = true
	var departed := cp.get_departed(player_slot)
	var full := active_ids.size() >= cp.companion_cap
	var ids := cp.catalog.keys()
	ids.sort()
	for id_v: Variant in ids:
		var cid := String(id_v)
		if active_ids.has(cid):
			continue
		var tmpl: Dictionary = cp.catalog[cid]
		# Every notable the Chronicle knows is in the catalogue; a ruler, an heir or a child does not take to the road
		# with a stranger, so the page does not offer them.
		if String(tmpl.get("archetype", "")) in ["ruler", "heir", "child"]:
			continue
		var left := departed.has(cid)
		var lines: Array = []
		var tw := _trait_summary(tmpl.get("traits", {}))
		if tw != "":
			lines.append(t("companion.traits_line", {"traits": tw}))
		var st := status("ready", "companion.recruitable")
		var why := ""
		if left:
			st = status("blocked", "companion.departed")
			why = t("companion.departed")
		elif full:
			st = status("blocked", "companion.full")
			why = t("companion.full")
		var c := card(
			"companion.recruit.%s" % cid,
			String(tmpl.get("name", cid)),
			lines,
			st,
			(not left) and (not full),
			why
		)
		c["companion_id"] = cid
		out.append(c)
	return out


func recruit(companion_id: String) -> Dictionary:
	return submit("recruit_companion", {"companion_id": companion_id})


func dismiss(companion_id: String) -> Dictionary:
	return submit("dismiss_companion", {"companion_id": companion_id})


func order(order_id: String, target_companion_id: String = "") -> Dictionary:
	var args := {"order": order_id}
	if target_companion_id != "":
		args["companion_id"] = target_companion_id
	return submit("companion_order", args)


func banter_lines() -> Array:
	var cp := _party()
	return cp.get_banter_log(player_slot).duplicate(true) if cp != null else []


func snapshot() -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"summary": summary_card(),
		"party": party_cards(),
		"recruitable": recruit_cards(),
		"banter": banter_lines(),
	}


static func _trait_summary(traits_v: Variant) -> String:
	if not (traits_v is Dictionary):
		return ""
	var pairs: Array = []
	for ax: String in CompanionParty.TRAIT_AXES:
		var v := int((traits_v as Dictionary).get(ax, 0))
		if abs(v) >= 25:
			pairs.append([abs(v), ax])
	pairs.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) > int(b[0])
		return String(a[1]) < String(b[1]))
	var words: Array[String] = []
	for p: Array in pairs.slice(0, 2):
		words.append(String(p[1]))
	return ", ".join(words)
