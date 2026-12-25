class_name RealmEnterpriseModel
extends SessionCardsModel
## Headless 27th Panel Model: Realm Enterprise Hub (12 Tier-2 M12 frontier, estate,
## craft, trade, cultural, and mercenary simulation engines).
##
## Binds live (duck-typed, null-safe) to either:
##   - `ValleySession` exposing `enterprise_hub` / `ensure_enterprise_hub()` + `submit_sim_command()`
##   - A direct `RealmEnterpriseHub` instance in standalone unit-test mode
##
## G-34 / G-35 compliant:
##   - Zero hardcoded player-facing English prose or theme nouns (all strings via `UiStrings.t(...)`)
##   - Every card carries colour-blind-safe `{id, tone, mark, word}` status descriptors
##   - MULTIPLAYER_READY: strictly per `player_slot`, zero Nodes, zero Controls, zero singletons, zero raw RNG

const _HubT = preload("res://world/enterprise/realm_enterprise_hub.gd")

const FORMAT := "realm-enterprise-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ backend readers (duck-typed & null-safe)

func _hub() -> _HubT:
	if session == null:
		return null
	if session is _HubT:
		return session as _HubT
	var h_v: Variant = session.get(&"enterprise_hub")
	if h_v == null and session.has_method(&"ensure_enterprise_hub"):
		h_v = session.call(&"ensure_enterprise_hub", player_slot)
	return h_v as _HubT if h_v is _HubT else null


func coin() -> int:
	if session == null:
		return 0
	if session is _HubT:
		return (session as _HubT).slot_coin_cp(player_slot)
	return super.coin()


func _label_for(prefix: String, token: String) -> String:
	var clean := token.strip_edges().to_lower()
	var key := "%s.%s" % [prefix, clean]
	if strings.has_key(key):
		return t(key)
	return key


