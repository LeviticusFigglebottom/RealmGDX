class_name InstitutionsRealmModel
extends SessionCardsModel
## Headless 26th Panel Model: Institutional Realm Hub (all 12 Tier-2 M12 flagship institutions).
##
## Binds live (duck-typed, null-safe) to either:
##   - `ValleySession` exposing `institutions_hub` / `ensure_institutions_hub()` + `submit_sim_command()`
##   - A direct `InstitutionalRealmHub` instance in standalone unit-test mode
##
## G-34 / G-35 compliant:
##   - Zero hardcoded player-facing English prose or theme nouns (all strings via `UiStrings.t(...)`)
##   - Every card carries colour-blind-safe `{id, tone, mark, word}` status descriptors
##   - MULTIPLAYER_READY: strictly per `player_slot`, zero Nodes, zero Controls, zero singletons, zero raw RNG

const _HubT = preload("res://world/institutions/institutional_realm_hub.gd")

const FORMAT := "realm-institutions-realm-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ backend readers (duck-typed & null-safe)

func _hub() -> _HubT:
	if session == null:
		return null
	if session is _HubT:
		return session as _HubT
	var h_v: Variant = session.get(&"institutions_hub")
	if h_v == null and session.has_method(&"ensure_institutions_hub"):
		h_v = session.call(&"ensure_institutions_hub", player_slot)
	if h_v == null:
		h_v = session.get(&"institutional_hub")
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


