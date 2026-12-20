class_name RealmArtisansModel
extends SessionCardsModel
## Headless 29th Panel Model: Realm Artisans Hub (12 standalone M12 guild & master
## artisan craft simulation engines).
##
## Binds live (duck-typed, null-safe) to either:
##   - `ValleySession` exposing `artisans_hub` / `ensure_artisans_hub(player_slot)` + `submit_sim_command()`
##   - A direct `RealmArtisansHub` instance in standalone unit-test mode
##
## G-34 / G-35 compliant:
##   - Zero hardcoded player-facing English prose or fantasy theme nouns (all copy via `UiStrings.t("panel.artisans.*")`)
##   - Every card carries colour-blind-safe `{id, tone, mark, word}` status descriptors
##   - MULTIPLAYER_READY: strictly per `player_slot`, zero Nodes, zero Controls, zero singletons, zero raw RNG

const _HubT = preload("res://world/artisans/realm_artisans_hub.gd")

const PANEL_ID := "artisans"
const FORMAT := "realm-artisans-model/1"

var selected_category: String = "all"
var selected_artisan_id: String = ""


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


func select_artisan(artisan_id: String) -> String:
	var clean := artisan_id.strip_edges().to_lower()
	if clean == "" or _HubT.is_valid_artisan(clean):
		selected_artisan_id = clean
	return selected_artisan_id


# ------------------------------------------------------------------ backend readers (duck-typed & null-safe)

func _hub() -> _HubT:
	if session == null:
		return null
	if session is _HubT:
		return session as _HubT
	var h_v: Variant = session.get(&"artisans_hub")
	if h_v == null and session.has_method(&"ensure_artisans_hub"):
		h_v = session.call(&"ensure_artisans_hub", player_slot)
	return h_v as _HubT if h_v is _HubT else null


func coin() -> int:
	if session == null:
		return 0
	if session is _HubT:
		return (session as _HubT).slot_coin_cp(player_slot)
	return super.coin()


