class_name RealmAgrarianModel
extends SessionCardsModel
## Headless 30th Panel Model: Realm Agrarian Hub (9 standalone M12 rural estate,
## harvest & agricultural works simulation engines).
##
## Binds live (duck-typed, null-safe) to either:
##   - `ValleySession` exposing `agrarian_hub` / `ensure_agrarian_hub(player_slot)` + `submit_sim_command()`
##   - A direct `RealmAgrarianHub` instance in standalone unit-test mode
##
## G-34 / G-35 compliant:
##   - Zero hardcoded player-facing English prose or fantasy theme nouns (all copy via `UiStrings.t("panel.agrarian.*")`)
##   - Every card carries colour-blind-safe `{id, tone, mark, word}` status descriptors
##   - MULTIPLAYER_READY: strictly per `player_slot`, zero Nodes, zero Controls, zero singletons, zero raw RNG

const _HubT = preload("res://world/agrarian/realm_agrarian_hub.gd")

const PANEL_ID := "agrarian"
const FORMAT := "realm-agrarian-model/1"

var selected_category: String = "all"
var selected_agrarian_id: String = ""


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


func select_agrarian(agrarian_id: String) -> String:
	var clean := agrarian_id.strip_edges().to_lower()
	if clean == "" or _HubT.is_valid_agrarian(clean):
		selected_agrarian_id = clean
	return selected_agrarian_id


# ------------------------------------------------------------------ backend readers (duck-typed & null-safe)

func _hub() -> _HubT:
	if session == null:
		return null
	if session is _HubT:
		return session as _HubT
	var h_v: Variant = session.get(&"agrarian_hub")
	if h_v == null and session.has_method(&"ensure_agrarian_hub"):
		h_v = session.call(&"ensure_agrarian_hub", player_slot)
	return h_v as _HubT if h_v is _HubT else null


func coin() -> int:
	if session == null:
		return 0
	if session is _HubT:
		return (session as _HubT).slot_coin_cp(player_slot)
	return super.coin()


