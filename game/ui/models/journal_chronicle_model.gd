class_name JournalChronicleModel
extends SessionCardsModel
## Headless Journal, Orientation Line, Notice Board, News Feed & Chronicle Book Model (pure RefCounted, per slot).
##
## Reads live `OrientationLine`, `PlayerQuestLog`, `QuestDirector`, `ValleySurfaces` journal,
## `NoticeFeed`, and `ValleySession.build_chronicle_book(player_slot)`.
## Quest acceptance routes strictly through `ValleySession.accept_quest_via_bus(player_slot, quest_id)`.

const FORMAT := "realm-journal-chronicle-model/1"
const _JourneyKnobs := preload("res://core/journey_knobs.gd")
const DEFAULT_IMPORTANCE_THRESHOLD := 0.35
const DEFAULT_CHRONICLER_BIAS := 1.0


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ backend readers

func _orientation() -> OrientationLine:
	if session == null:
		return null
	var gs: Variant = session.get(&"game_session")
	if not (gs is GameSession):
		return null
	var sub: Variant = (gs as GameSession).get_subsystem(OrientationLine.SUB_NAME)
	return sub as OrientationLine if sub is OrientationLine else null


func _quest_log() -> PlayerQuestLog:
	if session == null:
		return null
	var ql: Variant = session.get(&"quest_log")
	return ql as PlayerQuestLog if ql is PlayerQuestLog else null


func _quest_director() -> QuestDirector:
	if session == null:
		return null
	var qd: Variant = session.get(&"quest_director")
	return qd as QuestDirector if qd is QuestDirector else null


func _surfaces() -> ValleySurfaces:
	if session == null:
		return null
	var surf: Variant = session.get(&"surfaces")
	return surf as ValleySurfaces if surf is ValleySurfaces else null


func _notice_feed() -> NoticeFeed:
	if session == null:
		return null
	var nf: Variant = session.get(&"notice_feed")
	return nf as NoticeFeed if nf is NoticeFeed else null


func hint_mode() -> String:
	if session != null:
		var ov := _JourneyKnobs.overrides_of(session)
		if ov.has("quests.journal_hints"):
			return QuestDirector.normalize_journal_hint_mode(ov["quests.journal_hints"], "light")
		var qd := _quest_director()
		if qd != null:
			return qd.journal_hint_mode()
		var qsub: Variant = session.get(&"quests")
		if qsub is Object and qsub != null:
			var kh: Variant = (qsub as Object).get(&"knob_journal_hints")
			if kh != null:
				return QuestDirector.normalize_journal_hint_mode(kh, "light")
	return "light"


func importance_threshold() -> float:
	if session != null:
		var ov := _JourneyKnobs.overrides_of(session)
		if ov.has("chronicle.importance_threshold"):
			var raw_v: Variant = ov["chronicle.importance_threshold"]
			if (raw_v is float or raw_v is int) and not (raw_v is bool) and is_finite(float(raw_v)):
				return snappedf(clampf(float(raw_v), 0.0, 1.0), 0.001)
	return DEFAULT_IMPORTANCE_THRESHOLD


func _has_importance_override() -> bool:
	if session == null:
		return false
	var ov := _JourneyKnobs.overrides_of(session)
	if not ov.has("chronicle.importance_threshold"):
		return false
	var raw_v: Variant = ov["chronicle.importance_threshold"]
	return (raw_v is float or raw_v is int) and not (raw_v is bool) and is_finite(float(raw_v))


func chronicler_bias() -> float:
	if session != null:
		var ov := _JourneyKnobs.overrides_of(session)
		if ov.has("history.chronicler_bias"):
			var raw_v: Variant = ov["history.chronicler_bias"]
			if (raw_v is float or raw_v is int) and not (raw_v is bool) and is_finite(float(raw_v)):
				return snappedf(clampf(float(raw_v), 0.0, 2.0), 0.001)
	return DEFAULT_CHRONICLER_BIAS