func _verb_labels_for(ent_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for op_s: String in _HubT.verbs_for(ent_id):
		out.append({
			"op": op_s,
			"label": t("panel.enterprise.verb.%s" % op_s),
		})
	return out


func _verb_summary_text(verb_entries: Array[Dictionary]) -> String:
	var labels: PackedStringArray = PackedStringArray()
	for entry: Dictionary in verb_entries:
		labels.append(String(entry.get("label", "")))
	return ", ".join(labels)


@warning_ignore("integer_division")
func _metric_line(ent_id: String, metrics: Dictionary) -> String:
	match ent_id:
		"manor_estate":  # theme-lint: ok (RealmEnterpriseHub id)
			return t("panel.enterprise.metric.%s" % ent_id, {
				"estates": int(metrics.get("estates_count", 0)),
				"owned": int(metrics.get("owned_estates_count", 0)),
				"settlements": int(metrics.get("settlements_count", 0)),
			})
		"mining_foundry":  # theme-lint: ok (RealmEnterpriseHub id)
			return t("panel.enterprise.metric.%s" % ent_id, {
				"claims": int(metrics.get("claims_count", 0)),
				"owned": int(metrics.get("owned_claims_count", 0)),
				"bullion": int(metrics.get("bullion_minted_count", 0)),
			})
		"culinary_brewing":
			return t("panel.enterprise.metric.%s" % ent_id, {
				"traditions": int(metrics.get("traditions_count", 0)),
				"dishes": int(metrics.get("dishes_cooked", 0)),
				"casks": int(metrics.get("casks_brewed", 0)),
			})
		"herbalism":
			return t("panel.enterprise.metric.%s" % ent_id, {
				"biomes": int(metrics.get("biomes_count", 0)),
				"patches": int(metrics.get("patches_count", 0)),
				"forages": int(metrics.get("forages_completed", 0)),
			})
		"excavation":
			return t("panel.enterprise.metric.%s" % ent_id, {
				"sites": int(metrics.get("sites_count", 0)),
				"surveyed": int(metrics.get("surveyed_sites_count", 0)),
				"finds": int(metrics.get("finds_count", 0)),
			})
		"caravan_routes":
			return t("panel.enterprise.metric.%s" % ent_id, {
				"caravans": int(metrics.get("caravans_count", 0)),
				"escorts": int(metrics.get("active_escorts_count", 0)),
				"trades": int(metrics.get("enroute_trades", 0)),
			})
		"cartography":
			return t("panel.enterprise.metric.%s" % ent_id, {
				"coverage_pct": clampi(int(metrics.get("coverage_bps", 0)) / 100, 0, 100),
				"steps": int(metrics.get("steps_taken", 0)),
				"pins": int(metrics.get("pins_count", 0)),
			})
		"post_roads":
			return t("panel.enterprise.metric.%s" % ent_id, {
				"corridors": int(metrics.get("corridors_count", 0)),
				"waystations": int(metrics.get("waystations_built", 0)),
				"dispatches": int(metrics.get("dispatches_sent", 0)),
			})
		"festival_tourney":  # theme-lint: ok (RealmEnterpriseHub id)
			var season_lbl := _label_for("panel.enterprise.season", String(metrics.get("season_token", "spring")))
			return t("panel.enterprise.metric.%s" % ent_id, {
				"season": season_lbl,
				"entries": int(metrics.get("tourney_entries", 0)),  # theme-lint: ok (FestivalTourneySim metric)
				"ballads": int(metrics.get("ballads_commissioned", 0)),
			})
		"monastic_abbey":  # theme-lint: ok (RealmEnterpriseHub id)
			return t("panel.enterprise.metric.%s" % ent_id, {
				"abbeys": int(metrics.get("abbeys_count", 0)),  # theme-lint: ok (MonasticAbbeySim metric)
				"patron": int(metrics.get("patron_abbeys_count", 0)),  # theme-lint: ok (MonasticAbbeySim metric)
				"piety_pct": clampi(int(metrics.get("piety_bp", 0)) / 100, 0, 100),
			})
		"library_press":
			return t("panel.enterprise.metric.%s" % ent_id, {
				"books": int(metrics.get("books_count", 0)),  # theme-lint: ok (LibraryPressSim metric)
				"authored": int(metrics.get("authored_count", 0)),
				"editions": int(metrics.get("editions_count", 0)),
			})
		"mercenary_company":  # theme-lint: ok (RealmEnterpriseHub id)
			return t("panel.enterprise.metric.%s" % ent_id, {
				"contracts": int(metrics.get("open_contracts_count", 0)),
				"companies": int(metrics.get("companies_count", 0)),
				"victories": int(metrics.get("battles_won", 0)),
			})
		_:
			return t("panel.enterprise.dormant_hint")


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var hub := _hub()
	if hub == null:
		var empty_c := card(
			"enterprise.summary",
			t("panel.enterprise.title"),
			[t("error.action.not_ready")],
			status("blocked", "panel.enterprise.badge.unavailable"),
			false,
			t("error.action.not_ready")
		)
		empty_c["total_enterprises"] = _HubT.ENTERPRISE_IDS.size()
		empty_c["mounted_count"] = 0
		empty_c["active_engagements"] = 0
		empty_c["mounted_ids"] = [] as Array[String]
		return empty_c

	var total := _HubT.ENTERPRISE_IDS.size()
	var summaries := hub.all_summaries(player_slot)
	var mounted_count := 0
	var engaged_count := 0
	for row: Dictionary in summaries:
		if bool(row.get("mounted", false)):
			mounted_count += 1
			if bool(row.get("slot_active", false)):
				var m: Dictionary = row.get("metrics", {}) as Dictionary if row.get("metrics") is Dictionary else {}
				if int(m.get("command_seq", 0)) > 0:
					engaged_count += 1

	var lines: Array = [
		purse_line(),
		t("panel.enterprise.summary.counts_line", {
			"mounted": mounted_count,
			"total": total,
			"engaged": engaged_count,
		}),
		t("panel.enterprise.summary.ready_hint") if mounted_count > 0 else t("panel.enterprise.summary.empty_hint"),
	]
	var badge := status("active", "panel.enterprise.badge.active") if mounted_count > 0 else status("idle", "panel.enterprise.badge.idle")
	var c := card("enterprise.summary", t("panel.enterprise.title"), lines, badge, true)
	c["total_enterprises"] = total
	c["mounted_count"] = mounted_count
	c["active_engagements"] = engaged_count
	c["mounted_ids"] = hub.mounted_ids()
	c["funds"] = coin()
	return c


func enterprise_cards() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hub := _hub()
	for ent_id: String in _HubT.ENTERPRISE_IDS:
		var snap := hub.enterprise_snapshot(ent_id, player_slot, false) if hub != null else {"id": ent_id, "mounted": false, "slot_active": false, "metrics": {}}
		var is_mnt := bool(snap.get("mounted", false))
		var is_act := bool(snap.get("slot_active", false))
		var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
		var verb_entries := _verb_labels_for(ent_id)
		var actions := _HubT.verbs_for(ent_id)

		var lines: Array = [
			t("panel.enterprise.role.%s" % ent_id),
			_metric_line(ent_id, metrics) if is_mnt else t("panel.enterprise.dormant_hint"),
			t("panel.enterprise.verbs_line", {"verbs": _verb_summary_text(verb_entries)}),
		]
		var badge := status("idle", "panel.enterprise.badge.dormant")
		if hub == null:
			badge = status("blocked", "panel.enterprise.badge.unavailable")
		elif is_mnt and is_act and int(metrics.get("command_seq", 0)) > 0:
			badge = status("active", "panel.enterprise.badge.engaged")
		elif is_mnt:
			badge = status("ready", "panel.enterprise.badge.mounted")

		var c := card(
			"enterprise.item.%s" % ent_id,
			t("panel.enterprise.name.%s" % ent_id),
			lines,
			badge,
			hub != null,
			"" if hub != null else t("error.action.not_ready")
		)
		c["enterprise_id"] = ent_id
		c["mounted"] = is_mnt
		c["slot_active"] = is_act
		c["metrics"] = metrics.duplicate(true)
		c["actions"] = actions
		c["action_details"] = verb_entries
		out.append(c)
	return out


func detail_card(ent_id: String) -> Dictionary:
	var hub := _hub()
	if hub == null:
		return card(
			"enterprise.detail.%s" % ent_id,
			t("panel.enterprise.detail.unknown_title"),
			[t("error.action.not_ready")],
			status("blocked", "panel.enterprise.badge.unavailable"),
			false,
			t("error.action.not_ready")
		)
	if not _HubT.is_valid_enterprise(ent_id):
		return card(
			"enterprise.detail.unknown",
			t("panel.enterprise.detail.unknown_title"),
			[t("panel.enterprise.detail.unknown_body")],
			status("blocked", "panel.enterprise.badge.unavailable"),
			false,
			t("panel.enterprise.detail.unknown_body")
		)

	var snap := hub.enterprise_snapshot(ent_id, player_slot, false)
	var is_mnt := bool(snap.get("mounted", false))
	var is_act := bool(snap.get("slot_active", false))
	var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
	var verb_entries := _verb_labels_for(ent_id)
	var actions := _HubT.verbs_for(ent_id)
	var cmd_count := int(metrics.get("command_seq", 0))

	var state_lbl := t("panel.enterprise.state.dormant")
	var badge := status("idle", "panel.enterprise.badge.dormant")
	if is_mnt and is_act:
		state_lbl = t("panel.enterprise.state.joined")
		badge = status("active", "panel.enterprise.badge.engaged") if cmd_count > 0 else status("ready", "panel.enterprise.badge.mounted")
	elif is_mnt:
		state_lbl = t("panel.enterprise.state.visitor")
		badge = status("ready", "panel.enterprise.badge.mounted")

	var lines: Array = [
		t("panel.enterprise.role.%s" % ent_id),
		t("panel.enterprise.detail.standing_line", {"state": state_lbl, "actions": cmd_count}),
		_metric_line(ent_id, metrics) if is_mnt else t("panel.enterprise.dormant_hint"),
	]
	if is_mnt and is_act:
		lines.append(t("panel.enterprise.detail.treasury_line", {"amount": int(metrics.get("funds_cp", 0))}))
	lines.append(t("panel.enterprise.verbs_line", {"verbs": _verb_summary_text(verb_entries)}))

	var c := card(
		"enterprise.detail.%s" % ent_id,
		t("panel.enterprise.name.%s" % ent_id),
		lines,
		badge,
		true
	)
	c["enterprise_id"] = ent_id
	c["mounted"] = is_mnt
	c["slot_active"] = is_act
	c["metrics"] = metrics.duplicate(true)
	c["actions"] = actions
	c["action_details"] = verb_entries
	return c


# ------------------------------------------------------------------ actions

func dispatch_action(ent_id: String, action_op: StringName, payload: Dictionary = {}) -> Dictionary:
	var op_str := String(action_op)
	if session != null and session.has_method(&"submit_sim_command"):
		return submit("enterprise_action", {
			"enterprise": ent_id,
			"action": op_str,
			"payload": payload.duplicate(true),
		})

	var hub := _hub()
	if hub == null:
		return {
			"ok": false,
			"message": t("error.action.not_ready"),
			"funds_before": 0,
			"funds_after": 0,
			"funds_delta": 0,
			"error": error_message("not initialized"),
			"result": {},
		}

	var before := coin()
	var r := hub.execute_action(player_slot, ent_id, action_op, payload)
	var after := coin()
	var ok := bool(r.get("ok", false))
	var res: Dictionary = r.get("result", {}) as Dictionary if r.get("result") is Dictionary else {}
	var raw_err := String(r.get("error", ""))
	var msg := ""
	var err := {}
	if ok:
		var ent_name := t("panel.enterprise.name.%s" % ent_id) if _HubT.is_valid_enterprise(ent_id) else ent_id
		msg = t("panel.enterprise.action.succeeded", {"enterprise": ent_name})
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
		"enterprise": ent_id,
		"action": op_str,
	}


func snapshot() -> Dictionary:
	var hub := _hub()
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"summary": summary_card(),
		"enterprises": enterprise_cards(),
		"mounted_ids": hub.mounted_ids() if hub != null else ([] as Array[String]),
	}
