class_name RealmCivicMartialModel
extends SessionCardsModel
## Headless 28th Panel Model: Realm Civic, Martial & Frontier Hub (12 standalone M12
## martial, civic, and frontier simulation engines).
##
## Binds live (duck-typed, null-safe) to either:
##   - `ValleySession` exposing `civic_martial_hub` / `ensure_civic_martial_hub()` + `submit_sim_command()`
##   - A direct `RealmCivicMartialHub` instance in standalone unit-test mode
##
## G-34 / G-35 compliant:
##   - Zero hardcoded player-facing English prose or theme nouns (all strings via `UiStrings.t(...)`)
##   - Every card carries colour-blind-safe `{id, tone, mark, word}` status descriptors
##   - MULTIPLAYER_READY: strictly per `player_slot`, zero Nodes, zero Controls, zero singletons, zero raw RNG

const _HubT = preload("res://world/civic_martial/realm_civic_martial_hub.gd")

const PANEL_ID := "civic_martial"
const FORMAT := "realm-civic-martial-model/1"
const CATEGORIES: Array[String] = ["all", "martial", "civic", "frontier"]

var selected_category: String = "all"
var selected_system_id: String = ""


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func panel_id() -> String:
	return PANEL_ID


func format_id() -> String:
	return FORMAT


# ------------------------------------------------------------------ backend readers (duck-typed & null-safe)

func _hub() -> _HubT:
	if session == null:
		return null
	if session is _HubT:
		return session as _HubT
	var h_v: Variant = session.get(&"civic_martial_hub")
	if h_v == null and session.has_method(&"ensure_civic_martial_hub"):
		h_v = session.call(&"ensure_civic_martial_hub", player_slot)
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


func _verb_labels_for(hub_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for op_s: String in _HubT.verbs_for(hub_id):
		out.append({
			"op": op_s,
			"label": t("panel.civic_martial.verb.%s" % op_s),
		})
	return out


func _verb_summary_text(verb_entries: Array[Dictionary]) -> String:
	var labels: PackedStringArray = PackedStringArray()
	for entry: Dictionary in verb_entries:
		labels.append(String(entry.get("label", "")))
	return ", ".join(labels)


func _category_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cat: String in CATEGORIES:
		var count := 0
		if cat == "all":
			count = _HubT.HUB_IDS.size()
		else:
			for hub_id: String in _HubT.HUB_IDS:
				if _HubT.category_for(hub_id) == cat:
					count += 1
		out.append({
			"id": cat,
			"label": t("panel.civic_martial.category.%s" % cat),
			"count": count,
			"selected": selected_category == cat,
		})
	return out


func _metric_line(hub_id: String, metrics: Dictionary) -> String:
	match hub_id:
		"archery_militia":  # theme-lint: ok (RealmCivicMartialHub id)
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"shires": int(metrics.get("shires_count", 0)),
				"staves": int(metrics.get("staves_count", 0)),
				"butts": int(metrics.get("butts_attended", 0)),
			})
		"chivalric_order":  # theme-lint: ok (RealmCivicMartialHub id)
			var rank_lbl := _label_for("panel.civic_martial.rank", String(metrics.get("rank_token", "unsworn")))
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"rank": rank_lbl,
				"drills": int(metrics.get("drills_completed", 0)),
				"vows": int(metrics.get("vows_upheld", 0)),
			})
		"siege_fortification":  # theme-lint: ok (RealmCivicMartialHub id)
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"fortresses": int(metrics.get("fortresses_count", 0)),  # theme-lint: ok (SiegeFortificationSim metric key)
				"upgrades": int(metrics.get("fortifications_upgraded", 0)),
				"mines": int(metrics.get("mines_dug", 0)),
			})
		"grand_tournament":  # theme-lint: ok (RealmCivicMartialHub id)
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"venues": int(metrics.get("venues_count", 0)),
				"enrolled": int(metrics.get("enrolled_venues_count", 0)),
				"passes": int(metrics.get("joust_passes", 0)),  # theme-lint: ok (GrandTournamentSim metric key)
			})
		"cadastral_domesday":
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"parcels": int(metrics.get("parcels_count", 0)),
				"surveys": int(metrics.get("surveys_completed", 0)),
				"enrollments": int(metrics.get("domesday_enrollments", 0)),
			})
		"underworld_heist":
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"vaults": int(metrics.get("vaults_count", 0)),
				"cased": int(metrics.get("cased_vaults_count", 0)),
				"heists": int(metrics.get("heists_completed", 0)),
			})
		"canal_locks":
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"corridors": int(metrics.get("corridors_count", 0)),
				"transits": int(metrics.get("lock_transits", 0)),
				"tons": int(metrics.get("tons_shipped", 0)),
			})
		"caravanserai":
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"stations": int(metrics.get("stations_count", 0)),
				"cargo": int(metrics.get("cargo_units", 0)),
				"notes": int(metrics.get("hawala_notes_count", 0)),
			})
		"wilderness_expedition":
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"towns": int(metrics.get("launch_towns_count", 0)),
				"expeditions": int(metrics.get("expeditions_count", 0)),
				"discoveries": int(metrics.get("discoveries_count", 0)),
			})
		"signal_relay":
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"towers": int(metrics.get("towers_count", 0)),
				"beacons": int(metrics.get("beacons_lit", 0)),
				"flights": int(metrics.get("pigeon_flights", 0)),
			})
		"stone_bridge":
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"bridges": int(metrics.get("bridges_count", 0)),
				"piers": int(metrics.get("cofferdams_cured", 0)),
				"arches": int(metrics.get("arches_locked", 0)),
			})
		"shipwreck_salvage":
			return t("panel.civic_martial.metric.%s" % hub_id, {
				"wrecks": int(metrics.get("wrecks_count", 0)),
				"charted": int(metrics.get("charted_wrecks_count", 0)),
				"dives": int(metrics.get("successful_dives", 0)),
			})
		_:
			return t("panel.civic_martial.dormant_hint")


