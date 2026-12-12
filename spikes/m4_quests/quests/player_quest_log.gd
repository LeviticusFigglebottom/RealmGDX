class_name PlayerQuestLog
extends RefCounted
## Strictly per-slot Quest Log, Pinned Quest, Discovered Rumors & Chronicle Bookmarks.
## MULTIPLAYER_READY.md compliance: ZERO player singletons; EVERY state table and API is keyed by `player_slot: int`.
## Supports lossless JSON snapshot/restore for ValleySave round-trips and per-slot SHA-256 isolation hashes.

var _slots: Dictionary = {}  # player_slot: int -> Dictionary


func ensure_slot(player_slot: int) -> Dictionary:
	var slot_key := int(player_slot)
	if slot_key < 0:
		return {}
	if not _slots.has(slot_key):
		_slots[slot_key] = {
			"player_slot": slot_key,
			"accepted": {},             # quest_id: String -> entry Dictionary
			"pinned_quest_id": "",
			"discovered_rumors": [],    # Array[Dictionary]
			"chronicle_bookmarks": {},  # String(settlement_id) -> {chapter, page}
			"next_seq": 1,
		}
	return _slots[slot_key]


func has_slot(player_slot: int) -> bool:
	var slot_key := int(player_slot)
	return slot_key >= 0 and _slots.has(slot_key)


func slot_ids() -> Array[int]:
	var ids: Array[int] = []
	for k in _slots.keys():
		ids.append(int(k))
	ids.sort()
	return ids


func allocate_seq(player_slot: int, floor_seq: int = 0) -> int:
	if int(player_slot) < 0:
		return -1
	var st := ensure_slot(player_slot)
	var cur := int(st.get("next_seq", 1))
	if floor_seq >= cur:
		cur = floor_seq + 1
	st["next_seq"] = cur + 1
	return cur


func accept_quest(player_slot: int, quest: Dictionary, tick: int) -> bool:
	if int(player_slot) < 0:
		return false
	var qid := String(quest.get("quest_id", ""))
	if qid.is_empty():
		return false
	var q_state := String(quest.get("state", "active"))
	var q_state_tok := String(quest.get("state_token", "open"))
	if q_state != "active" or q_state_tok != "open":
		return false
	var st := ensure_slot(player_slot)
	var accepted: Dictionary = st["accepted"]
	if accepted.has(qid):
		return false
	var surfaces: Dictionary = quest.get("surfaces", {}) if quest.get("surfaces") is Dictionary else {}
	var clock: Dictionary = quest.get("clock", {}) if quest.get("clock") is Dictionary else {}
	var active_comp: Dictionary = quest.get("active_complication", {}) if quest.get("active_complication") is Dictionary else {}
	accepted[qid] = {
		"quest_id": qid,
		"situation_id": int(quest.get("situation_id", 0)),
		"quest_kind": String(quest.get("quest_kind", "")),
		"situation_kind": String(quest.get("situation_kind", "")),
		"settlement_id": int(quest.get("settlement_id", 0)),
		"settlement_name": String(quest.get("settlement_name", "")),
		"title": String(surfaces.get("title", qid)),
		"objective": String(surfaces.get("objective", "")),
		"giver_name": String(quest.get("giver_name", "")),
		"template_id": String(quest.get("template_id", "")),
		"status": "active",
		"accepted_tick": int(tick),
		"closed_tick": -1,
		"clock_kind": String(clock.get("clock_kind", "standard")),
		"days_remaining": maxi(0, int(clock.get("days_remaining", 0))),
		"urgency_tier": String(clock.get("urgency_tier", "calm")),
		"complication_note": String(active_comp.get("summary", "")),
		"moot_cause": "",
		"moot_line": "",
		"outcome_note": "",
		"why": [],
		"player_linked": bool(quest.get("player_linked", false)),
		"resolved_by_slot": -1,
		"notes": [String(surfaces.get("journal_full", surfaces.get("objective", "")))],
	}
	if String(st.get("pinned_quest_id", "")) == "":
		st["pinned_quest_id"] = qid
	return true