func _has_bias_override() -> bool:
	if session == null:
		return false
	var ov := _JourneyKnobs.overrides_of(session)
	if not ov.has("history.chronicler_bias"):
		return false
	var raw_v: Variant = ov["history.chronicler_bias"]
	return (raw_v is float or raw_v is int) and not (raw_v is bool) and is_finite(float(raw_v))


func _current_settlement_id() -> int:
	if session == null:
		return 0
	var locs: Variant = session.get(&"slot_locations")
	if locs is Dictionary and (locs as Dictionary).has(player_slot):
		return int((locs as Dictionary)[player_slot])
	return int(session.get(&"active_settlement_id"))


func _urgency_status(urgency: String) -> Dictionary:
	if urgency == "critical":
		return status("critical", "journal.urgency.critical")
	if urgency == "pressing":
		return status("warning", "journal.urgency.pressing")
	if urgency == "expired":
		return status("blocked", "journal.urgency.expired")
	return status("active", "journal.urgency.calm")


func _journal_kind_status(kind: String) -> Dictionary:
	var key := "journal.kind.%s" % kind if strings.has_key("journal.kind.%s" % kind) else "journal.kind.note"
	if kind == "law":
		return status("warning", key)
	if kind == "deed":
		return status("active", key)
	if kind == "trade" or kind == "prices" or kind == "labour":
		return status("ready", key)
	return status("info", key)


const KeyCap := preload("res://ui/kit/ui_keycap.gd")


func _resolve_hint_tokens(text: String) -> String:
	if text.find("{") < 0:
		return text
	var out := PackedStringArray()
	var n := text.length()
	var i := 0
	while i < n:
		var ch := text.substr(i, 1)
		if ch == "{":
			var close_idx := text.find("}", i + 1)
			if close_idx > i + 1:
				var tok := text.substr(i + 1, close_idx - i - 1).strip_edges()
				var caps := KeyCap.action_caps(StringName(tok)) if InputMap.has_action(tok) else PackedStringArray()
				out.append(InputPrompt.move_keys() if tok == "move" else (caps[0] if not caps.is_empty() else t("journey.key_unbound", {"action": tok.replace("_", " ")})))
				i = close_idx + 1
				continue
		out.append(ch)
		i += 1
	return "".join(out)


# ------------------------------------------------------------------ cards

## Live OrientationLine active step card for this slot, or {} when inactive/finished.
func orientation_card() -> Dictionary:
	var line := _orientation()
	if line == null or not line.has_slot(player_slot) or not line.is_active(player_slot):
		return {}
	var b := line.beat(player_slot, Callable(self, &"_resolve_hint_tokens"))
	if b.is_empty():
		return {}
	var sid := String(b.get("step_id", line.current_step_id(player_slot)))
	var step_idx := int(b.get("step_index", 0))
	var step_tot := maxi(1, int(b.get("step_count", OrientationLine.step_count())))
	var title := String(b.get("title", "")).strip_edges()
	if title == "":
		title = t("journal.orientation.title")
	var mode := hint_mode()
	var hints_vis := mode != "off"
	var detailed := mode == "full"
	var lines: Array = [
		t("journal.orientation.step_line", {"step": step_idx + 1, "total": step_tot}),
	]
	var body := String(b.get("body", "")).strip_edges()
	if body != "":
		lines.append(body)
	var chk_line := String(b.get("checklist", "")).strip_edges()
	if hints_vis and chk_line != "":
		lines.append(chk_line)
	var hint := String(b.get("hint_resolved", "")).strip_edges()
	if hints_vis and hint != "":
		lines.append(hint)
	var pending := line.offer_pending(player_slot)
	var st := status("info", "journal.orientation.offered") if pending else status("active", "journal.orientation.active")
	var c := card("journal.orientation.%s" % sid, title, lines, st, true)
	c["step_id"] = sid
	c["step_index"] = step_idx
	c["step_count"] = step_tot
	c["flavour"] = line.flavour(player_slot)
	c["eyebrow"] = String(b.get("eyebrow", ""))
	c["offer_pending"] = pending
	c["checklist"] = line.checklist(player_slot) if hints_vis else []
	c["hint_mode"] = mode
	c["hints_visible"] = hints_vis
	c["detailed_hints"] = detailed
	if detailed:
		c["hint_text"] = hint
		c["checklist_line"] = chk_line
		c["objective_detail"] = String(b.get("objective", body)).strip_edges()
	return c


