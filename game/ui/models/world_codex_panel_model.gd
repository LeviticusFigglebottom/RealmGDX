class_name WorldCodexPanelModel
extends SessionCardsModel
## Headless World Codex Panel Model (10 chapters, 916 entries, per-slot fog-of-lore & bookmarks).
##
## Binds duck-typed to `ValleySession.ensure_codex()` (`WorldCodexModel`) or an attached standalone
## `WorldCodexModel` instance, routing discovery and bookmark mutations through `submit_sim_command()`
## (`codex_discover_entry`, `codex_bookmark_entry`) with direct standalone fallback.
##
## MULTIPLAYER_READY: strictly per `player_slot`; zero Nodes, zero Controls, zero singletons, zero raw RNG.

const FORMAT := "realm-world-codex-panel-model/1"

var _codex_override: WorldCodexModel = null


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


## Optional standalone binder for tests or screens without a live ValleySession.
func bind_codex(p_codex: WorldCodexModel) -> void:
	_codex_override = p_codex


func _call_ensure(method_name: StringName) -> Variant:
	if session == null or not session.has_method(method_name):
		return null
	var argc := -1
	for m: Dictionary in session.get_method_list():
		if String(m.get("name", "")) == String(method_name):
			argc = (m.get("args", []) as Array).size()
			break
	if argc == 0:
		return session.call(method_name)
	return session.call(method_name, player_slot)


func _codex() -> WorldCodexModel:
	if _codex_override != null:
		return _codex_override
	if session is WorldCodexModel:
		return session as WorldCodexModel
	if session == null:
		return null
	var c: Variant = _call_ensure(&"ensure_codex")
	if c is WorldCodexModel:
		return c as WorldCodexModel
	for prop: StringName in [&"codex", &"world_codex"]:
		var pv: Variant = session.get(prop)
		if pv is WorldCodexModel:
			return pv as WorldCodexModel
	return null


func _ensure_slot_registered(c: WorldCodexModel) -> void:
	if c != null and not c.has_slot(player_slot):
		c.register_slot(player_slot)


func _chapter_title(chapter_id: String) -> String:
	var cid := chapter_id.strip_edges().to_lower()
	var key := "codex.chapter.%s" % cid
	if strings.has_key(key):
		return t(key)
	if WorldCodexModel.CHAPTER_META.has(cid):
		return t(String((WorldCodexModel.CHAPTER_META[cid] as Dictionary).get("title", cid)))
	return cid.replace("_", " ").capitalize()


func _format_pct_from_bps(bps: int) -> String:
	@warning_ignore("integer_division")
	var whole := clampi(bps, 0, 10000) / 100
	var frac := (clampi(bps, 0, 10000) % 100) / 10
	return "%d.%d" % [whole, frac]


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var c := _codex()
	if c == null:
		return card(
			"codex.summary",
			t("codex.title"),
			[t("error.action.not_ready")],
			status("idle", "codex.status.unavailable"),
			false,
			t("error.action.not_ready")
		)
	_ensure_slot_registered(c)
	var comp := c.get_completion_summary(player_slot)
	var disc := int(comp.get("discovered_total", 0))
	var tot := int(comp.get("total_entries", 0))
	var bmark := int(comp.get("bookmarked_total", 0))
	var bps := int(comp.get("completion_bps", 0))
	var chaps := c.get_chapter_order()

	var lines: Array = [
		t("codex.summary.progress", {
			"discovered": disc,
			"total": tot,
			"pct": _format_pct_from_bps(bps),
		}),
		tp("codex.summary.bookmarks", bmark),
		tp("codex.summary.chapters", chaps.size()),
	]

	var badge := status("info", "codex.status.uncharted")
	if tot > 0 and disc >= tot:
		badge = status("ready", "codex.status.complete")
	elif disc > 0:
		badge = status("active", "codex.status.in_progress")

	var cd := card("codex.summary", t("codex.title"), lines, badge, true)
	cd["discovered_total"] = disc
	cd["total_entries"] = tot
	cd["bookmarked_total"] = bmark
	cd["completion_bps"] = bps
	cd["completion_pct"] = float(comp.get("completion_pct", 0.0))
	cd["chapter_count"] = chaps.size()
	return cd


