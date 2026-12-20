class_name RealmCourtSpectacleModel
extends SessionCardsModel
## Headless 31st Panel Model: Realm Court, Sanctuary & Spectacle Hub (final 9 standalone M12
## court luxury, highlands sanctuary, fauna ecology & civic spectacle simulation engines).
##
## Binds live (duck-typed, null-safe) to either:
##   - `ValleySession` exposing `court_spectacle_hub` / `ensure_court_spectacle_hub(player_slot)`
##     + `submit_sim_command(player_slot, &"court_spectacle_action", ...)`
##   - A direct `RealmCourtSpectacleHub` instance in standalone unit-test mode
##
## G-34 / G-35 compliant:
##   - Zero hardcoded player-facing English prose or fantasy theme nouns
##     (all copy via `UiStrings.t("panel.court_spectacle.*")`)
##   - Every card carries colour-blind-safe `{id, tone, mark, word}` status descriptors
##   - MULTIPLAYER_READY: strictly per `player_slot`, zero Nodes, zero Controls,
##     zero singletons, zero raw RNG

const _HubT = preload("res://world/court_spectacle/realm_court_spectacle_hub.gd")

const PANEL_ID := "court_spectacle"
const FORMAT := "realm-court-spectacle-model/1"

var selected_category: String = "all"
var selected_spectacle_id: String = ""


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ panel identity

func panel_id() -> String:
	return PANEL_ID


func format_id() -> String:
	return FORMAT


# ------------------------------------------------------------------ selection state

func select_category(cat: String) -> String:
	var clean := cat.strip_edges().to_lower()
	if clean in _HubT.CATEGORY_IDS:
		selected_category = clean
	else:
		selected_category = "all"
	return selected_category


func select_spectacle(spectacle_id: String) -> String:
	var clean := spectacle_id.strip_edges().to_lower()
	if clean == "" or _HubT.is_valid_spectacle(clean):
		selected_spectacle_id = clean
	return selected_spectacle_id


# ------------------------------------------------------------------ backend readers (duck-typed & null-safe)

func _hub() -> _HubT:
	if session == null:
		return null
	if session is _HubT:
		return session as _HubT
	var h_v: Variant = session.get(&"court_spectacle_hub")
	if h_v == null and session.has_method(&"ensure_court_spectacle_hub"):
		h_v = session.call(&"ensure_court_spectacle_hub", player_slot)
	return h_v as _HubT if h_v is _HubT else null


func coin() -> int:
	if session == null:
		return 0
	if session is _HubT:
		return (session as _HubT).slot_coin_cp(player_slot)
	return super.coin()