## Active quests accepted by this slot from PlayerQuestLog.
func active_quest_cards() -> Array:
	var out: Array = []
	var ql := _quest_log()
	if ql == null or not ql.has_slot(player_slot):
		return out
	var mode := hint_mode()
	var hints_vis := mode != "off"
	var detailed := mode == "full"
	var qd := _quest_director()
	var pinned_id := ql.get_pinned_quest_id(player_slot)
	for e: Dictionary in ql.get_entries(player_slot, "active"):
		var qid := String(e.get("quest_id", ""))
		var title := String(e.get("title", "")).strip_edges()
		if title == "":
			title = t("journal.quest.untitled")
		var obj := String(e.get("objective", "")).strip_edges()
		var place := String(e.get("settlement_name", "")).strip_edges()
		var giver := String(e.get("giver_name", "")).strip_edges()
		var clock_kind := String(e.get("clock_kind", "standard"))
		var days := maxi(0, int(e.get("days_remaining", 0)))
		var urgency := String(e.get("urgency_tier", "calm"))
		var comp := String(e.get("complication_note", "")).strip_edges()
		var is_pinned := (pinned_id != "" and qid == pinned_id)

		var lines: Array = []
		if obj != "":
			lines.append(obj)
		if hints_vis and place != "":
			lines.append(t("journal.quest.place_line", {"place": place}))
		if hints_vis and clock_kind != "none":
			lines.append(tp("calendar.days_remaining", days))
		if hints_vis and comp != "":
			lines.append(t("journal.quest.complication", {"note": comp}))
		if detailed and giver != "":
			lines.append(t("journal.offer.giver_line", {"giver": giver}))
		if is_pinned:
			lines.append(t("journal.quest.pinned"))

		var c := card("journal.quest.%s" % qid, title, lines, _urgency_status(urgency), true)
		c["quest_id"] = qid
		c["quest_kind"] = String(e.get("quest_kind", ""))
		c["situation_kind"] = String(e.get("situation_kind", ""))
		c["settlement_id"] = int(e.get("settlement_id", 0))
		c["settlement_name"] = place
		c["giver_name"] = giver
		c["days_remaining"] = days
		c["urgency_tier"] = urgency
		c["pinned"] = is_pinned
		c["player_linked"] = bool(e.get("player_linked", false))
		c["hint_mode"] = mode
		c["hints_visible"] = hints_vis
		c["detailed_hints"] = detailed
		var live_q: Dictionary = qd.get_quest(qid) if qd != null else {}
		if detailed:
			var surf: Dictionary = live_q.get("surfaces", {}) if live_q.get("surfaces") is Dictionary else {}
			var clk: Dictionary = live_q.get("clock", {}) if live_q.get("clock") is Dictionary else {}
			c["hint_text"] = qd.format_quest_hint(live_q, mode) if (qd != null and not live_q.is_empty()) else obj
			c["clock_stage"] = String(clk.get("stage", ""))
			c["approaches"] = (surf.get("approaches", []) as Array).duplicate(true) if surf.get("approaches") is Array else []
			c["notes"] = (e.get("notes", []) as Array).duplicate(true) if e.get("notes") is Array else []
		elif hints_vis:
			c["hint_text"] = qd.format_quest_hint(live_q, mode) if (qd != null and not live_q.is_empty()) else obj
		else:
			c["hint_text"] = ""
		out.append(c)
	return out