func _verb_labels_for(agrarian_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for op_s: String in _HubT.verbs_for(agrarian_id):
		out.append({
			"op": op_s,
			"label": t("panel.agrarian.verb.%s" % op_s),
		})
	return out


func _verb_summary_text(verb_entries: Array[Dictionary]) -> String:
	var labels: PackedStringArray = PackedStringArray()
	for entry: Dictionary in verb_entries:
		labels.append(String(entry.get("label", "")))
	return ", ".join(labels)


func _metric_line(agrarian_id: String, metrics: Dictionary) -> String:
	match agrarian_id:
		"forestry_glassworks":  # theme-lint: ok (canonical id)
			return t("panel.agrarian.metric.%s" % agrarian_id, {
				"compartments": int(metrics.get("compartments_count", 0)),
				"permits": int(metrics.get("permits_count", 0)),
				"timber": int(metrics.get("timber_tons", 0)),
				"panels": int(metrics.get("glass_panels", 0)),
			})
		"hydropower_mills":
			return t("panel.agrarian.metric.%s" % agrarian_id, {
				"sites": int(metrics.get("sites_count", 0)),
				"facilities": int(metrics.get("facilities_count", 0)),
				"products": int(metrics.get("products_count", 0)),
			})
		"polder_dyke":
			return t("panel.agrarian.metric.%s" % agrarian_id, {
				"polders": int(metrics.get("polders_count", 0)),
				"dykes": int(metrics.get("dykes_built", 0)),
				"reclaimed": int(metrics.get("polders_reclaimed", 0)),
			})
		"saltworks_fishery":
			return t("panel.agrarian.metric.%s" % agrarian_id, {
				"sites": int(metrics.get("sites_count", 0)),
				"salt": int(metrics.get("salt_stock", 0)),
				"fish": int(metrics.get("cured_fish", 0)),
				"casks": int(metrics.get("casks_count", 0)),
			})
		"viticulture":
			return t("panel.agrarian.metric.%s" % agrarian_id, {
				"appellations": int(metrics.get("appellations_count", 0)),
				"harvests": int(metrics.get("harvests_count", 0)),
				"barriques": int(metrics.get("barriques_count", 0)),
				"lots": int(metrics.get("cellar_lots", 0)),
			})
		"distillery_aquavitae":
			return t("panel.agrarian.metric.%s" % agrarian_id, {
				"distilleries": int(metrics.get("distilleries_count", 0)),
				"malts": int(metrics.get("malt_batches", 0)),
				"spirits": int(metrics.get("spirit_batches", 0)),
				"casks": int(metrics.get("cask_lots", 0)),
			})
		"royal_apiary":  # theme-lint: ok (canonical id)
			return t("panel.agrarian.metric.%s" % agrarian_id, {
				"apiaries": int(metrics.get("apiaries_count", 0)),
				"hives": int(metrics.get("hives_active", 0)),
				"harvests": int(metrics.get("harvests_count", 0)),
				"casks": int(metrics.get("brew_casks", 0)),
			})
		"botanical_orangery":
			return t("panel.agrarian.metric.%s" % agrarian_id, {
				"orangeries": int(metrics.get("orangeries_count", 0)),
				"grafts": int(metrics.get("grafts_taken", 0)),
				"runs": int(metrics.get("hypocaust_runs", 0)),
				"baskets": int(metrics.get("baskets_harvested", 0)),
			})
		"royal_icehouse":  # theme-lint: ok (canonical id)
			return t("panel.agrarian.metric.%s" % agrarian_id, {
				"sites": int(metrics.get("sites_count", 0)),
				"lots": int(metrics.get("ice_lots", 0)),
				"winter": int(metrics.get("winter_blocks", 0)),
				"summer": int(metrics.get("summer_blocks", 0)),
			})
		_:
			return t("panel.agrarian.dormant_hint")


# ------------------------------------------------------------------ categories, stats & empty state

func categories() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cat_id: String in _HubT.CATEGORY_IDS:
		var cnt := 0
		if cat_id == "all":
			cnt = _HubT.AGRARIAN_IDS.size()
		else:
			for aid: String in _HubT.AGRARIAN_IDS:
				if _HubT.category_for(aid) == cat_id:
					cnt += 1
		out.append({
			"id": cat_id,
			"label": t("panel.agrarian.category.%s" % cat_id),
			"selected": cat_id == selected_category,
			"count": cnt,
		})
	return out


func summary_stats() -> Dictionary:
	var hub := _hub()
	var total := _HubT.AGRARIAN_IDS.size()
	var visible := 0
	for aid: String in _HubT.AGRARIAN_IDS:
		if selected_category == "all" or _HubT.category_for(aid) == selected_category:
			visible += 1
	if hub == null:
		return {
			"available": false,
			"total_agrarian": total,
			"mounted_count": 0,
			"engaged_count": 0,
			"visible_count": visible,
			"funds": coin(),
			"selected_category": selected_category,
			"selected_agrarian": selected_agrarian_id,
			"mounted_ids": [] as Array[String],
		}
	var sum := hub.summary_for_slot(player_slot)
	return {
		"available": true,
		"total_agrarian": int(sum.get("total_agrarian", total)),
		"mounted_count": int(sum.get("mounted_count", 0)),
		"engaged_count": int(sum.get("engaged_count", 0)),
		"visible_count": visible,
		"funds": coin(),
		"selected_category": selected_category,
		"selected_agrarian": selected_agrarian_id,
		"mounted_ids": sum.get("mounted_ids", [] as Array[String]),
	}


func empty_state() -> Dictionary:
	var stats := summary_stats()
	if not bool(stats.get("available", false)):
		return {
			"visible": true,
			"reason": "unavailable",
			"title": t("panel.agrarian.empty.unavailable_title"),
			"body": t("panel.agrarian.empty.unavailable_body"),
			"status": status("blocked", "panel.agrarian.badge.unavailable"),
		}
	if int(stats.get("mounted_count", 0)) == 0:
		return {
			"visible": true,
			"reason": "dormant",
			"title": t("panel.agrarian.empty.dormant_title"),
			"body": t("panel.agrarian.empty.dormant_body"),
			"status": status("idle", "panel.agrarian.badge.idle"),
		}
	return {
		"visible": false,
		"reason": "",
		"title": "",
		"body": "",
		"status": status("active", "panel.agrarian.badge.active"),
	}


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var hub := _hub()
	var total := _HubT.AGRARIAN_IDS.size()
	if hub == null:
		var empty_c := card(
			"agrarian.summary",
			t("panel.agrarian.title"),
			[t("panel.agrarian.not_ready")],
			status("blocked", "panel.agrarian.badge.unavailable"),
			false,
			t("panel.agrarian.not_ready")
		)
		empty_c["total_agrarian"] = total
		empty_c["mounted_count"] = 0
		empty_c["active_engagements"] = 0
		empty_c["mounted_ids"] = [] as Array[String]
		return empty_c

	var stats := summary_stats()
	var mounted_count := int(stats.get("mounted_count", 0))
	var engaged_count := int(stats.get("engaged_count", 0))

	var lines: Array = [
		t("panel.agrarian.summary.funds_line", {"amount": coin()}),
		t("panel.agrarian.summary.counts_line", {
			"mounted": mounted_count,
			"total": total,
			"engaged": engaged_count,
		}),
		t("panel.agrarian.summary.ready_hint") if mounted_count > 0 else t("panel.agrarian.summary.empty_hint"),
	]
	var badge := status("active", "panel.agrarian.badge.active") if mounted_count > 0 else status("idle", "panel.agrarian.badge.idle")
	var c := card("agrarian.summary", t("panel.agrarian.title"), lines, badge, true)
	c["total_agrarian"] = total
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

	for aid: String in _HubT.AGRARIAN_IDS:
		var cat := _HubT.category_for(aid)
		if eff_cat != "all" and cat != eff_cat:
			continue
		var snap := hub.agrarian_snapshot(aid, player_slot, false) if hub != null else {"id": aid, "category": cat, "mounted": false, "slot_active": false, "metrics": {}}
		var is_mnt := bool(snap.get("mounted", false))
		var is_act := bool(snap.get("slot_active", false))
		var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
		var verb_entries := _verb_labels_for(aid)
		var actions := _HubT.verbs_for(aid)

		var lines: Array = [
			t("panel.agrarian.role.%s" % aid),
			_metric_line(aid, metrics) if is_mnt else t("panel.agrarian.dormant_hint"),
			t("panel.agrarian.verbs_line", {"verbs": _verb_summary_text(verb_entries)}),
		]
		var badge := status("idle", "panel.agrarian.badge.dormant")
		if hub == null:
			badge = status("blocked", "panel.agrarian.badge.unavailable")
		elif is_mnt and is_act and int(metrics.get("command_seq", 0)) > 0:
			badge = status("active", "panel.agrarian.badge.engaged")
		elif is_mnt:
			badge = status("ready", "panel.agrarian.badge.mounted")

		var c := card(
			"agrarian.item.%s" % aid,
			t("panel.agrarian.name.%s" % aid),
			lines,
			badge,
			hub != null,
			"" if hub != null else t("panel.agrarian.not_ready")
		)
		c["agrarian_id"] = aid
		c["category"] = cat
		c["category_label"] = t("panel.agrarian.category.%s" % cat)
		c["selected"] = (aid == selected_agrarian_id)
		c["mounted"] = is_mnt
		c["slot_active"] = is_act
		c["metrics"] = metrics.duplicate(true)
		c["actions"] = actions
		c["action_details"] = verb_entries
		out.append(c)
	return out


func agrarian_cards(category_override: String = "") -> Array[Dictionary]:
	return cards(category_override)


func detail_card(agrarian_id: String = "") -> Dictionary:
	var aid := agrarian_id.strip_edges().to_lower()
	if aid == "":
		aid = selected_agrarian_id
	var hub := _hub()
	if hub == null:
		return card(
			"agrarian.detail.%s" % aid,
			t("panel.agrarian.detail.unknown_title"),
			[t("panel.agrarian.not_ready")],
			status("blocked", "panel.agrarian.badge.unavailable"),
			false,
			t("panel.agrarian.not_ready")
		)
	if not _HubT.is_valid_agrarian(aid):
		return card(
			"agrarian.detail.unknown",
			t("panel.agrarian.detail.unknown_title"),
			[t("panel.agrarian.detail.unknown_body")],
			status("blocked", "panel.agrarian.badge.unavailable"),
			false,
			t("panel.agrarian.detail.unknown_body")
		)

	var snap := hub.agrarian_snapshot(aid, player_slot, false)
	var is_mnt := bool(snap.get("mounted", false))
	var is_act := bool(snap.get("slot_active", false))
	var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
	var verb_entries := _verb_labels_for(aid)
	var actions := _HubT.verbs_for(aid)
	var cmd_count := int(metrics.get("command_seq", 0))
	var cat := _HubT.category_for(aid)

	var state_lbl := t("panel.agrarian.state.dormant")
	var badge := status("idle", "panel.agrarian.badge.dormant")
	if is_mnt and is_act:
		state_lbl = t("panel.agrarian.state.joined")
		badge = status("active", "panel.agrarian.badge.engaged") if cmd_count > 0 else status("ready", "panel.agrarian.badge.mounted")
	elif is_mnt:
		state_lbl = t("panel.agrarian.state.visitor")
		badge = status("ready", "panel.agrarian.badge.mounted")

	var lines: Array = [
		t("panel.agrarian.role.%s" % aid),
		t("panel.agrarian.detail.standing_line", {"state": state_lbl, "actions": cmd_count}),
		_metric_line(aid, metrics) if is_mnt else t("panel.agrarian.dormant_hint"),
	]
	if is_mnt and is_act:
		lines.append(t("panel.agrarian.detail.treasury_line", {"amount": int(metrics.get("funds_cp", 0))}))
	lines.append(t("panel.agrarian.verbs_line", {"verbs": _verb_summary_text(verb_entries)}))

	var c := card(
		"agrarian.detail.%s" % aid,
		t("panel.agrarian.name.%s" % aid),
		lines,
		badge,
		true
	)
	c["agrarian_id"] = aid
	c["category"] = cat
	c["category_label"] = t("panel.agrarian.category.%s" % cat)
	c["mounted"] = is_mnt
	c["slot_active"] = is_act
	c["metrics"] = metrics.duplicate(true)
	c["actions"] = actions
	c["action_details"] = verb_entries
	return c


# ------------------------------------------------------------------ actions

func perform_action(agrarian_id: String, op: Variant, args: Dictionary = {}) -> Dictionary:
	var op_str := String(op)
	if session != null and session.has_method(&"submit_sim_command"):
		var routed := submit("agrarian_action", {
			"agrarian": agrarian_id,
			"action": op_str,
			"payload": args.duplicate(true),
		})
		routed["agrarian"] = agrarian_id
		routed["action"] = op_str
		return routed

	var hub := _hub()
	if hub == null:
		return {
			"ok": false,
			"message": t("panel.agrarian.not_ready"),
			"funds_before": 0,
			"funds_after": 0,
			"funds_delta": 0,
			"error": error_message("not initialized"),
			"result": {},
			"agrarian": agrarian_id,
			"action": op_str,
		}

	var before := coin()
	var r := hub.execute_action(player_slot, agrarian_id, StringName(op_str), args)
	var after := coin()
	var ok := bool(r.get("ok", false))
	var res: Dictionary = r.get("result", {}) as Dictionary if r.get("result") is Dictionary else {}
	var raw_err := String(r.get("error", ""))
	var msg := ""
	var err := {}
	if ok:
		var agr_name := t("panel.agrarian.name.%s" % agrarian_id) if _HubT.is_valid_agrarian(agrarian_id) else agrarian_id
		msg = t("panel.agrarian.action.succeeded", {"agrarian": agr_name})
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
		"agrarian": agrarian_id,
		"action": op_str,
	}


## Convenience alias matching `RealmEnterpriseModel.dispatch_action(...)`.
func dispatch_action(agrarian_id: String, action_op: Variant, payload: Dictionary = {}) -> Dictionary:
	return perform_action(agrarian_id, action_op, payload)


func snapshot() -> Dictionary:
	var hub := _hub()
	return {
		"panel_id": PANEL_ID,
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"selected_category": selected_category,
		"selected_agrarian": selected_agrarian_id,
		"categories": categories(),
		"summary": summary_card(),
		"summary_stats": summary_stats(),
		"empty_state": empty_state(),
		"cards": cards(),
		"agrarian": agrarian_cards("all"),
		"detail": detail_card(selected_agrarian_id) if selected_agrarian_id != "" else {},
		"mounted_ids": hub.mounted_ids() if hub != null else ([] as Array[String]),
	}