func _verb_labels_for(artisan_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for op_s: String in _HubT.verbs_for(artisan_id):
		out.append({
			"op": op_s,
			"label": t("panel.artisans.verb.%s" % op_s),
		})
	return out


func _verb_summary_text(verb_entries: Array[Dictionary]) -> String:
	var labels: PackedStringArray = PackedStringArray()
	for entry: Dictionary in verb_entries:
		labels.append(String(entry.get("label", "")))
	return ", ".join(labels)


func _metric_line(artisan_id: String, metrics: Dictionary) -> String:
	match artisan_id:
		"royal_armoury":  # theme-lint: ok (canonical id)
			return t("panel.artisans.metric.%s" % artisan_id, {
				"arsenals": int(metrics.get("arsenals_count", 0)),
				"pieces": int(metrics.get("pieces_count", 0)),
				"proofs": int(metrics.get("proofs_passed", 0)),
			})
		"goldsmith_lapidary":  # theme-lint: ok (canonical id)
			return t("panel.artisans.metric.%s" % artisan_id, {
				"workshops": int(metrics.get("workshops_count", 0)),
				"gems": int(metrics.get("gems_cut", 0)),
				"enamels": int(metrics.get("enamels_vitrified", 0)),
			})
		"ceramics_majolica":
			return t("panel.artisans.metric.%s" % artisan_id, {
				"potteries": int(metrics.get("potteries_count", 0)),
				"batches": int(metrics.get("batches_count", 0)),
				"firings": int(metrics.get("flawless_firings", 0)),
			})
		"chandlers_perfumery":
			return t("panel.artisans.metric.%s" % artisan_id, {
				"workshops": int(metrics.get("workshops_count", 0)),
				"wax": int(metrics.get("wax_batches_count", 0)),
				"soaps": int(metrics.get("soap_batches_cured", 0)),
				"perfumes": int(metrics.get("perfumes_distilled", 0)),
			})
		"buon_fresco":
			return t("panel.artisans.metric.%s" % artisan_id, {
				"workshops": int(metrics.get("workshops_count", 0)),
				"lime": int(metrics.get("lime_batches_aged", 0)),
				"pigments": int(metrics.get("pigments_ground", 0)),
				"cycles": int(metrics.get("cycles_carbonated", 0)),
			})
		"horology_bell":
			return t("panel.artisans.metric.%s" % artisan_id, {
				"towers": int(metrics.get("towers_count", 0)),
				"clocks": int(metrics.get("clocks_count", 0)),
				"bells": int(metrics.get("bells_count", 0)),
				"instruments": int(metrics.get("instruments_count", 0)),
			})
		"luthier_organ":
			return t("panel.artisans.metric.%s" % artisan_id, {
				"ateliers": int(metrics.get("ateliers_count", 0)),
				"lots": int(metrics.get("tonewood_lots_count", 0)),
				"instruments": int(metrics.get("instruments_count", 0)),
			})
		"optics_lens":
			return t("panel.artisans.metric.%s" % artisan_id, {
				"blanks": int(metrics.get("blanks_commissioned", 0)),
				"instruments": int(metrics.get("instruments_ground", 0)),
				"lighthouses": int(metrics.get("lighthouses_maintained", 0)),
			})
		"papermill_vellum":
			return t("panel.artisans.metric.%s" % artisan_id, {
				"mills": int(metrics.get("mills_count", 0)),
				"reams": int(metrics.get("reams_stamped", 0)),
				"vellum": int(metrics.get("vellum_packs", 0)),
			})
		"sculptor_foundry":  # theme-lint: ok (canonical id)
			return t("panel.artisans.metric.%s" % artisan_id, {
				"sites": int(metrics.get("sites_count", 0)),
				"monoliths": int(metrics.get("monoliths_extracted", 0)),
				"statues": int(metrics.get("statues_carved", 0)),
				"casts": int(metrics.get("casts_completed", 0)),
			})
		"tannery_saddlery":  # theme-lint: ok (canonical id)
			return t("panel.artisans.metric.%s" % artisan_id, {
				"yards": int(metrics.get("yards_count", 0)),
				"batches": int(metrics.get("batches_count", 0)),
				"products": int(metrics.get("products_count", 0)),
			})
		"wheelwright_carriage":  # theme-lint: ok (canonical id)
			return t("panel.artisans.metric.%s" % artisan_id, {
				"workshops": int(metrics.get("workshops_count", 0)),
				"wheels": int(metrics.get("wheels_count", 0)),
				"coaches": int(metrics.get("carriages_count", 0)),  # theme-lint: ok (canonical id)
			})
		_:
			return t("panel.artisans.dormant_hint")


# ------------------------------------------------------------------ categories, stats & empty state

func categories() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cat_id: String in _HubT.CATEGORY_IDS:
		var cnt := 0
		if cat_id == "all":
			cnt = _HubT.ARTISAN_IDS.size()
		else:
			for aid: String in _HubT.ARTISAN_IDS:
				if _HubT.category_for(aid) == cat_id:
					cnt += 1
		out.append({
			"id": cat_id,
			"label": t("panel.artisans.category.%s" % cat_id),
			"selected": cat_id == selected_category,
			"count": cnt,
		})
	return out


func summary_stats() -> Dictionary:
	var hub := _hub()
	var total := _HubT.ARTISAN_IDS.size()
	var visible := 0
	for aid: String in _HubT.ARTISAN_IDS:
		if selected_category == "all" or _HubT.category_for(aid) == selected_category:
			visible += 1
	if hub == null:
		return {
			"available": false,
			"total_artisans": total,
			"mounted_count": 0,
			"engaged_count": 0,
			"visible_count": visible,
			"funds": coin(),
			"selected_category": selected_category,
			"selected_artisan": selected_artisan_id,
			"mounted_ids": [] as Array[String],
		}
	var sum := hub.summary_for_slot(player_slot)
	return {
		"available": true,
		"total_artisans": int(sum.get("total_artisans", total)),
		"mounted_count": int(sum.get("mounted_count", 0)),
		"engaged_count": int(sum.get("engaged_count", 0)),
		"visible_count": visible,
		"funds": coin(),
		"selected_category": selected_category,
		"selected_artisan": selected_artisan_id,
		"mounted_ids": sum.get("mounted_ids", [] as Array[String]),
	}


func empty_state() -> Dictionary:
	var stats := summary_stats()
	if not bool(stats.get("available", false)):
		return {
			"visible": true,
			"reason": "unavailable",
			"title": t("panel.artisans.empty.unavailable_title"),
			"body": t("panel.artisans.empty.unavailable_body"),
			"status": status("blocked", "panel.artisans.badge.unavailable"),
		}
	if int(stats.get("mounted_count", 0)) == 0:
		return {
			"visible": true,
			"reason": "dormant",
			"title": t("panel.artisans.empty.dormant_title"),
			"body": t("panel.artisans.empty.dormant_body"),
			"status": status("idle", "panel.artisans.badge.idle"),
		}
	return {
		"visible": false,
		"reason": "",
		"title": "",
		"body": "",
		"status": status("active", "panel.artisans.badge.active"),
	}


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var hub := _hub()
	var total := _HubT.ARTISAN_IDS.size()
	if hub == null:
		var empty_c := card(
			"artisans.summary",
			t("panel.artisans.title"),
			[t("panel.artisans.not_ready")],
			status("blocked", "panel.artisans.badge.unavailable"),
			false,
			t("panel.artisans.not_ready")
		)
		empty_c["total_artisans"] = total
		empty_c["mounted_count"] = 0
		empty_c["active_engagements"] = 0
		empty_c["mounted_ids"] = [] as Array[String]
		return empty_c

	var stats := summary_stats()
	var mounted_count := int(stats.get("mounted_count", 0))
	var engaged_count := int(stats.get("engaged_count", 0))

	var lines: Array = [
		t("panel.artisans.summary.funds_line", {"amount": coin()}),
		t("panel.artisans.summary.counts_line", {
			"mounted": mounted_count,
			"total": total,
			"engaged": engaged_count,
		}),
		t("panel.artisans.summary.ready_hint") if mounted_count > 0 else t("panel.artisans.summary.empty_hint"),
	]
	var badge := status("active", "panel.artisans.badge.active") if mounted_count > 0 else status("idle", "panel.artisans.badge.idle")
	var c := card("artisans.summary", t("panel.artisans.title"), lines, badge, true)
	c["total_artisans"] = total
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

	for aid: String in _HubT.ARTISAN_IDS:
		var cat := _HubT.category_for(aid)
		if eff_cat != "all" and cat != eff_cat:
			continue
		var snap := hub.artisan_snapshot(aid, player_slot, false) if hub != null else {"id": aid, "category": cat, "mounted": false, "slot_active": false, "metrics": {}}
		var is_mnt := bool(snap.get("mounted", false))
		var is_act := bool(snap.get("slot_active", false))
		var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
		var verb_entries := _verb_labels_for(aid)
		var actions := _HubT.verbs_for(aid)

		var lines: Array = [
			t("panel.artisans.role.%s" % aid),
			_metric_line(aid, metrics) if is_mnt else t("panel.artisans.dormant_hint"),
			t("panel.artisans.verbs_line", {"verbs": _verb_summary_text(verb_entries)}),
		]
		var badge := status("idle", "panel.artisans.badge.dormant")
		if hub == null:
			badge = status("blocked", "panel.artisans.badge.unavailable")
		elif is_mnt and is_act and int(metrics.get("command_seq", 0)) > 0:
			badge = status("active", "panel.artisans.badge.engaged")
		elif is_mnt:
			badge = status("ready", "panel.artisans.badge.mounted")

		var c := card(
			"artisans.item.%s" % aid,
			t("panel.artisans.name.%s" % aid),
			lines,
			badge,
			hub != null,
			"" if hub != null else t("panel.artisans.not_ready")
		)
		c["artisan_id"] = aid
		c["category"] = cat
		c["category_label"] = t("panel.artisans.category.%s" % cat)
		c["selected"] = (aid == selected_artisan_id)
		c["mounted"] = is_mnt
		c["slot_active"] = is_act
		c["metrics"] = metrics.duplicate(true)
		c["actions"] = actions
		c["action_details"] = verb_entries
		out.append(c)
	return out


func artisan_cards(category_override: String = "") -> Array[Dictionary]:
	return cards(category_override)


func detail_card(artisan_id: String = "") -> Dictionary:
	var aid := artisan_id.strip_edges().to_lower()
	if aid == "":
		aid = selected_artisan_id
	var hub := _hub()
	if hub == null:
		return card(
			"artisans.detail.%s" % aid,
			t("panel.artisans.detail.unknown_title"),
			[t("panel.artisans.not_ready")],
			status("blocked", "panel.artisans.badge.unavailable"),
			false,
			t("panel.artisans.not_ready")
		)
	if not _HubT.is_valid_artisan(aid):
		return card(
			"artisans.detail.unknown",
			t("panel.artisans.detail.unknown_title"),
			[t("panel.artisans.detail.unknown_body")],
			status("blocked", "panel.artisans.badge.unavailable"),
			false,
			t("panel.artisans.detail.unknown_body")
		)

	var snap := hub.artisan_snapshot(aid, player_slot, false)
	var is_mnt := bool(snap.get("mounted", false))
	var is_act := bool(snap.get("slot_active", false))
	var metrics: Dictionary = snap.get("metrics", {}) as Dictionary if snap.get("metrics") is Dictionary else {}
	var verb_entries := _verb_labels_for(aid)
	var actions := _HubT.verbs_for(aid)
	var cmd_count := int(metrics.get("command_seq", 0))
	var cat := _HubT.category_for(aid)

	var state_lbl := t("panel.artisans.state.dormant")
	var badge := status("idle", "panel.artisans.badge.dormant")
	if is_mnt and is_act:
		state_lbl = t("panel.artisans.state.joined")
		badge = status("active", "panel.artisans.badge.engaged") if cmd_count > 0 else status("ready", "panel.artisans.badge.mounted")
	elif is_mnt:
		state_lbl = t("panel.artisans.state.visitor")
		badge = status("ready", "panel.artisans.badge.mounted")

	var lines: Array = [
		t("panel.artisans.role.%s" % aid),
		t("panel.artisans.detail.standing_line", {"state": state_lbl, "actions": cmd_count}),
		_metric_line(aid, metrics) if is_mnt else t("panel.artisans.dormant_hint"),
	]
	if is_mnt and is_act:
		lines.append(t("panel.artisans.detail.treasury_line", {"amount": int(metrics.get("funds_cp", 0))}))
	lines.append(t("panel.artisans.verbs_line", {"verbs": _verb_summary_text(verb_entries)}))

	var c := card(
		"artisans.detail.%s" % aid,
		t("panel.artisans.name.%s" % aid),
		lines,
		badge,
		true
	)
	c["artisan_id"] = aid
	c["category"] = cat
	c["category_label"] = t("panel.artisans.category.%s" % cat)
	c["mounted"] = is_mnt
	c["slot_active"] = is_act
	c["metrics"] = metrics.duplicate(true)
	c["actions"] = actions
	c["action_details"] = verb_entries
	return c


# ------------------------------------------------------------------ actions

func perform_action(artisan_id: String, op: Variant, args: Dictionary = {}) -> Dictionary:
	var op_str := String(op)
	if session != null and session.has_method(&"submit_sim_command"):
		var routed := submit("artisan_action", {
			"artisan": artisan_id,
			"action": op_str,
			"payload": args.duplicate(true),
		})
		routed["artisan"] = artisan_id
		routed["action"] = op_str
		return routed

	var hub := _hub()
	if hub == null:
		return {
			"ok": false,
			"message": t("panel.artisans.not_ready"),
			"funds_before": 0,
			"funds_after": 0,
			"funds_delta": 0,
			"error": error_message("not initialized"),
			"result": {},
			"artisan": artisan_id,
			"action": op_str,
		}

	var before := coin()
	var r := hub.execute_action(player_slot, artisan_id, StringName(op_str), args)
	var after := coin()
	var ok := bool(r.get("ok", false))
	var res: Dictionary = r.get("result", {}) as Dictionary if r.get("result") is Dictionary else {}
	var raw_err := String(r.get("error", ""))
	var msg := ""
	var err := {}
	if ok:
		var art_name := t("panel.artisans.name.%s" % artisan_id) if _HubT.is_valid_artisan(artisan_id) else artisan_id
		msg = t("panel.artisans.action.succeeded", {"artisan": art_name})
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
		"artisan": artisan_id,
		"action": op_str,
	}


## Convenience alias matching `RealmEnterpriseModel.dispatch_action(...)`.
func dispatch_action(artisan_id: String, action_op: Variant, payload: Dictionary = {}) -> Dictionary:
	return perform_action(artisan_id, action_op, payload)


func snapshot() -> Dictionary:
	var hub := _hub()
	return {
		"panel_id": PANEL_ID,
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"selected_category": selected_category,
		"selected_artisan": selected_artisan_id,
		"categories": categories(),
		"summary": summary_card(),
		"summary_stats": summary_stats(),
		"empty_state": empty_state(),
		"cards": cards(),
		"artisans": artisan_cards("all"),
		"detail": detail_card(selected_artisan_id) if selected_artisan_id != "" else {},
		"mounted_ids": hub.mounted_ids() if hub != null else ([] as Array[String]),
	}