## Open quest offers from QuestDirector (Chronicle situations).
func notice_board_cards(limit: int = 24) -> Array:
	var out: Array = []
	var qd := _quest_director()
	if qd == null:
		return out
	var ql := _quest_log()
	for q: Dictionary in qd.get_quests_by_state("active"):
		if out.size() >= limit:
			break
		var qid := String(q.get("quest_id", ""))
		var surf: Dictionary = q.get("surfaces", {}) if q.get("surfaces") is Dictionary else {}
		var clk: Dictionary = q.get("clock", {}) if q.get("clock") is Dictionary else {}
		var title := String(surf.get("title", "")).strip_edges()
		if title == "":
			title = t("journal.quest.untitled")
		var obj := String(surf.get("objective", "")).strip_edges()
		var place := String(q.get("settlement_name", "")).strip_edges()
		var giver := String(q.get("giver_name", "")).strip_edges()
		var days := maxi(0, int(clk.get("days_remaining", 0)))
		var urgency := String(clk.get("urgency_tier", "calm"))
		var stage := String(clk.get("stage", "simmer"))
		var accepted := ql != null and not ql.get_entry(player_slot, qid).is_empty()

		var lines: Array = []
		if obj != "":
			lines.append(obj)
		if place != "":
			lines.append(t("journal.quest.place_line", {"place": place}))
		if giver != "":
			lines.append(t("journal.offer.giver_line", {"giver": giver}))
		lines.append(tp("calendar.days_remaining", days))

		var st := status("ready", "journal.offer.open")
		var reason := ""
		if accepted:
			st = status("idle", "journal.offer.accepted")
			reason = t("journal.offer.already_accepted")
		elif urgency == "critical":
			st = status("critical", "journal.urgency.critical")
		elif urgency == "pressing":
			st = status("warning", "journal.urgency.pressing")

		var c := card("journal.offer.%s" % qid, title, lines, st, not accepted, reason)
		c["quest_id"] = qid
		c["situation_id"] = int(q.get("situation_id", 0))
		c["situation_kind"] = String(q.get("situation_kind", ""))
		c["quest_kind"] = String(q.get("quest_kind", ""))
		c["settlement_id"] = int(q.get("settlement_id", 0))
		c["settlement_name"] = place
		c["giver_name"] = giver
		c["days_remaining"] = days
		c["urgency_tier"] = urgency
		c["stage"] = stage
		c["accepted"] = accepted
		c["actions"] = [] if accepted else ["accept_quest"]
		out.append(c)
	return out


## Per-slot journal entries from ValleySurfaces.player_state(slot).journal (newest first).
func journal_cards(limit: int = 32) -> Array:
	var out: Array = []
	var surf := _surfaces()
	if surf == null or not surf.has_player(player_slot):
		return out
	var pstate := surf.player_state(player_slot)
	var entries_v: Variant = pstate.get("journal", [])
	if not (entries_v is Array):
		return out
	var entries: Array = entries_v
	for i in range(entries.size() - 1, -1, -1):
		if out.size() >= limit:
			break
		if not (entries[i] is Dictionary):
			continue
		var e: Dictionary = entries[i]
		var kind := String(e.get("kind", "note"))
		var title := String(e.get("title", "")).strip_edges()
		if title == "":
			title = t("journal.entry.untitled")
		var body := String(e.get("body", "")).strip_edges()
		var tick_v := int(e.get("tick", 0))
		var hour_v := int(e.get("hour", 0))

		var lines: Array = []
		if body != "":
			lines.append(body)
		lines.append(t("journal.entry.hour_line", {"hour": hour_v}))

		var c := card("journal.entry.%d" % i, title, lines, _journal_kind_status(kind), true)
		c["index"] = i
		c["kind"] = kind
		c["tick"] = tick_v
		c["hour"] = hour_v
		out.append(c)
	return out