# ------------------------------------------------------------------ selection & filtering

func select_category(cat: String) -> Dictionary:
	var clean := cat.strip_edges().to_lower()
	if not (clean in CATEGORIES):
		return {
			"ok": false,
			"category": selected_category,
			"error": error_message("invalid_category"),
		}
	selected_category = clean
	if selected_system_id != "" and clean != "all" and _HubT.category_for(selected_system_id) != clean:
		selected_system_id = ""
	return {
		"ok": true,
		"category": selected_category,
		"cards": cards(),
	}


func select_system(id: String) -> Dictionary:
	var clean := id.strip_edges().to_lower()
	if clean == "":
		selected_system_id = ""
		return {"ok": true, "system_id": "", "detail": {}}
	if not _HubT.is_valid_hub(clean):
		return {
			"ok": false,
			"system_id": selected_system_id,
			"detail": detail_card(clean),
			"error": error_message("unknown_system"),
		}
	selected_system_id = clean
	return {
		"ok": true,
		"system_id": selected_system_id,
		"detail": detail_card(selected_system_id),
	}


# ------------------------------------------------------------------ summary, empty state & cards

func summary_stats() -> Dictionary:
	var hub := _hub()
	var total := _HubT.HUB_IDS.size()
	var mounted_count := 0
	var engaged_count := 0
	var visible_count := 0
	var cat_counts := {"all": total, "martial": 0, "civic": 0, "frontier": 0}
	for hub_id: String in _HubT.HUB_IDS:
		var cat := _HubT.category_for(hub_id)
		if cat_counts.has(cat):
			cat_counts[cat] = int(cat_counts[cat]) + 1
		if selected_category == "all" or cat == selected_category:
			visible_count += 1
	if hub != null:
		var slot_sum := hub.summary_for_slot(player_slot)
		mounted_count = int(slot_sum.get("mounted_count", 0))
		engaged_count = int(slot_sum.get("engaged_count", 0))
	return {
		"total_systems": total,
		"mounted_count": mounted_count,
		"active_engagements": engaged_count,
		"visible_count": visible_count,
		"selected_category": selected_category,
		"selected_system_id": selected_system_id,
		"funds": coin(),
		"mounted_ids": hub.mounted_ids() if hub != null else ([] as Array[String]),
		"category_counts": cat_counts,
	}


func empty_state() -> Dictionary:
	var hub := _hub()
	if hub == null:
		var unavail := card(
			"civic_martial.empty",
			t("panel.civic_martial.empty.unavailable_title"),
			[t("error.action.not_ready")],
			status("blocked", "panel.civic_martial.badge.unavailable"),
			false,
			t("error.action.not_ready")
		)
		unavail["is_empty"] = true
		unavail["reason_code"] = "unavailable"
		return unavail

	var stats := summary_stats()
	var is_dormant := int(stats.get("mounted_count", 0)) == 0
	var c := card(
		"civic_martial.empty",
		t("panel.civic_martial.empty.dormant_title"),
		[t("panel.civic_martial.summary.empty_hint")],
		status("idle", "panel.civic_martial.badge.idle"),
		true
	)
	c["is_empty"] = is_dormant
	c["reason_code"] = "dormant" if is_dormant else "active"
	return c