func _verb_labels_for(spectacle_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for op_s: String in _HubT.verbs_for(spectacle_id):
		out.append({
			"op": op_s,
			"label": t("panel.court_spectacle.verb.%s" % op_s),
		})
	return out


func _verb_summary_text(verb_entries: Array[Dictionary]) -> String:
	var labels: PackedStringArray = PackedStringArray()
	for entry: Dictionary in verb_entries:
		labels.append(String(entry.get("label", "")))
	return ", ".join(labels)


func _metric_line(spectacle_id: String, metrics: Dictionary) -> String:
	match spectacle_id:
		"royal_banquet":  # theme-lint: ok (canonical id)
			return t("panel.court_spectacle.metric.%s" % spectacle_id, {
				"halls": int(metrics.get("halls_count", 0)),
				"lots": int(metrics.get("spicery_lots", 0)),
				"roasts": int(metrics.get("roasts_golden", 0)),
				"feasts": int(metrics.get("banquets_completed", 0)),
			})
		"textile_sumptuary":
			return t("panel.court_spectacle.metric.%s" % spectacle_id, {
				"halls": int(metrics.get("halls_count", 0)),
				"dyes": int(metrics.get("dye_units", 0)),
				"bolts": int(metrics.get("dyed_bolts", 0)),
				"tapestries": int(metrics.get("tapestries_count", 0)),
			})
		"stables_falconry":
			return t("panel.court_spectacle.metric.%s" % spectacle_id, {
				"estates": int(metrics.get("estates_count", 0)),
				"companions": int(metrics.get("companions_count", 0)),
				"bred": int(metrics.get("companions_bred", 0)),
				"wins": int(metrics.get("derby_wins", 0)),
			})
		"amber_coral":
			return t("panel.court_spectacle.metric.%s" % spectacle_id, {
				"sites": int(metrics.get("sites_count", 0)),
				"amber": int(metrics.get("raw_amber", 0)),
				"coral": int(metrics.get("coral_branches", 0)),
				"baths": int(metrics.get("baths_clarified", 0)),
			})
		"alpine_hospice":
			return t("panel.court_spectacle.metric.%s" % spectacle_id, {
				"passes": int(metrics.get("passes_count", 0)),
				"trains": int(metrics.get("trains_completed", 0)),
				"packs": int(metrics.get("packs_delivered", 0)),
				"pilgrims": int(metrics.get("pilgrims_saved", 0)),
			})
		"thermal_bathhouse":
			return t("panel.court_spectacle.metric.%s" % spectacle_id, {
				"sites": int(metrics.get("sites_count", 0)),
				"sessions": int(metrics.get("pool_sessions", 0)),
				"infusions": int(metrics.get("hygiene_infusions", 0)),
				"flasks": int(metrics.get("flasks_bottled", 0)),
			})
		"fauna_ecology":
			return t("panel.court_spectacle.metric.%s" % spectacle_id, {
				"herds": int(metrics.get("herds_count", 0)),
				"tracked": int(metrics.get("tracked_herds", 0)),
				"harvests": int(metrics.get("harvests_completed", 0)),
				"culled": int(metrics.get("predators_culled", 0)),
			})
		"royal_menagerie":  # theme-lint: ok (canonical id)
			return t("panel.court_spectacle.metric.%s" % spectacle_id, {
				"parks": int(metrics.get("parks_count", 0)),
				"chartered": int(metrics.get("chartered_parks", 0)),
				"beasts": int(metrics.get("beasts_count", 0)),
				"gifts": int(metrics.get("gifts_sent", 0)),
			})
		"pageant_fireworks":
			return t("panel.court_spectacle.metric.%s" % spectacle_id, {
				"cities": int(metrics.get("cities_count", 0)),
				"floats": int(metrics.get("floats_built", 0)),
				"pyro": int(metrics.get("pyro_batches", 0)),
				"launches": int(metrics.get("safe_launches", 0)),
			})
		_:
			return t("panel.court_spectacle.dormant_hint")


# ------------------------------------------------------------------ categories, stats & empty state

func categories() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cat_id: String in _HubT.CATEGORY_IDS:
		var cnt := 0
		if cat_id == "all":
			cnt = _HubT.SPECTACLE_IDS.size()
		else:
			for sid: String in _HubT.SPECTACLE_IDS:
				if _HubT.category_for(sid) == cat_id:
					cnt += 1
		out.append({
			"id": cat_id,
			"label": t("panel.court_spectacle.category.%s" % cat_id),
			"selected": cat_id == selected_category,
			"count": cnt,
		})
	return out


func summary_stats() -> Dictionary:
	var hub := _hub()
	var total := _HubT.SPECTACLE_IDS.size()
	var visible := 0
	for sid: String in _HubT.SPECTACLE_IDS:
		if selected_category == "all" or _HubT.category_for(sid) == selected_category:
			visible += 1
	if hub == null:
		return {
			"available": false,
			"total_spectacles": total,
			"mounted_count": 0,
			"engaged_count": 0,
			"visible_count": visible,
			"funds": coin(),
			"selected_category": selected_category,
			"selected_spectacle": selected_spectacle_id,
			"mounted_ids": [] as Array[String],
		}
	var sum := hub.summary_for_slot(player_slot)
	return {
		"available": true,
		"total_spectacles": int(sum.get("total_spectacles", total)),
		"mounted_count": int(sum.get("mounted_count", 0)),
		"engaged_count": int(sum.get("engaged_count", 0)),
		"visible_count": visible,
		"funds": coin(),
		"selected_category": selected_category,
		"selected_spectacle": selected_spectacle_id,
		"mounted_ids": sum.get("mounted_ids", [] as Array[String]),
	}


func empty_state() -> Dictionary:
	var stats := summary_stats()
	if not bool(stats.get("available", false)):
		return {
			"visible": true,
			"reason": "unavailable",
			"title": t("panel.court_spectacle.empty.unavailable_title"),
			"body": t("panel.court_spectacle.empty.unavailable_body"),
			"status": status("blocked", "panel.court_spectacle.badge.unavailable"),
		}
	if int(stats.get("mounted_count", 0)) == 0:
		return {
			"visible": true,
			"reason": "dormant",
			"title": t("panel.court_spectacle.empty.dormant_title"),
			"body": t("panel.court_spectacle.empty.dormant_body"),
			"status": status("idle", "panel.court_spectacle.badge.idle"),
		}
	return {
		"visible": false,
		"reason": "",
		"title": "",
		"body": "",
		"status": status("active", "panel.court_spectacle.badge.active"),
	}


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var hub := _hub()
	var total := _HubT.SPECTACLE_IDS.size()
	if hub == null:
		var empty_c := card(
			"court_spectacle.summary",
			t("panel.court_spectacle.title"),
			[t("panel.court_spectacle.not_ready")],
			status("blocked", "panel.court_spectacle.badge.unavailable"),
			false,
			t("panel.court_spectacle.not_ready")
		)
		empty_c["total_spectacles"] = total
		empty_c["mounted_count"] = 0
		empty_c["active_engagements"] = 0
		empty_c["mounted_ids"] = [] as Array[String]
		return empty_c

	var stats := summary_stats()
	var mounted_count := int(stats.get("mounted_count", 0))
	var engaged_count := int(stats.get("engaged_count", 0))

	var lines: Array = [
		t("panel.court_spectacle.summary.funds_line", {"amount": coin()}),
		t("panel.court_spectacle.summary.counts_line", {
			"mounted": mounted_count,
			"total": total,
			"engaged": engaged_count,
		}),
		t("panel.court_spectacle.summary.ready_hint") if mounted_count > 0 else t("panel.court_spectacle.summary.empty_hint"),
	]
	var badge := status("active", "panel.court_spectacle.badge.active") if mounted_count > 0 else status("idle", "panel.court_spectacle.badge.idle")
	var c := card("court_spectacle.summary", t("panel.court_spectacle.title"), lines, badge, true)
	c["total_spectacles"] = total
	c["mounted_count"] = mounted_count
	c["active_engagements"] = engaged_count
	c["mounted_ids"] = stats.get("mounted_ids", [] as Array[String])
	c["funds"] = coin()
	return c


func cards(category_override: String = "") -> Array[Dictionary]:
	var eff_cat := category_override.strip_edges().to_lower()
	if eff_cat == "":
		eff_cat = selected_category
	var out: Array[Dictionary] = []
	var hub := _hub()

	for sid: String in _HubT.SPECTACLE_IDS:
		var cat := _HubT.category_for(sid)
		if eff_cat != "all" and cat != eff_cat:
			continue
		var snap := hub.spectacle_snapshot(sid, player_slot, false) if hub != null else {"id": sid, "category": cat, "mounted": false, "slot_active": false, "metrics": {}}
		var is_mnt := bool(snap.get("mounted", false))
		var is_act := bool(snap.get("slot_active", false))
		var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
		var verb_entries := _verb_labels_for(sid)
		var actions := _HubT.verbs_for(sid)

		var lines: Array = [
			t("panel.court_spectacle.role.%s" % sid),
			_metric_line(sid, metrics) if is_mnt else t("panel.court_spectacle.dormant_hint"),
			t("panel.court_spectacle.verbs_line", {"verbs": _verb_summary_text(verb_entries)}),
		]
		var badge := status("idle", "panel.court_spectacle.badge.dormant")
		if hub == null:
			badge = status("blocked", "panel.court_spectacle.badge.unavailable")
		elif is_mnt and is_act and int(metrics.get("command_seq", 0)) > 0:
			badge = status("active", "panel.court_spectacle.badge.engaged")
		elif is_mnt:
			badge = status("ready", "panel.court_spectacle.badge.mounted")

		var c := card(
			"court_spectacle.item.%s" % sid,
			t("panel.court_spectacle.name.%s" % sid),
			lines,
			badge,
			hub != null,
			"" if hub != null else t("panel.court_spectacle.not_ready")
		)
		c["spectacle_id"] = sid
		c["category"] = cat
		c["category_label"] = t("panel.court_spectacle.category.%s" % cat)
		c["selected"] = (sid == selected_spectacle_id)
		c["mounted"] = is_mnt
		c["slot_active"] = is_act
		c["metrics"] = metrics.duplicate(true)
		c["actions"] = actions
		c["action_details"] = verb_entries
		out.append(c)
	return out


func spectacle_cards(category_override: String = "") -> Array[Dictionary]:
	return cards(category_override)


func detail_card(spectacle_id: String = "") -> Dictionary:
	var sid := spectacle_id.strip_edges().to_lower()
	if sid == "":
		sid = selected_spectacle_id
	var hub := _hub()
	if hub == null:
		return card(
			"court_spectacle.detail.%s" % sid,
			t("panel.court_spectacle.detail.unknown_title"),
			[t("panel.court_spectacle.not_ready")],
			status("blocked", "panel.court_spectacle.badge.unavailable"),
			false,
			t("panel.court_spectacle.not_ready")
		)
	if not _HubT.is_valid_spectacle(sid):
		return card(
			"court_spectacle.detail.unknown",
			t("panel.court_spectacle.detail.unknown_title"),
			[t("panel.court_spectacle.detail.unknown_body")],
			status("blocked", "panel.court_spectacle.badge.unavailable"),
			false,
			t("panel.court_spectacle.detail.unknown_body")
		)

	var snap := hub.spectacle_snapshot(sid, player_slot, false)
	var is_mnt := bool(snap.get("mounted", false))
	var is_act := bool(snap.get("slot_active", false))
	var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
	var verb_entries := _verb_labels_for(sid)
	var actions := _HubT.verbs_for(sid)
	var cmd_count := int(metrics.get("command_seq", 0))
	var cat := _HubT.category_for(sid)

	var state_lbl := t("panel.court_spectacle.state.dormant")
	var badge := status("idle", "panel.court_spectacle.badge.dormant")
	if is_mnt and is_act:
		state_lbl = t("panel.court_spectacle.state.joined")
		badge = status("active", "panel.court_spectacle.badge.engaged") if cmd_count > 0 else status("ready", "panel.court_spectacle.badge.mounted")
	elif is_mnt:
		state_lbl = t("panel.court_spectacle.state.visitor")
		badge = status("ready", "panel.court_spectacle.badge.mounted")

	var lines: Array = [
		t("panel.court_spectacle.role.%s" % sid),
		t("panel.court_spectacle.detail.standing_line", {"state": state_lbl, "actions": cmd_count}),
		_metric_line(sid, metrics) if is_mnt else t("panel.court_spectacle.dormant_hint"),
	]
	if is_mnt and is_act:
		lines.append(t("panel.court_spectacle.detail.treasury_line", {"amount": int(metrics.get("funds_cp", 0))}))
	lines.append(t("panel.court_spectacle.verbs_line", {"verbs": _verb_summary_text(verb_entries)}))

	var c := card(
		"court_spectacle.detail.%s" % sid,
		t("panel.court_spectacle.name.%s" % sid),
		lines,
		badge,
		true
	)
	c["spectacle_id"] = sid
	c["category"] = cat
	c["category_label"] = t("panel.court_spectacle.category.%s" % cat)
	c["mounted"] = is_mnt
	c["slot_active"] = is_act
	c["metrics"] = metrics.duplicate(true)
	c["actions"] = actions
	c["action_details"] = verb_entries
	return c


# ------------------------------------------------------------------ actions

func perform_action(spectacle_id: String, op: Variant, args: Dictionary = {}) -> Dictionary:
	var op_str := String(op)
	if session != null and session.has_method(&"submit_sim_command"):
		var routed := submit("court_spectacle_action", {
			"spectacle": spectacle_id,
			"action": op_str,
			"payload": args.duplicate(true),
		})
		routed["spectacle"] = spectacle_id
		routed["action"] = op_str
		return routed

	var hub := _hub()
	if hub == null:
		return {
			"ok": false,
			"message": t("panel.court_spectacle.not_ready"),
			"funds_before": 0,
			"funds_after": 0,
			"funds_delta": 0,
			"error": error_message("not initialized"),
			"result": {},
			"spectacle": spectacle_id,
			"action": op_str,
		}

	var before := coin()
	var r := hub.execute_action(player_slot, spectacle_id, StringName(op_str), args)
	var after := coin()
	var ok := bool(r.get("ok", false))
	var res: Dictionary = r.get("result", {}) as Dictionary if r.get("result") is Dictionary else {}
	var raw_err := String(r.get("error", ""))
	var msg := ""
	var err := {}
	if ok:
		var spec_name := t("panel.court_spectacle.name.%s" % spectacle_id) if _HubT.is_valid_spectacle(spectacle_id) else spectacle_id
		msg = t("panel.court_spectacle.action.succeeded", {"spectacle": spec_name})
	else:
		err = error_message(raw_err if raw_err != "" else "generic")
		msg = String(err["text"])
	return {
		"ok": ok,
		"message": msg,
		"funds_before": before,
		"funds_after": after,
		"funds_delta": after - before,
		"error": err,
		"result": res,
		"spectacle": spectacle_id,
		"action": op_str,
	}


## Convenience alias matching `RealmArtisansModel.dispatch_action(...)`.
func dispatch_action(spectacle_id: String, action_op: Variant, payload: Dictionary = {}) -> Dictionary:
	return perform_action(spectacle_id, action_op, payload)


func snapshot() -> Dictionary:
	var hub := _hub()
	return {
		"panel_id": PANEL_ID,
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"selected_category": selected_category,
		"selected_spectacle": selected_spectacle_id,
		"categories": categories(),
		"summary": summary_card(),
		"summary_stats": summary_stats(),
		"empty_state": empty_state(),
		"cards": cards(),
		"spectacles": spectacle_cards("all"),
		"detail": detail_card(selected_spectacle_id) if selected_spectacle_id != "" else {},
		"mounted_ids": hub.mounted_ids() if hub != null else ([] as Array[String]),
	}