## Recent NoticeFeed items for this slot (seen journal + pending toasts, newest first).
func news_cards(limit: int = 24) -> Array:
	var out: Array = []
	var nf := _notice_feed()
	if nf == null or not nf.has_slot(player_slot):
		return out
	var combined: Array = []
	var seen_seq := {}
	for src_list: Array in [nf.get_journal(player_slot), nf.get_pending_toasts(player_slot)]:
		for item_v: Variant in src_list:
			if not (item_v is Dictionary):
				continue
			var item: Dictionary = item_v
			var seq := int(item.get("seq", 0))
			if seq > 0 and seen_seq.has(seq):
				continue
			if seq > 0:
				seen_seq[seq] = true
			combined.append(item)

	combined.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(a.get("seq", 0))
		var sb := int(b.get("seq", 0))
		if sa != sb:
			return sa > sb
		var ta := int(a.get("tick", 0))
		var tb := int(b.get("tick", 0))
		if ta != tb:
			return ta > tb
		return int(a.get("event_id", 0)) < int(b.get("event_id", 0)))

	var imp_thr := importance_threshold()
	var filter_news := _has_importance_override() and not is_equal_approx(imp_thr, DEFAULT_IMPORTANCE_THRESHOLD) and imp_thr > 0.0
	for idx in combined.size():
		if out.size() >= limit:
			break
		var item: Dictionary = combined[idx]
		var seq := int(item.get("seq", idx))
		var txt := String(item.get("text", "")).strip_edges()
		var imp := snappedf(float(item.get("importance", 0.5)), 0.01)
		if filter_news and imp + 1e-6 < imp_thr:
			continue
		var player_caused := bool(item.get("player_caused", false))
		var cnt := maxi(1, int(item.get("count", 1)))
		var sid := int(item.get("settlement_id", 0))
		var place := ""
		if sid != 0 and session != null and session.has_method(&"settlement_name"):
			place = String(session.call(&"settlement_name", sid)).strip_edges()

		var title := t("journal.news.from_place", {"place": place}) if place != "" else t("journal.news.item_title")
		var lines: Array = []
		if txt != "":
			lines.append(txt)
		if cnt > 1:
			lines.append(t("notice.repeat_count", {"count": cnt}))
		if player_caused:
			lines.append(t("journal.news.worldline_mark"))

		var st := status("info", "journal.news.report")
		if player_caused:
			st = status("active", "journal.news.worldline")
		elif imp >= 0.75:
			st = status("warning", "journal.news.urgent")

		var c := card("journal.news.%d" % seq, title, lines, st, true)
		c["seq"] = seq
		c["entry_key"] = String(item.get("entry_key", ""))
		c["event_id"] = int(item.get("event_id", 0))
		c["settlement_id"] = sid
		c["tick"] = int(item.get("tick", 0))
		c["importance"] = imp
		c["player_caused"] = player_caused
		c["count"] = cnt
		out.append(c)
	return out