func summary_card() -> Dictionary:
	var hub := _hub()
	if hub == null:
		var empty_c := card(
			"civic_martial.summary",
			t("panel.civic_martial.title"),
			[t("error.action.not_ready")],
			status("blocked", "panel.civic_martial.badge.unavailable"),
			false,
			t("error.action.not_ready")
		)
		empty_c["total_systems"] = _HubT.HUB_IDS.size()
		empty_c["mounted_count"] = 0
		empty_c["active_engagements"] = 0
		empty_c["mounted_ids"] = [] as Array[String]
		return empty_c

	var stats := summary_stats()
	var total := int(stats["total_systems"])
	var mounted_count := int(stats["mounted_count"])
	var engaged_count := int(stats["active_engagements"])

	var lines: Array = [
		purse_line(),
		t("panel.civic_martial.summary.counts_line", {
			"mounted": mounted_count,
			"total": total,
			"engaged": engaged_count,
		}),
		t("panel.civic_martial.summary.ready_hint") if mounted_count > 0 else t("panel.civic_martial.summary.empty_hint"),
	]
	var badge := status("active", "panel.civic_martial.badge.active") if mounted_count > 0 else status("idle", "panel.civic_martial.badge.idle")
	var c := card("civic_martial.summary", t("panel.civic_martial.title"), lines, badge, true)
	c["total_systems"] = total
	c["mounted_count"] = mounted_count
	c["active_engagements"] = engaged_count
	c["mounted_ids"] = hub.mounted_ids()
	c["funds"] = coin()
	return c


func cards() -> Array[Dictionary]:
	return system_cards(selected_category)


func system_cards(category_filter: String = "all") -> Array[Dictionary]:
	var clean_cat := category_filter.strip_edges().to_lower()
	if clean_cat == "" or not (clean_cat in CATEGORIES):
		clean_cat = "all"
	var out: Array[Dictionary] = []
	var hub := _hub()
	for hub_id: String in _HubT.HUB_IDS:
		var cat := _HubT.category_for(hub_id)
		if clean_cat != "all" and cat != clean_cat:
			continue
		var snap := hub.system_snapshot(hub_id, player_slot, false) if hub != null else {
			"id": hub_id,
			"category": cat,
			"mounted": false,
			"slot_active": false,
			"metrics": {},
		}
		var is_mnt := bool(snap.get("mounted", false))
		var is_act := bool(snap.get("slot_active", false))
		var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
		var verb_entries := _verb_labels_for(hub_id)
		var actions := _HubT.verbs_for(hub_id)

		var lines: Array = [
			t("panel.civic_martial.role.%s" % hub_id),
			_metric_line(hub_id, metrics) if is_mnt else t("panel.civic_martial.dormant_hint"),
			t("panel.civic_martial.verbs_line", {"verbs": _verb_summary_text(verb_entries)}),
		]
		var badge := status("idle", "panel.civic_martial.badge.dormant")
		if hub == null:
			badge = status("blocked", "panel.civic_martial.badge.unavailable")
		elif is_mnt and is_act and int(metrics.get("command_seq", 0)) > 0:
			badge = status("active", "panel.civic_martial.badge.engaged")
		elif is_mnt:
			badge = status("ready", "panel.civic_martial.badge.mounted")

		var c := card(
			"civic_martial.item.%s" % hub_id,
			t("panel.civic_martial.name.%s" % hub_id),
			lines,
			badge,
			hub != null,
			"" if hub != null else t("error.action.not_ready")
		)
		c["system_id"] = hub_id
		c["category"] = cat
		c["category_label"] = t("panel.civic_martial.category.%s" % cat)
		c["selected"] = selected_system_id == hub_id
		c["mounted"] = is_mnt
		c["slot_active"] = is_act
		c["metrics"] = metrics.duplicate(true)
		c["actions"] = actions
		c["action_details"] = verb_entries
		out.append(c)
	return out