func chapter_cards() -> Array:
	var out: Array = []
	var c := _codex()
	if c == null:
		return out
	_ensure_slot_registered(c)
	var comp := c.get_completion_summary(player_slot)
	var by_ch: Dictionary = comp.get("by_chapter", {}) if comp.get("by_chapter") is Dictionary else {}

	for cid: String in c.get_chapter_order():
		var row: Dictionary = by_ch.get(cid, {}) if by_ch.get(cid) is Dictionary else {}
		var dc := int(row.get("discovered", 0))
		var tot := int(row.get("total", 0))
		var bc := int(row.get("bookmarked", 0))
		var bps := int(row.get("completion_bps", 0))
		var meta: Dictionary = WorldCodexModel.CHAPTER_META.get(cid, {}) if WorldCodexModel.CHAPTER_META.has(cid) else {}
		var roman := String(meta.get("roman", ""))

		var lines: Array = [
			t("codex.chapter.progress", {
				"discovered": dc,
				"total": tot,
				"pct": _format_pct_from_bps(bps),
			}),
			tp("codex.chapter.bookmarks", bc),
		]

		var badge := status("info", "codex.status.uncharted")
		if tot <= 0:
			badge = status("idle", "codex.status.empty")
		elif dc >= tot:
			badge = status("ready", "codex.status.complete")
		elif dc > 0:
			badge = status("active", "codex.status.in_progress")

		var cd := card("codex.chapter.%s" % cid, _chapter_title(cid), lines, badge, tot > 0)
		cd["chapter_id"] = cid
		cd["roman"] = roman
		cd["discovered"] = dc
		cd["total"] = tot
		cd["bookmarked"] = bc
		cd["completion_bps"] = bps
		cd["completion_pct"] = float(row.get("completion_pct", 0.0))
		out.append(cd)
	return out


func entry_cards(chapter: String = "", query: String = "", only_bookmarked: bool = false, limit: int = 32) -> Array:
	var out: Array = []
	var c := _codex()
	if c == null or limit <= 0:
		return out
	_ensure_slot_registered(c)

	var cf := chapter.strip_edges().to_lower()
	if cf != "" and not (cf in c.get_chapter_order()):
		return out

	var opts := {
		"chapter": cf,
		"slot": player_slot,
		"bookmarked_only": only_bookmarked,
		"empty_returns_all": true,
	}
	var matches: Array[Dictionary] = c.search(query, opts)
	var cap := mini(matches.size(), limit)
	for i in cap:
		var e: Dictionary = matches[i]
		var eid := String(e.get("id", ""))
		var ech := String(e.get("chapter", ""))
		var disc := bool(e.get("discovered", false))
		var bmark := bool(e.get("bookmarked", false))
		var raw_title := String(e.get("title", "")).strip_edges()
		var title := raw_title if raw_title != "" else t("codex.entry.untitled")

		var lines: Array = [
			t("codex.entry.chapter_line", {"chapter": _chapter_title(ech)}),
		]
		var vis_sum := String(e.get("visible_summary", "")).strip_edges()
		if vis_sum != "":
			lines.append(vis_sum)
		if bmark:
			lines.append(t("codex.entry.bookmarked_note"))

		var badge := status("idle", "codex.status.uncharted")
		if disc and bmark:
			badge = status("ready", "codex.status.bookmarked")
		elif disc:
			badge = status("active", "codex.status.discovered")
		elif bmark:
			badge = status("caution", "codex.status.bookmarked")

		var cd := card("codex.entry.%s" % eid, title, lines, badge, true)
		cd["entry_id"] = eid
		cd["slug"] = String(e.get("slug", ""))
		cd["chapter"] = ech
		cd["kind"] = String(e.get("kind", ""))
		cd["group"] = String(e.get("group", ""))
		cd["rollout"] = String(e.get("rollout", ""))
		cd["discovered"] = disc
		cd["bookmarked"] = bmark
		cd["discovered_tick"] = int(e.get("discovered_tick", -1))
		cd["discovery_source"] = String(e.get("discovery_source", ""))
		cd["tags"] = (e.get("tags", []) as Array).duplicate()
		out.append(cd)
	return out