## Wraps ValleySession.build_chronicle_book(player_slot, settlement_id) with a CVD-safe summary card and chapter data.
func chronicle_book(settlement_id: int = 0) -> Dictionary:
	var imp_thr := importance_threshold()
	var has_thr_ov := _has_importance_override()
	var bias := chronicler_bias()
	var has_bias_ov := _has_bias_override()

	if session == null or not session.has_method(&"build_chronicle_book") or session.get(&"chronicle") == null:  # theme-lint: ok (ValleySession API method name)
		var empty_c := card(
			"journal.chronicle",
			t("journal.chronicle.title"),
			[t("error.action.not_ready")],
			status("idle"),
			false,
			t("error.action.not_ready")
		)
		return {
			"ok": false,
			"settlement_id": settlement_id,
			"importance_threshold": imp_thr,
			"chronicler_bias": bias,
			"bias_slant_score": 0.0,
			"card": empty_c,
			"counts": {},
			"chapters": {},
			"raw": {},
		}

	var sid := settlement_id if settlement_id != 0 else _current_settlement_id()
	var raw: Dictionary = session.call(&"build_chronicle_book", player_slot, sid)  # theme-lint: ok (ValleySession API method name)
	if raw.is_empty():
		var miss_c := card(
			"journal.chronicle",
			t("journal.chronicle.title"),
			[t("error.action.not_found")],
			status("idle"),
			false,
			t("error.action.not_found")
		)
		return {
			"ok": false,
			"settlement_id": sid,
			"importance_threshold": imp_thr,
			"chronicler_bias": bias,
			"bias_slant_score": 0.0,
			"card": miss_c,
			"counts": {},
			"chapters": {},
			"raw": {},
		}

	var sname := String(raw.get("settlement_name", "")).strip_edges()
	var rname := String(raw.get("realm_name", "")).strip_edges()
	var date_s := String(raw.get("date", "")).strip_edges()
	var pop := int(raw.get("population", 0))
	var famine := bool(raw.get("famine", false))
	var fire := bool(raw.get("fire", false))
	var unrest := float(raw.get("unrest", 0.0))
	var out_sid := int(raw.get("settlement_id", sid))
	var raw_chapters: Dictionary = raw.get("chapters", {}) if raw.get("chapters") is Dictionary else {}
	var chapters: Dictionary = raw_chapters.duplicate(true)
	var raw_annals: Array = raw_chapters.get("annals", []) if raw_chapters.get("annals") is Array else []
	var ledger: Dictionary = chapters.get("ledger", {}) if chapters.get("ledger") is Dictionary else {}
	var deeds_rumors: Array = chapters.get("deeds_rumors", []) if chapters.get("deeds_rumors") is Array else []
	var notables: Array = chapters.get("notables", []) if chapters.get("notables") is Array else []

	var home_culture := String(raw.get("culture", "")).strip_edges().to_lower()
	if home_culture == "" and session != null and session.has_method(&"settlement_culture"):
		home_culture = String(session.call(&"settlement_culture", out_sid)).strip_edges().to_lower()

	var filter_active := has_thr_ov and not is_equal_approx(imp_thr, DEFAULT_IMPORTANCE_THRESHOLD)
	var annals: Array = []
	var slant_acc := 0.0
	for row_v: Variant in raw_annals:
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = (row_v as Dictionary).duplicate(true)
		var base_imp := clampf(float(row.get("importance", 0.5)), 0.0, 1.0)
		if filter_active and imp_thr > 0.0 and base_imp + 1e-6 < imp_thr:
			continue
		var row_place := int(row.get("place", 0))
		var row_cult := String(row.get("culture", "")).strip_edges().to_lower()
		if row_cult == "" and row_place != 0 and session != null and session.has_method(&"settlement_culture"):
			row_cult = String(session.call(&"settlement_culture", row_place)).strip_edges().to_lower()
		var affinity := 0.0
		if row_place != 0 and row_place == out_sid:
			affinity = 1.0
		elif home_culture != "" and row_cult != "" and row_cult == home_culture:
			affinity = 0.75
		elif bool(row.get("worldline", false)):
			affinity = 0.5
		var home_bonus := bias * 0.35 * affinity
		var foreign_damp := 1.0 - minf(0.45, bias * 0.20 * (1.0 - affinity))
		var weighted := snappedf(base_imp * foreign_damp + home_bonus, 0.001)
		row["culture_affinity"] = snappedf(affinity, 0.001)
		row["chronicler_weight"] = weighted
		slant_acc += clampf(absf(weighted - base_imp), 0.0, 1.0)
		annals.append(row)

	if has_bias_ov and not is_equal_approx(bias, DEFAULT_CHRONICLER_BIAS):
		annals.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var wa := float(a.get("chronicler_weight", 0.0))
			var wb := float(b.get("chronicler_weight", 0.0))
			if not is_equal_approx(wa, wb):
				return wa > wb
			var ta := int(a.get("tick", 0))
			var tb := int(b.get("tick", 0))
			if ta != tb:
				return ta > tb
			return int(a.get("id", 0)) > int(b.get("id", 0)))

	var bias_slant_score := 0.0 if (is_zero_approx(bias) or annals.is_empty()) else snappedf(slant_acc / float(annals.size()), 0.001)
	chapters["annals"] = annals

	var st := status("info", "journal.chronicle.calm")
	if famine or fire:
		st = status("critical", "journal.chronicle.crisis")
	elif unrest >= 0.35:
		st = status("warning", "journal.chronicle.unrest")

	var title := t("journal.chronicle.place_title", {"place": sname}) if sname != "" else t("journal.chronicle.title")
	var lines: Array = [
		t("journal.chronicle.meta", {"realm": rname, "date": date_s, "pop": pop}),
		tp("journal.chronicle.annals_count", annals.size()),
		tp("journal.chronicle.deeds_count", deeds_rumors.size()),
		tp("journal.chronicle.notables_count", notables.size()),
	]
	var c := card("journal.chronicle.%d" % out_sid, title, lines, st, true)
	c["settlement_id"] = out_sid
	c["famine"] = famine
	c["fire"] = fire
	c["unrest"] = snappedf(unrest, 0.01)
	c["importance_threshold"] = imp_thr
	c["chronicler_bias"] = bias
	c["bias_slant_score"] = bias_slant_score

	return {
		"ok": true,
		"settlement_id": out_sid,
		"settlement_name": sname,
		"realm_name": rname,
		"home_culture": home_culture,
		"date": date_s,
		"year": int(raw.get("year", 0)),
		"state_hash": String(raw.get("state_hash", "")),
		"importance_threshold": imp_thr,
		"chronicler_bias": bias,
		"bias_slant_score": bias_slant_score,
		"filtered_out_annals": maxi(0, raw_annals.size() - annals.size()),
		"card": c,
		"counts": {
			"annals": annals.size(),
			"goods": (ledger.get("goods", []) as Array).size() if ledger.get("goods") is Array else 0,
			"caravans": (ledger.get("caravans", []) as Array).size() if ledger.get("caravans") is Array else 0,
			"deeds_rumors": deeds_rumors.size(),
			"notables": notables.size(),
		},
		"chapters": chapters,
		"raw": raw,
	}