func detail_card(hub_id: String) -> Dictionary:
	var hub := _hub()
	if hub == null:
		return card(
			"civic_martial.detail.%s" % hub_id,
			t("panel.civic_martial.detail.unknown_title"),
			[t("error.action.not_ready")],
			status("blocked", "panel.civic_martial.badge.unavailable"),
			false,
			t("error.action.not_ready")
		)
	if not _HubT.is_valid_hub(hub_id):
		return card(
			"civic_martial.detail.unknown",
			t("panel.civic_martial.detail.unknown_title"),
			[t("panel.civic_martial.detail.unknown_body")],
			status("blocked", "panel.civic_martial.badge.unavailable"),
			false,
			t("panel.civic_martial.detail.unknown_body")
		)

	var snap := hub.system_snapshot(hub_id, player_slot, false)
	var is_mnt := bool(snap.get("mounted", false))
	var is_act := bool(snap.get("slot_active", false))
	var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
	var verb_entries := _verb_labels_for(hub_id)
	var actions := _HubT.verbs_for(hub_id)
	var cmd_count := int(metrics.get("command_seq", 0))
	var cat := _HubT.category_for(hub_id)

	var state_lbl := t("panel.civic_martial.state.dormant")
	var badge := status("idle", "panel.civic_martial.badge.dormant")
	if is_mnt and is_act:
		state_lbl = t("panel.civic_martial.state.joined")
		badge = status("active", "panel.civic_martial.badge.engaged") if cmd_count > 0 else status("ready", "panel.civic_martial.badge.mounted")
	elif is_mnt:
		state_lbl = t("panel.civic_martial.state.visitor")
		badge = status("ready", "panel.civic_martial.badge.mounted")

	var lines: Array = [
		t("panel.civic_martial.role.%s" % hub_id),
		t("panel.civic_martial.detail.standing_line", {"state": state_lbl, "actions": cmd_count}),
		_metric_line(hub_id, metrics) if is_mnt else t("panel.civic_martial.dormant_hint"),
	]
	if is_mnt and is_act:
		lines.append(t("panel.civic_martial.detail.treasury_line", {"amount": int(metrics.get("funds_cp", 0))}))
	lines.append(t("panel.civic_martial.verbs_line", {"verbs": _verb_summary_text(verb_entries)}))

	var c := card(
		"civic_martial.detail.%s" % hub_id,
		t("panel.civic_martial.name.%s" % hub_id),
		lines,
		badge,
		true
	)
	c["system_id"] = hub_id
	c["category"] = cat
	c["category_label"] = t("panel.civic_martial.category.%s" % cat)
	c["mounted"] = is_mnt
	c["slot_active"] = is_act
	c["metrics"] = metrics.duplicate(true)
	c["actions"] = actions
	c["action_details"] = verb_entries
	return c


# ------------------------------------------------------------------ actions

func perform_action(id: String, op: Variant, args: Dictionary = {}) -> Dictionary:
	var op_str := String(op)
	var op_sn := op as StringName if op is StringName else StringName(op_str)
	if session != null and session.has_method(&"submit_sim_command"):
		return submit("civic_martial_action", {
			"system": id,
			"action": op_str,
			"payload": args.duplicate(true),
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
			"system": id,
			"action": op_str,
		}

	var before := coin()
	var r := hub.execute_action(player_slot, id, op_sn, args)
	var after := coin()
	var ok := bool(r.get("ok", false))
	var res: Dictionary = r.get("result", {}) as Dictionary if r.get("result") is Dictionary else {}
	var raw_err := String(r.get("error", ""))
	var msg := ""
	var err := {}
	if ok:
		var sys_name := t("panel.civic_martial.name.%s" % id) if _HubT.is_valid_hub(id) else id
		msg = t("panel.civic_martial.action.succeeded", {"system": sys_name})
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
		"system": id,
		"action": op_str,
	}


func dispatch_action(hub_id: String, action_op: StringName, payload: Dictionary = {}) -> Dictionary:
	return perform_action(hub_id, action_op, payload)


func snapshot() -> Dictionary:
	var hub := _hub()
	return {
		"format": FORMAT,
		"panel_id": PANEL_ID,
		"slot": player_slot,
		"funds": coin(),
		"selected_category": selected_category,
		"selected_system_id": selected_system_id,
		"categories": _category_entries(),
		"summary_stats": summary_stats(),
		"summary": summary_card(),
		"empty_state": empty_state(),
		"cards": cards(),
		"detail": detail_card(selected_system_id) if selected_system_id != "" else {},
		"mounted_ids": hub.mounted_ids() if hub != null else ([] as Array[String]),
	}