func detail_card(entry_id: String) -> Dictionary:
	var c := _codex()
	if c == null:
		return card(
			"codex.detail.unavailable",
			t("codex.detail.not_found_title"),
			[t("error.action.not_ready")],
			status("idle", "codex.status.unavailable"),
			false,
			t("error.action.not_ready")
		)
	_ensure_slot_registered(c)
	var e := c.get_entry_for_slot(player_slot, entry_id)
	if e.is_empty():
		return card(
			"codex.detail.missing",
			t("codex.detail.not_found_title"),
			[t("error.action.not_found")],
			status("blocked"),
			false,
			t("error.action.not_found")
		)

	var eid := String(e.get("id", entry_id))
	var ech := String(e.get("chapter", ""))
	var kind := String(e.get("kind", ""))
	var disc := bool(e.get("discovered", false))
	var bmark := bool(e.get("bookmarked", false))
	var disc_tick := int(e.get("discovered_tick", -1))
	var disc_src := String(e.get("discovery_source", "")).strip_edges()
	var raw_title := String(e.get("title", "")).strip_edges()
	var title := raw_title if raw_title != "" else t("codex.entry.untitled")

	var lines: Array = [
		t("codex.detail.meta_line", {
			"chapter": _chapter_title(ech),
			"kind": kind.replace("_", " ").capitalize(),
		}),
	]
	if disc:
		lines.append(t("codex.detail.discovered_line", {
			"tick": maxi(0, disc_tick),
			"source": disc_src.replace("_", " ") if disc_src != "" else t("codex.detail.source_field"),
		}))
	else:
		lines.append(t("codex.detail.fog_line"))

	var vis_sum := String(e.get("visible_summary", "")).strip_edges()
	if vis_sum != "":
		lines.append(vis_sum)
	if disc:
		var notes := String(e.get("visible_field_notes", "")).strip_edges()
		if notes != "" and notes != vis_sum:
			lines.append(notes)

	var tags_raw: Array = e.get("tags", []) if e.get("tags") is Array else []
	if not tags_raw.is_empty():
		var t_strs: Array[String] = []
		for tv: Variant in tags_raw.slice(0, 8):
			t_strs.append(String(tv))
		lines.append(t("codex.detail.tags_line", {"tags": ", ".join(t_strs)}))

	lines.append(t("codex.detail.bookmarked_yes") if bmark else t("codex.detail.bookmarked_no"))

	var badge := status("idle", "codex.status.uncharted")
	if disc and bmark:
		badge = status("ready", "codex.status.bookmarked")
	elif disc:
		badge = status("active", "codex.status.discovered")
	elif bmark:
		badge = status("caution", "codex.status.bookmarked")

	var cd := card("codex.detail.%s" % eid, title, lines, badge, true)
	cd["entry_id"] = eid
	cd["slug"] = String(e.get("slug", ""))
	cd["chapter"] = ech
	cd["kind"] = kind
	cd["discovered"] = disc
	cd["bookmarked"] = bmark
	cd["discovered_tick"] = disc_tick
	cd["discovery_source"] = disc_src
	cd["visible_summary"] = vis_sum
	cd["visible_field_notes"] = String(e.get("visible_field_notes", ""))
	cd["tags"] = tags_raw.duplicate()
	cd["meta"] = (e.get("meta", {}) as Dictionary).duplicate(true) if e.get("meta") is Dictionary else {}
	return cd


# ------------------------------------------------------------------ actions (CommandBus + standalone fallback)

func _direct_result(op: String, raw_res: Dictionary) -> Dictionary:
	var before := coin()
	var ok := bool(raw_res.get("ok", false))
	var msg := ""
	var err := {}
	if ok:
		var key := "card.done.%s" % op
		msg = t(key, {"amount": before}) if strings.has_key(key) else t("card.done.generic")
	else:
		err = error_message(String(raw_res.get("error", "generic")))
		msg = String(err["text"])
	return {
		"ok": ok,
		"message": msg,
		"funds_before": before,
		"funds_after": before,
		"funds_delta": 0,
		"error": err,
		"result": raw_res,
	}


func discover(entry_id: String, source: String = "field_observation") -> Dictionary:
	var eid := entry_id.strip_edges()
	if session != null and session.has_method(&"submit_sim_command") and _codex_override == null:
		return submit("codex_discover_entry", {"entry_id": eid, "source": source})
	var c := _codex()
	if c == null:
		return {"ok": false, "message": t("error.action.not_ready"), "error": error_message("not initialized")}
	_ensure_slot_registered(c)
	return _direct_result("codex_discover_entry", c.discover_entry(player_slot, eid, source))


func toggle_bookmark(entry_id: String) -> Dictionary:
	var eid := entry_id.strip_edges()
	if session != null and session.has_method(&"submit_sim_command") and _codex_override == null:
		return submit("codex_bookmark_entry", {"entry_id": eid})
	var c := _codex()
	if c == null:
		return {"ok": false, "message": t("error.action.not_ready"), "error": error_message("not initialized")}
	_ensure_slot_registered(c)
	return _direct_result("codex_bookmark_entry", c.toggle_bookmark(player_slot, eid))


func sync_chronicle() -> Dictionary:
	var c := _codex()
	if c == null or session == null:
		return {"ok": false, "message": t("error.action.not_ready"), "error": error_message("not initialized")}
	var ch: Variant = session.get(&"chronicle")
	if ch == null:
		return {"ok": false, "message": t("error.action.not_ready"), "error": error_message("chronicle_unavailable")}
	return _direct_result("codex_sync_chronicle", c.sync_from_chronicle(ch as Object))


func snapshot(
	chapter: String = "",
	query: String = "",
	only_bookmarked: bool = false,
	limit: int = 32,
	focus_entry_id: String = ""
) -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"summary": summary_card(),
		"chapters": chapter_cards(),
		"entries": entry_cards(chapter, query, only_bookmarked, limit),
		"detail": detail_card(focus_entry_id) if focus_entry_id.strip_edges() != "" else {},
	}