# ------------------------------------------------------------------ verbs (CommandBus)

func accept_quest(quest_id: String) -> Dictionary:
	if session == null or not session.has_method(&"accept_quest_via_bus"):
		return {
			"ok": false,
			"quest_id": quest_id,
			"message": t("error.action.not_ready"),
			"error": error_message("not initialized"),
			"result": {},
		}
	var res: Dictionary = session.call(&"accept_quest_via_bus", player_slot, quest_id)
	var ok := bool(res.get("ok", false))
	if ok:
		return {
			"ok": true,
			"quest_id": quest_id,
			"message": t("card.done.accept_quest"),
			"error": {},
			"result": res,
		}
	var raw := String(res.get("error", "generic"))
	var err := error_message(raw)
	return {
		"ok": false,
		"quest_id": quest_id,
		"message": String(err["text"]),
		"error": err,
		"result": res,
	}


func snapshot(settlement_id: int = 0) -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"hint_mode": hint_mode(),
		"importance_threshold": importance_threshold(),
		"chronicler_bias": chronicler_bias(),
		"orientation": orientation_card(),
		"active_quests": active_quest_cards(),
		"notice_board": notice_board_cards(),
		"journal": journal_cards(),
		"news": news_cards(),
		"chronicle": chronicle_book(settlement_id),
	}