func _verb_labels_for(inst_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for op_s: String in _HubT.verbs_for(inst_id):
		out.append({
			"op": op_s,
			"label": t("panel.institutions.verb.%s" % op_s),
		})
	return out


func _verb_summary_text(verb_entries: Array[Dictionary]) -> String:
	var labels: PackedStringArray = PackedStringArray()
	for entry: Dictionary in verb_entries:
		labels.append(String(entry.get("label", "")))
	return ", ".join(labels)


@warning_ignore("integer_division")
func _metric_line(inst_id: String, metrics: Dictionary) -> String:
	match inst_id:
		"royal_mint":  # theme-lint: ok (InstitutionalRealmHub id)
			return t("panel.institutions.metric.%s" % inst_id, {
				"currencies": int(metrics.get("currencies_count", 0)),
				"struck": int(metrics.get("coins_struck_total", 0)),  # theme-lint: ok (RoyalMintSim field)
				"bars": int(metrics.get("bullion_bars_stock", 0)),
			})
		"craft_guild":  # theme-lint: ok (InstitutionalRealmHub id)
			return t("panel.institutions.metric.%s" % inst_id, {
				"guilds": int(metrics.get("guilds_count", 0)),  # theme-lint: ok (CraftGuildSim metric)
				"memberships": int(metrics.get("memberships_count", 0)),
				"hallmarks": int(metrics.get("hallmarks_count", 0)),
			})
		"market_auction":
			return t("panel.institutions.metric.%s" % inst_id, {
				"cartels": int(metrics.get("cartels_count", 0)),
				"lots": int(metrics.get("lots_count", 0)),
				"won": int(metrics.get("lots_won", 0)),
			})
		"plague_medicine":
			return t("panel.institutions.metric.%s" % inst_id, {
				"towns": int(metrics.get("towns_count", 0)),
				"outbreaks": int(metrics.get("active_outbreaks", 0)),
				"batches": int(metrics.get("genuine_theriac_batches", 0)),
			})
		"intrigue":
			return t("panel.institutions.metric.%s" % inst_id, {
				"agents": int(metrics.get("agents_count", 0)),
				"dossiers": int(metrics.get("dossiers_count", 0)),
				"heat_pct": clampi(int(metrics.get("spy_heat_bps", 0)) / 100, 0, 100),
			})
		"noble_dynasty":  # theme-lint: ok (InstitutionalRealmHub id)
			return t("panel.institutions.metric.%s" % inst_id, {
				"realms": int(metrics.get("realms_count", 0)),
				"houses": int(metrics.get("houses_count", 0)),
				"marriages": int(metrics.get("marriages_brokered", 0)),
			})
		"royal_assize":  # theme-lint: ok (InstitutionalRealmHub id)
			var season_lbl := _label_for("panel.institutions.season", String(metrics.get("current_season", "spring")))
			return t("panel.institutions.metric.%s" % inst_id, {
				"season": season_lbl,
				"cases": int(metrics.get("cases_opened", 0)),
				"acquittals": int(metrics.get("acquittals_won", 0)),
			})
		"arcane_academy":
			var rank_lbl := _label_for("panel.institutions.rank", String(metrics.get("rank_token", "initiate")))
			return t("panel.institutions.metric.%s" % inst_id, {
				"rank": rank_lbl,
				"theses": int(metrics.get("theses_count", 0)),
				"ley_nodes": int(metrics.get("ley_nodes_count", 0)),
			})
		"cathedral":  # theme-lint: ok (InstitutionalRealmHub id)
			return t("panel.institutions.metric.%s" % inst_id, {
				"cathedrals": int(metrics.get("cathedrals_count", 0)),  # theme-lint: ok (CathedralMegaprojectSim metric)
				"owned": int(metrics.get("owned_cathedrals_count", 0)),  # theme-lint: ok (CathedralMegaprojectSim metric)
				"blocks": int(metrics.get("blocks_quarried", 0)),
			})
		"troupe":
			return t("panel.institutions.metric.%s" % inst_id, {
				"troupes": int(metrics.get("troupes_count", 0)),
				"shows": int(metrics.get("performances_staged", 0)),
				"fame_pct": clampi(int(metrics.get("fame_bp", 0)) / 100, 0, 100),
			})
		"rumour_contracts":
			return t("panel.institutions.metric.%s" % inst_id, {
				"open": int(metrics.get("open_contracts_count", 0)),
				"accepted": int(metrics.get("accepted_count", 0)),
				"resolved": int(metrics.get("resolved_count", 0)),
			})
		"university":
			var deg_lbl := _label_for("panel.institutions.degree", String(metrics.get("degree_token", "unenrolled")))
			return t("panel.institutions.metric.%s" % inst_id, {
				"universities": int(metrics.get("universities_count", 0)),
				"degree": deg_lbl,
				"mastery_pct": clampi(int(metrics.get("mastery_bp", 0)) / 100, 0, 100),
			})
		_:
			return t("panel.institutions.dormant_hint")


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var hub := _hub()
	if hub == null:
		var empty_c := card(
			"institutions.summary",
			t("panel.institutions.title"),
			[t("error.action.not_ready")],
			status("blocked", "panel.institutions.badge.unavailable"),
			false,
			t("error.action.not_ready")
		)
		empty_c["total_institutions"] = _HubT.INSTITUTION_IDS.size()
		empty_c["mounted_count"] = 0
		empty_c["active_engagements"] = 0
		empty_c["mounted_ids"] = [] as Array[String]
		return empty_c

	var total := _HubT.INSTITUTION_IDS.size()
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
		t("panel.institutions.summary.counts_line", {
			"mounted": mounted_count,
			"total": total,
			"engaged": engaged_count,
		}),
		t("panel.institutions.summary.ready_hint") if mounted_count > 0 else t("panel.institutions.summary.empty_hint"),
	]
	var badge := status("active", "panel.institutions.badge.active") if mounted_count > 0 else status("idle", "panel.institutions.badge.idle")
	var c := card("institutions.summary", t("panel.institutions.title"), lines, badge, true)
	c["total_institutions"] = total
	c["mounted_count"] = mounted_count
	c["active_engagements"] = engaged_count
	c["mounted_ids"] = hub.mounted_ids()
	c["funds"] = coin()
	return c


func institution_cards() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hub := _hub()
	for inst_id: String in _HubT.INSTITUTION_IDS:
		var snap := hub.institution_snapshot(inst_id, player_slot, false) if hub != null else {"id": inst_id, "mounted": false, "slot_active": false, "metrics": {}}
		var is_mnt := bool(snap.get("mounted", false))
		var is_act := bool(snap.get("slot_active", false))
		var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
		var verb_entries := _verb_labels_for(inst_id)
		var actions := _HubT.verbs_for(inst_id)

		var lines: Array = [
			t("panel.institutions.role.%s" % inst_id),
			_metric_line(inst_id, metrics) if is_mnt else t("panel.institutions.dormant_hint"),
			t("panel.institutions.verbs_line", {"verbs": _verb_summary_text(verb_entries)}),
		]
		var badge := status("idle", "panel.institutions.badge.dormant")
		if hub == null:
			badge = status("blocked", "panel.institutions.badge.unavailable")
		elif is_mnt and is_act and int(metrics.get("command_seq", 0)) > 0:
			badge = status("active", "panel.institutions.badge.engaged")
		elif is_mnt:
			badge = status("ready", "panel.institutions.badge.mounted")

		var c := card(
			"institutions.item.%s" % inst_id,
			t("panel.institutions.name.%s" % inst_id),
			lines,
			badge,
			hub != null,
			"" if hub != null else t("error.action.not_ready")
		)
		c["institution_id"] = inst_id
		c["mounted"] = is_mnt
		c["slot_active"] = is_act
		c["metrics"] = metrics.duplicate(true)
		c["actions"] = actions
		c["action_details"] = verb_entries
		out.append(c)
	return out