func update_active_quest_snapshot(player_slot: int, quest: Dictionary) -> void:
	if not _slots.has(int(player_slot)):
		return
	var st: Dictionary = _slots[int(player_slot)]
	var accepted: Dictionary = st["accepted"]
	var qid := String(quest.get("quest_id", ""))
	if not accepted.has(qid):
		return
	var entry: Dictionary = accepted[qid]
	if String(entry.get("status", "")) != "active":
		return
	var clock: Dictionary = quest.get("clock", {})
	entry["days_remaining"] = int(clock.get("days_remaining", 0))
	entry["urgency_tier"] = String(clock.get("urgency_tier", "calm"))
	var comp: Dictionary = quest.get("active_complication", {})
	if not comp.is_empty():
		var note := String(comp.get("summary", ""))
		if not note.is_empty() and String(entry.get("complication_note", "")) != note:
			entry["complication_note"] = note
			var notes: Array = entry["notes"]
			var tagged := "[Complication] " + note
			if not (tagged in notes):
				notes.append(tagged)


func complete_quest(player_slot: int, quest_id: String, tick: int, outcome_note: String, why: Array = [], player_linked: bool = true, resolved_by_slot: int = -1) -> bool:
	var slot_key := int(player_slot)
	if slot_key < 0 or not _slots.has(slot_key):
		return false
	var st: Dictionary = _slots[slot_key]
	var accepted: Dictionary = st["accepted"]
	if not accepted.has(quest_id):
		return false
	var entry: Dictionary = accepted[quest_id]
	if String(entry.get("status", "")) != "active":
		return false
	entry["status"] = "completed"
	entry["closed_tick"] = int(tick)
	entry["days_remaining"] = 0
	entry["urgency_tier"] = "expired"
	entry["outcome_note"] = outcome_note
	entry["why"] = _copy_str_array(why)
	entry["player_linked"] = player_linked
	entry["resolved_by_slot"] = int(resolved_by_slot)
	if not outcome_note.is_empty():
		var notes: Array = entry["notes"]
		notes.append("[Resolved] " + outcome_note)
	if String(st.get("pinned_quest_id", "")) == quest_id:
		st["pinned_quest_id"] = _first_active_quest_id(accepted)
	return true


func fail_quest(player_slot: int, quest_id: String, tick: int, reason: String, why: Array = []) -> bool:
	var slot_key := int(player_slot)
	if slot_key < 0 or not _slots.has(slot_key):
		return false
	var st: Dictionary = _slots[slot_key]
	var accepted: Dictionary = st["accepted"]
	if not accepted.has(quest_id):
		return false
	var entry: Dictionary = accepted[quest_id]
	if String(entry.get("status", "")) != "active":
		return false
	entry["status"] = "failed"
	entry["closed_tick"] = int(tick)
	entry["days_remaining"] = 0
	entry["urgency_tier"] = "expired"
	entry["outcome_note"] = reason
	entry["why"] = _copy_str_array(why)
	if not reason.is_empty():
		var notes: Array = entry["notes"]
		notes.append("[Failed] " + reason)
	if String(st.get("pinned_quest_id", "")) == quest_id:
		st["pinned_quest_id"] = _first_active_quest_id(accepted)
	return true


func mark_moot(player_slot: int, quest_id: String, tick: int, moot_cause: String, moot_line: String, why: Array = [], resolved_by_slot: int = -1) -> bool:
	var slot_key := int(player_slot)
	if slot_key < 0 or not _slots.has(slot_key):
		return false
	var st: Dictionary = _slots[slot_key]
	var accepted: Dictionary = st["accepted"]
	if not accepted.has(quest_id):
		return false
	var entry: Dictionary = accepted[quest_id]
	if String(entry.get("status", "")) != "active":
		return false
	entry["status"] = "moot"
	entry["closed_tick"] = int(tick)
	entry["moot_cause"] = moot_cause
	entry["moot_line"] = moot_line
	entry["why"] = _copy_str_array(why)
	entry["player_linked"] = false
	entry["resolved_by_slot"] = int(resolved_by_slot)
	entry["days_remaining"] = 0
	entry["urgency_tier"] = "expired"
	var notes: Array = entry["notes"]
	var moot_note := "[MOOT] %s (%s)" % [moot_line, moot_cause] if not moot_cause.is_empty() else "[MOOT] " + moot_line
	if not (moot_note in notes):
		notes.append(moot_note)
	if String(st.get("pinned_quest_id", "")) == quest_id:
		st["pinned_quest_id"] = _first_active_quest_id(accepted)
	return true


## Updates ONLY player slots that actually subscribed to `quest_id`. Never touches unsubscribed slots!
## When a player deed resolves a quest and `resolver_slot >= 0` (with `shared_party_credit == false`),
## only the acting slot receives `completed` (`player_linked=true`); other subscribed slots transition
## to `moot` (resolved by another traveller).
func record_transition_for_subscribers(
	quest_id: String,
	new_state: String,
	tick: int,
	cause: String,
	surface_line: String,
	why: Array,
	player_linked: bool,
	resolver_slot: int = -1,
	resolver_name: String = "",
	shared_party_credit: bool = false,
	moot_line: String = ""
) -> Array[int]:
	var affected: Array[int] = []
	for slot_key: int in slot_ids():
		var st: Dictionary = _slots[slot_key]
		var accepted: Dictionary = st["accepted"]
		if not accepted.has(quest_id):
			continue
		var entry: Dictionary = accepted[quest_id]
		if String(entry.get("status", "")) != "active":
			continue
		if new_state == "moot":
			if mark_moot(slot_key, quest_id, tick, cause, surface_line, why, -1):
				affected.append(slot_key)
		elif new_state == "resolved":
			if player_linked and resolver_slot >= 0 and not shared_party_credit and slot_key != resolver_slot:
				var actor_label := resolver_name if not resolver_name.is_empty() else "another traveller"
				var rival_cause := "Resolved by %s (Slot %d)" % [actor_label, resolver_slot]
				var m_line := moot_line if not moot_line.is_empty() else "Someone else handled it before you."
				if mark_moot(slot_key, quest_id, tick, rival_cause, m_line, why, resolver_slot):
					affected.append(slot_key)
			else:
				if complete_quest(slot_key, quest_id, tick, surface_line if not surface_line.is_empty() else cause, why, player_linked, resolver_slot):
					affected.append(slot_key)
		elif new_state == "failed" or new_state == "closed":
			if fail_quest(slot_key, quest_id, tick, cause if not cause.is_empty() else surface_line, why):
				affected.append(slot_key)
	return affected


func pin_quest(player_slot: int, quest_id: String) -> bool:
	if int(player_slot) < 0:
		return false
	var st := ensure_slot(player_slot)
	var accepted: Dictionary = st["accepted"]
	if quest_id != "":
		if not accepted.has(quest_id):
			return false
		var entry: Dictionary = accepted[quest_id]
		if String(entry.get("status", "")) != "active":
			return false
	st["pinned_quest_id"] = quest_id
	return true


func get_pinned_quest_id(player_slot: int) -> String:
	if not _slots.has(int(player_slot)):
		return ""
	return String(_slots[int(player_slot)].get("pinned_quest_id", ""))


func record_rumor(player_slot: int, rumor: Dictionary) -> bool:
	if int(player_slot) < 0:
		return false
	var st := ensure_slot(player_slot)
	var rid := String(rumor.get("rumor_id", ""))
	var list: Array = st["discovered_rumors"]
	if not rid.is_empty():
		for existing in list:
			if existing is Dictionary and String(existing.get("rumor_id", "")) == rid:
				return false
	list.append({
		"rumor_id": rid,
		"situation_id": int(rumor.get("situation_id", 0)),
		"settlement_id": int(rumor.get("settlement_id", 0)),
		"tick": int(rumor.get("tick", 0)),
		"text": String(rumor.get("text", "")),
	})
	return true