func detail_card(inst_id: String) -> Dictionary:
	var hub := _hub()
	if hub == null:
		return card(
			"institutions.detail.%s" % inst_id,
			t("panel.institutions.detail.unknown_title"),
			[t("error.action.not_ready")],
			status("blocked", "panel.institutions.badge.unavailable"),
			false,
			t("error.action.not_ready")
		)
	if not _HubT.is_valid_institution(inst_id):
		return card(
			"institutions.detail.unknown",
			t("panel.institutions.detail.unknown_title"),
			[t("panel.institutions.detail.unknown_body")],
			status("blocked", "panel.institutions.badge.unavailable"),
			false,
			t("panel.institutions.detail.unknown_body")
		)

	var snap := hub.institution_snapshot(inst_id, player_slot, false)
	var is_mnt := bool(snap.get("mounted", false))
	var is_act := bool(snap.get("slot_active", false))
	var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
	var verb_entries := _verb_labels_for(inst_id)
	var actions := _HubT.verbs_for(inst_id)
	var cmd_count := int(metrics.get("command_seq", 0))

	var state_lbl := t("panel.institutions.state.dormant")
	var badge := status("idle", "panel.institutions.badge.dormant")
	if is_mnt and is_act:
		state_lbl = t("panel.institutions.state.joined")
		badge = status("active", "panel.institutions.badge.engaged") if cmd_count > 0 else status("ready", "panel.institutions.badge.mounted")
	elif is_mnt:
		state_lbl = t("panel.institutions.state.visitor")
		badge = status("ready", "panel.institutions.badge.mounted")

	var lines: Array = [
		t("panel.institutions.role.%s" % inst_id),
		t("panel.institutions.detail.standing_line", {"state": state_lbl, "actions": cmd_count}),
		_metric_line(inst_id, metrics) if is_mnt else t("panel.institutions.dormant_hint"),
	]
	if is_mnt and is_act:
		lines.append(t("panel.institutions.detail.treasury_line", {"amount": int(metrics.get("funds_cp", 0))}))
	lines.append(t("panel.institutions.verbs_line", {"verbs": _verb_summary_text(verb_entries)}))

	var c := card(
		"institutions.detail.%s" % inst_id,
		t("panel.institutions.name.%s" % inst_id),
		lines,
		badge,
		true
	)
	c["institution_id"] = inst_id
	c["mounted"] = is_mnt
	c["slot_active"] = is_act
	c["metrics"] = metrics.duplicate(true)
	c["actions"] = actions
	c["action_details"] = verb_entries
	return c


# ------------------------------------------------------------------ actions

func dispatch_action(inst_id: String, action_op: StringName, payload: Dictionary = {}) -> Dictionary:
	var op_str := String(action_op)
	if session != null and session.has_method(&"submit_sim_command"):
		return submit("institution_action", {
			"institution": inst_id,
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
	var r := hub.execute_action(player_slot, inst_id, action_op, payload)
	var after := coin()
	var ok := bool(r.get("ok", false))
	var res: Dictionary = r.get("result", {}) as Dictionary if r.get("result") is Dictionary else {}
	var raw_err := String(r.get("error", ""))
	var msg := ""
	var err := {}
	if ok:
		var inst_name := t("panel.institutions.name.%s" % inst_id) if _HubT.is_valid_institution(inst_id) else inst_id
		msg = t("panel.institutions.action.succeeded", {"institution": inst_name})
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
		"institution": inst_id,
		"action": op_str,
	}


func snapshot() -> Dictionary:
	var hub := _hub()
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"summary": summary_card(),
		"institutions": institution_cards(),
		"mounted_ids": hub.mounted_ids() if hub != null else ([] as Array[String]),
	}