func get_rumors(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _slots.has(int(player_slot)):
		return out
	for r in _slots[int(player_slot)].get("discovered_rumors", []):
		if r is Dictionary:
			out.append(r.duplicate(true))
	return out


func set_chronicle_bookmark(player_slot: int, settlement_id: int, chapter: int, page: int) -> void:
	if int(player_slot) < 0:
		return
	var st := ensure_slot(player_slot)
	var bm: Dictionary = st["chronicle_bookmarks"]
	bm[str(settlement_id)] = {
		"settlement_id": int(settlement_id),
		"chapter": int(chapter),
		"page": int(page),
	}


func get_chronicle_bookmark(player_slot: int, settlement_id: int) -> Dictionary:
	if not _slots.has(int(player_slot)):
		return {"settlement_id": int(settlement_id), "chapter": 0, "page": 0}
	var bm: Dictionary = _slots[int(player_slot)].get("chronicle_bookmarks", {})
	var key := str(settlement_id)
	if bm.has(key):
		return (bm[key] as Dictionary).duplicate(true)
	return {"settlement_id": int(settlement_id), "chapter": 0, "page": 0}


func get_entry(player_slot: int, quest_id: String) -> Dictionary:
	if not _slots.has(int(player_slot)):
		return {}
	var accepted: Dictionary = _slots[int(player_slot)]["accepted"]
	return (accepted[quest_id] as Dictionary).duplicate(true) if accepted.has(quest_id) else {}


func get_entries(player_slot: int, status_filter := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _slots.has(int(player_slot)):
		return out
	var accepted: Dictionary = _slots[int(player_slot)]["accepted"]
	var keys := accepted.keys()
	keys.sort()
	for k in keys:
		var e: Dictionary = accepted[k]
		if status_filter == "" or String(e.get("status", "")) == status_filter:
			out.append(e.duplicate(true))
	return out


func get_slot_state(player_slot: int) -> Dictionary:
	if not _slots.has(int(player_slot)):
		return {}
	return (_slots[int(player_slot)] as Dictionary).duplicate(true)


func slot_hash(player_slot: int) -> String:
	var st := get_slot_state(player_slot)
	var canonical := JSON.stringify(_canonicalize(st), "", true)
	return canonical.sha256_text()


func all_slots_hash() -> String:
	var payload := to_dict()
	var canonical := JSON.stringify(_canonicalize(payload), "", true)
	return canonical.sha256_text()


func to_dict() -> Dictionary:
	var out_slots := {}
	for slot_key: int in slot_ids():
		var st: Dictionary = (_slots[slot_key] as Dictionary).duplicate(true)
		var acc_out := {}
		for qid in (st.get("accepted", {}) as Dictionary).keys():
			var e: Dictionary = (st["accepted"][qid] as Dictionary).duplicate(true)
			e["situation_id"] = str(int(e.get("situation_id", 0)))
			e["settlement_id"] = str(int(e.get("settlement_id", 0)))
			acc_out[String(qid)] = e
		st["accepted"] = acc_out
		var rum_out := []
		for r in st.get("discovered_rumors", []):
			if r is Dictionary:
				var rd: Dictionary = r.duplicate(true)
				rd["situation_id"] = str(int(rd.get("situation_id", 0)))
				rd["settlement_id"] = str(int(rd.get("settlement_id", 0)))
				rum_out.append(rd)
		st["discovered_rumors"] = rum_out
		var bm_out := {}
		for bk in (st.get("chronicle_bookmarks", {}) as Dictionary).keys():
			var b: Dictionary = (st["chronicle_bookmarks"][bk] as Dictionary).duplicate(true)
			b["settlement_id"] = str(int(b.get("settlement_id", int(bk))))
			bm_out[String(bk)] = b
		st["chronicle_bookmarks"] = bm_out
		out_slots[str(slot_key)] = st
	return {
		"format": "realm-m4-player-quest-log",
		"version": 1,
		"slots": out_slots,
	}


func from_dict(data: Dictionary) -> bool:
	if String(data.get("format", "")) != "realm-m4-player-quest-log":
		return false
	var raw_slots: Variant = data.get("slots", {})
	if not (raw_slots is Dictionary):
		return false
	var parsed_slots: Dictionary = {}
	for k in (raw_slots as Dictionary).keys():
		var ks := String(k)
		if not ks.is_valid_int():
			return false
		var slot_key := ks.to_int()
		if slot_key < 0:
			return false
		var raw_slot_v: Variant = raw_slots[k]
		if not (raw_slot_v is Dictionary):
			return false
		var st: Dictionary = (raw_slot_v as Dictionary).duplicate(true)
		st["player_slot"] = slot_key
		st["next_seq"] = int(st.get("next_seq", 1))
		var raw_acc: Variant = st.get("accepted", {})
		if not (raw_acc is Dictionary):
			return false
		var clean_acc := {}
		for qid in (raw_acc as Dictionary).keys():
			var ev: Variant = raw_acc[qid]
			if not (ev is Dictionary):
				return false
			var e: Dictionary = (ev as Dictionary).duplicate(true)
			e["situation_id"] = String(e.get("situation_id", "0")).to_int()
			e["settlement_id"] = String(e.get("settlement_id", "0")).to_int()
			e["accepted_tick"] = int(e.get("accepted_tick", 0))
			e["closed_tick"] = int(e.get("closed_tick", -1))
			e["days_remaining"] = maxi(0, int(e.get("days_remaining", 0)))
			e["player_linked"] = bool(e.get("player_linked", false))
			e["resolved_by_slot"] = int(e.get("resolved_by_slot", -1))
			clean_acc[String(qid)] = e
		st["accepted"] = clean_acc

		var raw_rums: Variant = st.get("discovered_rumors", [])
		if not (raw_rums is Array):
			return false
		var clean_rums := []
		for r in raw_rums:
			if not (r is Dictionary):
				return false
			var rd: Dictionary = (r as Dictionary).duplicate(true)
			rd["situation_id"] = String(rd.get("situation_id", "0")).to_int()
			rd["settlement_id"] = String(rd.get("settlement_id", "0")).to_int()
			rd["tick"] = int(rd.get("tick", 0))
			clean_rums.append(rd)
		st["discovered_rumors"] = clean_rums

		var raw_bm: Variant = st.get("chronicle_bookmarks", {})
		if not (raw_bm is Dictionary):
			return false
		var clean_bm := {}
		for bk in (raw_bm as Dictionary).keys():
			var bv: Variant = raw_bm[bk]
			if not (bv is Dictionary):
				return false
			var b: Dictionary = (bv as Dictionary).duplicate(true)
			b["settlement_id"] = String(b.get("settlement_id", str(bk))).to_int()
			b["chapter"] = int(b.get("chapter", 0))
			b["page"] = int(b.get("page", 0))
			clean_bm[String(bk)] = b
		st["chronicle_bookmarks"] = clean_bm

		var pin_id := String(st.get("pinned_quest_id", ""))
		if not pin_id.is_empty():
			if not clean_acc.has(pin_id) or String((clean_acc[pin_id] as Dictionary).get("status", "")) != "active":
				st["pinned_quest_id"] = _first_active_quest_id(clean_acc)
		parsed_slots[slot_key] = st
	_slots = parsed_slots
	return true


static func _first_active_quest_id(accepted: Dictionary) -> String:
	var keys := accepted.keys()
	keys.sort()
	for k in keys:
		if String((accepted[k] as Dictionary).get("status", "")) == "active":
			return String(k)
	return ""


static func _copy_str_array(arr: Array) -> Array[String]:
	var out: Array[String] = []
	for item in arr:
		out.append(String(item))
	return out


static func _canonicalize(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		var keys := (v as Dictionary).keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		for k in keys:
			out[String(k)] = _canonicalize(v[k])
		return out
	if v is Array:
		var out := []
		for item in v:
			out.append(_canonicalize(item))
		return out
	return v
