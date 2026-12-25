class_name PlayerQuestLog
extends RefCounted
## Strictly per-slot Quest Log, Pinned Quest, Discovered Rumors & Chronicle Bookmarks.
## MULTIPLAYER_READY.md compliance: ZERO player singletons; EVERY state table and API is keyed by `player_slot: int`.
## SaveGame envelope integration (docs/SAVES.md §2 & §4):
##   - Chunk tag: "PLYR" (per-slot sections keyed by slot: int)
##   - Lossless `$i64` JSON payloads via RealmRng (ZERO var_to_bytes / store_var)
##   - Optional NoticeFeed sink (per-slot) for quest accept / complete / fail / moot surfacing.

const _Rng = preload("res://core/rng.gd")
const _NoticeFeed = preload("res://core/notice_feed.gd")

const SCHEMA_VERSION := 1

var _slots: Dictionary = {}              # player_slot: int -> Dictionary
var notice_feed: _NoticeFeed = null      # Optional per-slot NoticeFeed sink


## Cloud Z (test_z_long_play, P soak band S8): rumours kept per slot, newest first out of the save.
const RUMORS_KEEP := 300

func attach_notice_feed(feed: _NoticeFeed) -> void:
	var zzt := Time.get_ticks_usec()
	notice_feed = feed


## GameSession subsystem hooks (`PLYR`, per-slot)
func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "PLYR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "slot"


func on_join_slot(slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	ensure_slot(slot)


func on_leave_slot(_slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func sync_from_player_slots(slots: PlayerSlots) -> void:
	var zzt := Time.get_ticks_usec()
	if slots == null:
		return
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd sync_from_player_slots:46")
	for row_v in slots.players():
		if row_v is Dictionary:
			ensure_slot(int((row_v as Dictionary).get("slot", -1)))


func ensure_slot(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot_key := int(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd ensure_slot:53")
	if slot_key < 0:
		return {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd ensure_slot:55")
	if not _slots.has(slot_key):
		_slots[slot_key] = {
			"player_slot": slot_key,
			"accepted": {},             # quest_id: String -> entry Dictionary
			"pinned_quest_id": "",
			"discovered_rumors": [],    # Array[Dictionary]
			"chronicle_bookmarks": {},  # String(settlement_id) -> {settlement_id, chapter, page}
			"next_seq": 1,
		}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd ensure_slot:64")
	return _slots[slot_key]


func has_slot(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var slot_key := int(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd has_slot:69")
	return slot_key >= 0 and _slots.has(slot_key)


func slot_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var ids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd slot_ids:74")
	for k in _slots.keys():
		ids.append(int(k))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd slot_ids:76")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd slot_ids:77")
	return ids


func allocate_seq(player_slot: int, floor_seq: int = 0) -> int:
	var zzt := Time.get_ticks_usec()
	if int(player_slot) < 0:
		return -1
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd allocate_seq:83")
	var st := ensure_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd allocate_seq:84")
	var cur := int(st.get("next_seq", 1))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd allocate_seq:85")
	if floor_seq >= cur:
		cur = floor_seq + 1
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd allocate_seq:87")
	st["next_seq"] = cur + 1
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd allocate_seq:88")
	return cur


## Rewords an active quest's objective (the hour has changed what it asks). Nothing is told again.
func set_objective(player_slot: int, quest_id: String, objective: String) -> void:
	var zzt := Time.get_ticks_usec()
	var accepted: Dictionary = (_slots.get(player_slot, {}) as Dictionary).get("accepted", {})
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd set_objective:94")
	if objective != "" and accepted.has(quest_id) and String((accepted[quest_id] as Dictionary).get("status", "")) == "active":
		(accepted[quest_id] as Dictionary)["objective"] = objective


## Marks an active entry with a tick under `key` (an errand's word was given). Saved with the entry. False when there is none.
func mark_entry(player_slot: int, quest_id: String, key: String, tick: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var accepted: Dictionary = (_slots.get(player_slot, {}) as Dictionary).get("accepted", {})
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_entry:101")
	if not accepted.has(quest_id) or String((accepted[quest_id] as Dictionary).get("status", "")) != "active":
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_entry:103")
	(accepted[quest_id] as Dictionary)[key] = tick
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_entry:104")
	return true


## The live entry of an accepted quest (not a copy), {} when it is not in the journal: for whoever owns the quest to add a note.
func accepted_entry(player_slot: int, quest_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ((_slots.get(player_slot, {}) as Dictionary).get("accepted", {}) as Dictionary).get(quest_id, {})


func accept_quest(player_slot: int, quest: Dictionary, tick: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if int(player_slot) < 0:
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:115")
	var qid := String(quest.get("quest_id", ""))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:116")
	if qid.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:118")
	var q_state := String(quest.get("state", "active"))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:119")
	var q_state_tok := String(quest.get("state_token", "open"))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:120")
	if q_state != "active" or q_state_tok != "open":
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:122")
	var st := ensure_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:123")
	var accepted: Dictionary = st["accepted"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:124")
	if accepted.has(qid):
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:126")
	var surfaces: Dictionary = quest.get("surfaces", {}) if quest.get("surfaces") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:127")
	var clock: Dictionary = quest.get("clock", {}) if quest.get("clock") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:128")
	var active_comp: Dictionary = quest.get("active_complication", {}) if quest.get("active_complication") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:129")
	var sit_kind := String(quest.get("situation_kind", ""))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:130")
	var setl_id := int(quest.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:131")
	var ev_id := int(quest.get("event", int(quest.get("situation_id", 0))))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:132")
	var title_txt := String(surfaces.get("title", qid))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:133")
	accepted[qid] = {
		"quest_id": qid,
		"situation_id": int(quest.get("situation_id", 0)),
		"quest_kind": String(quest.get("quest_kind", "")),
		"situation_kind": sit_kind,
		"settlement_id": setl_id,
		"settlement_name": String(quest.get("settlement_name", "")),
		"title": title_txt,
		"objective": String(surfaces.get("objective", "")),
		"giver_name": String(quest.get("giver_name", "")),
		"template_id": String(quest.get("template_id", quest.get("frame_template_id", ""))),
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
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:159")
	if String(st.get("pinned_quest_id", "")) == "":
		st["pinned_quest_id"] = qid
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:161")
	_emit_slot_situation_notice(
		int(player_slot),
		sit_kind,
		String(clock.get("stage", "simmer")),
		setl_id,
		ev_id,
		int(tick),
		float(clock.get("urgency", 0.5)),
		false,
		title_txt
	)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd accept_quest:172")
	return true


func update_active_quest_snapshot(player_slot: int, quest: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(int(player_slot)):
		return
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:178")
	var st: Dictionary = _slots[int(player_slot)]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:179")
	var accepted: Dictionary = st["accepted"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:180")
	var qid := String(quest.get("quest_id", ""))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:181")
	if not accepted.has(qid):
		return
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:183")
	var entry: Dictionary = accepted[qid]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:184")
	if String(entry.get("status", "")) != "active":
		return
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:186")
	var clock: Dictionary = quest.get("clock", {})
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:187")
	entry["days_remaining"] = int(clock.get("days_remaining", 0))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:188")
	entry["urgency_tier"] = String(clock.get("urgency_tier", "calm"))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:189")
	var comp: Dictionary = quest.get("active_complication", {})
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd update_active_quest_snapshot:190")
	if not comp.is_empty():
		var note := String(comp.get("summary", ""))
		if not note.is_empty() and String(entry.get("complication_note", "")) != note:
			entry["complication_note"] = note
			var notes: Array = entry["notes"]
			var tagged := "[Complication] " + note
			if not (tagged in notes):
				notes.append(tagged)


func complete_quest(player_slot: int, quest_id: String, tick: int, outcome_note: String, why: Array = [], player_linked: bool = true, resolved_by_slot: int = -1, deed_kind: String = "") -> bool:
	var zzt := Time.get_ticks_usec()
	var slot_key := int(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:202")
	if slot_key < 0 or not _slots.has(slot_key):
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:204")
	var st: Dictionary = _slots[slot_key]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:205")
	var accepted: Dictionary = st["accepted"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:206")
	if not accepted.has(quest_id):
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:208")
	var entry: Dictionary = accepted[quest_id]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:209")
	if String(entry.get("status", "")) != "active":
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:211")
	entry["status"] = "completed"
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:212")
	entry["closed_tick"] = int(tick)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:213")
	entry["days_remaining"] = 0
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:214")
	entry["urgency_tier"] = "expired"
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:215")
	entry["outcome_note"] = outcome_note
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:216")
	entry["why"] = _copy_str_array(why)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:217")
	entry["player_linked"] = player_linked
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:218")
	entry["resolved_by_slot"] = int(resolved_by_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:219")
	if not outcome_note.is_empty():
		var notes: Array = entry["notes"]
		notes.append("[Resolved] " + outcome_note)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:222")
	if String(st.get("pinned_quest_id", "")) == quest_id:
		st["pinned_quest_id"] = _first_active_quest_id(accepted)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:224")
	var sit_kind := String(entry.get("situation_kind", ""))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:225")
	var setl_id := int(entry.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:226")
	var ev_id := int(entry.get("situation_id", 0))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:227")
	if not deed_kind.is_empty():
		_emit_slot_deed_notice(slot_key, deed_kind, setl_id, ev_id, int(tick), 0.75, player_linked, outcome_note)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:229")
	_emit_slot_situation_notice(slot_key, sit_kind, "closed", setl_id, ev_id, int(tick), 0.75, player_linked, outcome_note)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd complete_quest:230")
	return true


func fail_quest(player_slot: int, quest_id: String, tick: int, reason: String, why: Array = []) -> bool:
	var zzt := Time.get_ticks_usec()
	var slot_key := int(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:235")
	if slot_key < 0 or not _slots.has(slot_key):
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:237")
	var st: Dictionary = _slots[slot_key]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:238")
	var accepted: Dictionary = st["accepted"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:239")
	if not accepted.has(quest_id):
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:241")
	var entry: Dictionary = accepted[quest_id]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:242")
	if String(entry.get("status", "")) != "active":
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:244")
	entry["status"] = "failed"
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:245")
	entry["closed_tick"] = int(tick)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:246")
	entry["days_remaining"] = 0
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:247")
	entry["urgency_tier"] = "expired"
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:248")
	entry["outcome_note"] = reason
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:249")
	entry["why"] = _copy_str_array(why)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:250")
	if not reason.is_empty():
		var notes: Array = entry["notes"]
		notes.append("[Failed] " + reason)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:253")
	if String(st.get("pinned_quest_id", "")) == quest_id:
		st["pinned_quest_id"] = _first_active_quest_id(accepted)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:255")
	var sit_kind := String(entry.get("situation_kind", ""))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:256")
	var setl_id := int(entry.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:257")
	var ev_id := int(entry.get("situation_id", 0))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:258")
	var fail_stage := _resolve_fail_stage(sit_kind)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:259")
	_emit_slot_situation_notice(slot_key, sit_kind, fail_stage, setl_id, ev_id, int(tick), 0.70, false, reason)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd fail_quest:260")
	return true


func mark_moot(player_slot: int, quest_id: String, tick: int, moot_cause: String, moot_line: String, why: Array = [], resolved_by_slot: int = -1) -> bool:
	var zzt := Time.get_ticks_usec()
	var slot_key := int(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:265")
	if slot_key < 0 or not _slots.has(slot_key):
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:267")
	var st: Dictionary = _slots[slot_key]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:268")
	var accepted: Dictionary = st["accepted"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:269")
	if not accepted.has(quest_id):
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:271")
	var entry: Dictionary = accepted[quest_id]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:272")
	if String(entry.get("status", "")) != "active":
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:274")
	entry["status"] = "moot"
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:275")
	entry["closed_tick"] = int(tick)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:276")
	entry["moot_cause"] = moot_cause
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:277")
	entry["moot_line"] = moot_line
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:278")
	entry["why"] = _copy_str_array(why)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:279")
	entry["player_linked"] = false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:280")
	entry["resolved_by_slot"] = int(resolved_by_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:281")
	entry["days_remaining"] = 0
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:282")
	entry["urgency_tier"] = "expired"
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:283")
	var notes: Array = entry["notes"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:284")
	var moot_note := "[MOOT] %s (%s)" % [moot_line, moot_cause] if not moot_cause.is_empty() else "[MOOT] " + moot_line
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:285")
	if not (moot_note in notes):
		notes.append(moot_note)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:287")
	if String(st.get("pinned_quest_id", "")) == quest_id:
		st["pinned_quest_id"] = _first_active_quest_id(accepted)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:289")
	var sit_kind := String(entry.get("situation_kind", ""))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:290")
	var setl_id := int(entry.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:291")
	var ev_id := int(entry.get("situation_id", 0))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:292")
	_emit_slot_situation_notice(slot_key, sit_kind, "closed", setl_id, ev_id, int(tick), 0.50, false, moot_line if not moot_line.is_empty() else moot_cause)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd mark_moot:293")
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
	moot_line: String = "",
	deed_kind: String = ""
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
				if complete_quest(slot_key, quest_id, tick, surface_line if not surface_line.is_empty() else cause, why, player_linked, resolver_slot, deed_kind):
					affected.append(slot_key)
		elif new_state == "failed" or new_state == "closed":
			if fail_quest(slot_key, quest_id, tick, cause if not cause.is_empty() else surface_line, why):
				affected.append(slot_key)
	return affected


func pin_quest(player_slot: int, quest_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if int(player_slot) < 0:
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd pin_quest:345")
	var st := ensure_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd pin_quest:346")
	var accepted: Dictionary = st["accepted"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd pin_quest:347")
	if quest_id != "":
		if not accepted.has(quest_id):
			return false
		var entry: Dictionary = accepted[quest_id]
		if String(entry.get("status", "")) != "active":
			return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd pin_quest:353")
	st["pinned_quest_id"] = quest_id
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd pin_quest:354")
	return true


func get_pinned_quest_id(player_slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(int(player_slot)):
		return ""
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_pinned_quest_id:360")
	return String(_slots[int(player_slot)].get("pinned_quest_id", ""))


func record_rumor(player_slot: int, rumor: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if int(player_slot) < 0:
		return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd record_rumor:366")
	var st := ensure_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd record_rumor:367")
	var rid := String(rumor.get("rumor_id", ""))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd record_rumor:368")
	var list: Array = st["discovered_rumors"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd record_rumor:369")
	if not rid.is_empty():
		for existing in list:
			if existing is Dictionary and String(existing.get("rumor_id", "")) == rid:
				return false
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd record_rumor:373")
	list.append({
		"rumor_id": rid,
		"situation_id": int(rumor.get("situation_id", 0)),
		"settlement_id": int(rumor.get("settlement_id", 0)),
		"tick": int(rumor.get("tick", 0)),
		"text": String(rumor.get("text", "")),
	})
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd record_rumor:380")
	if list.size() > RUMORS_KEEP:       # cloud Z: the newest only (the save grew with every rumour heard)
		st["discovered_rumors"] = list.slice(list.size() - RUMORS_KEEP)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd record_rumor:382")
	return true


func get_rumors(player_slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_rumors:387")
	if not _slots.has(int(player_slot)):
		return out
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_rumors:389")
	for r in _slots[int(player_slot)].get("discovered_rumors", []):
		if r is Dictionary:
			out.append(r.duplicate(true))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_rumors:392")
	return out


func set_chronicle_bookmark(player_slot: int, settlement_id: int, chapter: int, page: int) -> void:
	var zzt := Time.get_ticks_usec()
	if int(player_slot) < 0:
		return
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd set_chronicle_bookmark:398")
	var st := ensure_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd set_chronicle_bookmark:399")
	var bm: Dictionary = st["chronicle_bookmarks"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd set_chronicle_bookmark:400")
	bm[str(settlement_id)] = {
		"settlement_id": int(settlement_id),
		"chapter": int(chapter),
		"page": int(page),
	}


func get_chronicle_bookmark(player_slot: int, settlement_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(int(player_slot)):
		return {"settlement_id": int(settlement_id), "chapter": 0, "page": 0}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_chronicle_bookmark:410")
	var bm: Dictionary = _slots[int(player_slot)].get("chronicle_bookmarks", {})
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_chronicle_bookmark:411")
	var key := str(settlement_id)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_chronicle_bookmark:412")
	if bm.has(key):
		return (bm[key] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_chronicle_bookmark:414")
	return {"settlement_id": int(settlement_id), "chapter": 0, "page": 0}


func get_entry(player_slot: int, quest_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(int(player_slot)):
		return {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_entry:420")
	var accepted: Dictionary = _slots[int(player_slot)]["accepted"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_entry:421")
	return (accepted[quest_id] as Dictionary).duplicate(true) if accepted.has(quest_id) else {}


func get_entries(player_slot: int, status_filter := "") -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_entries:426")
	if not _slots.has(int(player_slot)):
		return out
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_entries:428")
	var accepted: Dictionary = _slots[int(player_slot)]["accepted"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_entries:429")
	var keys := accepted.keys()
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_entries:430")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_entries:431")
	for k in keys:
		var e: Dictionary = accepted[k]
		if status_filter == "" or String(e.get("status", "")) == status_filter:
			out.append(e.duplicate(true))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_entries:435")
	return out


func get_slot_state(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(int(player_slot)):
		return {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd get_slot_state:441")
	return (_slots[int(player_slot)] as Dictionary).duplicate(true)


## Deterministic SHA-256 digest of a single player slot's quest log (via canonical RealmRng.hash_variant).
func slot_hash(player_slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return _Rng.hash_variant(get_slot_state(player_slot))


## Deterministic SHA-256 digest of all player slots' quest logs (via canonical RealmRng.hash_variant).
func all_slots_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return _Rng.hash_variant(_build_all_raw_dict())


# ------------------------------------------------------------------ SaveGame Envelope Persistence (PLYR)
## Lossless `$i64` JSON-safe Dictionary for a single player slot (for `SaveGame.slot_section` / `PLYR`).
func to_slot_save_dict(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(int(player_slot)):
		return _Rng.encode_json_safe({
			"schema_version": SCHEMA_VERSION,
			"player_slot": int(player_slot),
			"accepted": {},
			"pinned_quest_id": "",
			"discovered_rumors": [],
			"chronicle_bookmarks": {},
			"next_seq": 1,
		}, false)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd to_slot_save_dict:467")
	var raw := _build_slot_raw_dict(int(player_slot))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd to_slot_save_dict:468")
	return _Rng.encode_json_safe(raw, false)


## Restores a single player slot from a `PLYR` section dict (accepts both decoded ints and `$i64` dicts).
func from_slot_save_dict(player_slot: int, d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot_key := int(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_slot_save_dict:474")
	if slot_key < 0:
		return {"ok": false, "error": "invalid negative player_slot %d" % slot_key}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_slot_save_dict:476")
	var parsed := _parse_slot_dict(slot_key, d)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_slot_save_dict:477")
	if not bool(parsed["ok"]):
		return parsed
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_slot_save_dict:479")
	_slots[slot_key] = parsed["value"]
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_slot_save_dict:480")
	return {"ok": true, "error": ""}


## Lossless `$i64` JSON-safe Dictionary for ALL player slots.
func to_save_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _Rng.encode_json_safe(_build_all_raw_dict(), false)


## Restores ALL player slots from a `to_save_dict()` payload (no-op on invalid input; see `from_save_dict_checked`).
func from_save_dict(d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	from_save_dict_checked(d)


func from_save_dict_checked(data: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (data is Dictionary):
		return {"ok": false, "error": "quest_log snapshot must be a Dictionary"}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:496")
	var d: Dictionary = data
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:497")
	var fmt := String(d.get("format", ""))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:498")
	if fmt != "" and fmt != "realm-m4-player-quest-log" and fmt != "realm-player-quest-log":
		return {"ok": false, "error": "unsupported quest_log format '%s'" % fmt}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:500")
	var ver_v: Variant = d.get("schema_version", d.get("version", -1))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:501")
	var parsed_ver := _parse_int64(ver_v)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:502")
	if not bool(parsed_ver["ok"]) or int(parsed_ver["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported quest_log schema_version"}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:504")
	var raw_slots: Variant = d.get("slots", null)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:505")
	if not (raw_slots is Dictionary):
		return {"ok": false, "error": "quest_log missing slots Dictionary"}

	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:508")
	var parsed_slots: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:509")
	for k in (raw_slots as Dictionary).keys():
		var ks := String(k)
		if not ks.is_valid_int():
			return {"ok": false, "error": "invalid slot key '%s'" % ks}
		var slot_key := ks.to_int()
		if slot_key < 0:
			return {"ok": false, "error": "negative slot key %d" % slot_key}
		var pslot := _parse_slot_dict(slot_key, (raw_slots as Dictionary)[k])
		if not bool(pslot["ok"]):
			return pslot
		parsed_slots[slot_key] = pslot["value"]

	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:521")
	_slots = parsed_slots
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_save_dict_checked:522")
	return {"ok": true, "error": ""}


## Unified SaveGame / GameSession adapter:
##   - `to_dict(slot)` -> per-slot `PLYR` section dict (called by GameSession)
##   - `to_dict()`     -> full multi-slot dict (backwards-compatible with M4 callers)
func to_dict(player_slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if player_slot >= 0:
		return to_slot_save_dict(player_slot)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd to_dict:531")
	return to_save_dict()


## Unified SaveGame / GameSession adapter:
##   - `from_dict(slot: int, d: Dictionary)` -> returns `{ok, error}` (called by GameSession)
##   - `from_dict(d: Dictionary)`            -> returns `bool` (backwards-compatible with M4 callers)
func from_dict(arg1: Variant, arg2: Variant = null) -> Variant:
	var zzt := Time.get_ticks_usec()
	if arg1 is int and not (arg1 is bool) and arg2 != null:
		return from_slot_save_dict(int(arg1), arg2)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_dict:540")
	var res := from_save_dict_checked(arg1)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd from_dict:541")
	return bool(res["ok"])


# ------------------------------------------------------------------ Internal Helpers
func _build_slot_raw_dict(slot_key: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = (_slots[slot_key] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:547")
	var acc_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:548")
	var acc_in: Dictionary = st.get("accepted", {})
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:549")
	var qkeys := acc_in.keys()
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:550")
	qkeys.sort()
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:551")
	for qid in qkeys:
		var e: Dictionary = (acc_in[qid] as Dictionary).duplicate(true)
		e["situation_id"] = int(e.get("situation_id", 0))
		e["settlement_id"] = int(e.get("settlement_id", 0))
		e["accepted_tick"] = int(e.get("accepted_tick", 0))
		e["closed_tick"] = int(e.get("closed_tick", -1))
		e["days_remaining"] = maxi(0, int(e.get("days_remaining", 0)))
		e["resolved_by_slot"] = int(e.get("resolved_by_slot", -1))
		acc_out[String(qid)] = e
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:560")
	var rum_out: Array = []
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:561")
	for r in st.get("discovered_rumors", []):
		if r is Dictionary:
			var rd: Dictionary = (r as Dictionary).duplicate(true)
			rd["situation_id"] = int(rd.get("situation_id", 0))
			rd["settlement_id"] = int(rd.get("settlement_id", 0))
			rd["tick"] = int(rd.get("tick", 0))
			rum_out.append(rd)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:568")
	var bm_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:569")
	var bm_in: Dictionary = st.get("chronicle_bookmarks", {})
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:570")
	var bkeys := bm_in.keys()
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:571")
	bkeys.sort()
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:572")
	for bk in bkeys:
		var b: Dictionary = (bm_in[bk] as Dictionary).duplicate(true)
		b["settlement_id"] = int(b.get("settlement_id", String(bk).to_int()))
		b["chapter"] = int(b.get("chapter", 0))
		b["page"] = int(b.get("page", 0))
		bm_out[String(bk)] = b
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_slot_raw_dict:578")
	return {
		"schema_version": SCHEMA_VERSION,
		"player_slot": slot_key,
		"accepted": acc_out,
		"pinned_quest_id": String(st.get("pinned_quest_id", "")),
		"discovered_rumors": rum_out,
		"chronicle_bookmarks": bm_out,
		"next_seq": int(st.get("next_seq", 1)),
	}


func _build_all_raw_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out_slots: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_all_raw_dict:591")
	for slot_key: int in slot_ids():
		out_slots[str(slot_key)] = _build_slot_raw_dict(slot_key)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _build_all_raw_dict:593")
	return {
		"format": "realm-player-quest-log",
		"schema_version": SCHEMA_VERSION,
		"version": SCHEMA_VERSION,
		"slots": out_slots,
	}


func _parse_slot_dict(slot_key: int, raw_slot_v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (raw_slot_v is Dictionary):
		return {"ok": false, "error": "quest_log slot %d must be a Dictionary" % slot_key}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:604")
	var raw_slot: Dictionary = raw_slot_v
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:605")
	if raw_slot.has("schema_version"):
		var sv := _parse_int64(raw_slot["schema_version"])
		if not bool(sv["ok"]) or int(sv["value"]) != SCHEMA_VERSION:
			return {"ok": false, "error": "unsupported quest_log slot schema_version"}

	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:610")
	var next_seq_p := _parse_int64(raw_slot.get("next_seq", 1))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:611")
	if not bool(next_seq_p["ok"]) or int(next_seq_p["value"]) < 1:
		return {"ok": false, "error": "invalid next_seq for slot %d" % slot_key}

	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:614")
	var raw_acc: Variant = raw_slot.get("accepted", {})
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:615")
	if not (raw_acc is Dictionary):
		return {"ok": false, "error": "quest_log.accepted must be a Dictionary for slot %d" % slot_key}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:617")
	var clean_acc: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:618")
	for qid in (raw_acc as Dictionary).keys():
		var ev: Variant = (raw_acc as Dictionary)[qid]
		if not (ev is Dictionary):
			return {"ok": false, "error": "quest_log entry '%s' must be a Dictionary" % String(qid)}
		var e: Dictionary = (ev as Dictionary).duplicate(true)
		var sid_p := _parse_int64(e.get("situation_id", 0))
		var lid_p := _parse_int64(e.get("settlement_id", 0))
		var at_p := _parse_int64(e.get("accepted_tick", 0))
		var ct_p := _parse_int64(e.get("closed_tick", -1))
		var dr_p := _parse_int64(e.get("days_remaining", 0))
		var rbs_p := _parse_int64(e.get("resolved_by_slot", -1))
		if not (bool(sid_p["ok"]) and bool(lid_p["ok"]) and bool(at_p["ok"]) and bool(ct_p["ok"]) and bool(dr_p["ok"]) and bool(rbs_p["ok"])):
			return {"ok": false, "error": "invalid integer field in quest entry '%s'" % String(qid)}
		e["quest_id"] = String(e.get("quest_id", String(qid)))
		e["situation_id"] = int(sid_p["value"])
		e["settlement_id"] = int(lid_p["value"])
		e["accepted_tick"] = int(at_p["value"])
		e["closed_tick"] = int(ct_p["value"])
		e["days_remaining"] = maxi(0, int(dr_p["value"]))
		e["player_linked"] = bool(e.get("player_linked", false))
		e["resolved_by_slot"] = int(rbs_p["value"])
		e["why"] = _copy_str_array(e.get("why", []))
		var clean_notes: Array = []
		if e.get("notes") is Array:
			for n in (e["notes"] as Array):
				clean_notes.append(String(n))
		e["notes"] = clean_notes
		clean_acc[String(qid)] = e

	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:647")
	var raw_rums: Variant = raw_slot.get("discovered_rumors", [])
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:648")
	if not (raw_rums is Array):
		return {"ok": false, "error": "discovered_rumors must be an Array for slot %d" % slot_key}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:650")
	var clean_rums: Array = []
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:651")
	for r in (raw_rums as Array):
		if not (r is Dictionary):
			return {"ok": false, "error": "discovered_rumors element must be a Dictionary"}
		var rd: Dictionary = (r as Dictionary).duplicate(true)
		var rsid_p := _parse_int64(rd.get("situation_id", 0))
		var rlid_p := _parse_int64(rd.get("settlement_id", 0))
		var rtk_p := _parse_int64(rd.get("tick", 0))
		if not (bool(rsid_p["ok"]) and bool(rlid_p["ok"]) and bool(rtk_p["ok"])):
			return {"ok": false, "error": "invalid integer field in rumor entry"}
		rd["rumor_id"] = String(rd.get("rumor_id", ""))
		rd["situation_id"] = int(rsid_p["value"])
		rd["settlement_id"] = int(rlid_p["value"])
		rd["tick"] = int(rtk_p["value"])
		rd["text"] = String(rd.get("text", ""))
		clean_rums.append(rd)

	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:667")
	var raw_bm: Variant = raw_slot.get("chronicle_bookmarks", {})
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:668")
	if not (raw_bm is Dictionary):
		return {"ok": false, "error": "chronicle_bookmarks must be a Dictionary for slot %d" % slot_key}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:670")
	var clean_bm: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:671")
	for bk in (raw_bm as Dictionary).keys():
		var bv: Variant = (raw_bm as Dictionary)[bk]
		if not (bv is Dictionary):
			return {"ok": false, "error": "chronicle_bookmarks entry must be a Dictionary"}
		var b: Dictionary = (bv as Dictionary).duplicate(true)
		var bsid_p := _parse_int64(b.get("settlement_id", str(bk)))
		var bch_p := _parse_int64(b.get("chapter", 0))
		var bpg_p := _parse_int64(b.get("page", 0))
		if not (bool(bsid_p["ok"]) and bool(bch_p["ok"]) and bool(bpg_p["ok"])):
			return {"ok": false, "error": "invalid integer field in chronicle_bookmark"}
		b["settlement_id"] = int(bsid_p["value"])
		b["chapter"] = int(bch_p["value"])
		b["page"] = int(bpg_p["value"])
		clean_bm[String(bk)] = b

	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:686")
	var pin_id := String(raw_slot.get("pinned_quest_id", ""))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:687")
	if not pin_id.is_empty():
		if not clean_acc.has(pin_id) or String((clean_acc[pin_id] as Dictionary).get("status", "")) != "active":
			pin_id = _first_active_quest_id(clean_acc)

	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_slot_dict:691")
	return {
		"ok": true,
		"error": "",
		"value": {
			"player_slot": slot_key,
			"accepted": clean_acc,
			"pinned_quest_id": pin_id,
			"discovered_rumors": clean_rums,
			"chronicle_bookmarks": clean_bm,
			"next_seq": int(next_seq_p["value"]),
		},
	}


func _resolve_fail_stage(sit_kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	if notice_feed == null or sit_kind.is_empty():
		return "due"
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _resolve_fail_stage:708")
	if not notice_feed.entry_for_situation(sit_kind, "due").is_empty():
		return "due"
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _resolve_fail_stage:710")
	if not notice_feed.entry_for_situation(sit_kind, "strike").is_empty():
		return "strike"
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _resolve_fail_stage:712")
	return "closed"


func _emit_slot_situation_notice(
	player_slot: int,
	sit_kind: String,
	stage: String,
	settlement_id: int,
	event_id: int,
	tick: int,
	importance: float,
	player_caused: bool,
	text: String
) -> Dictionary:
	if notice_feed == null or sit_kind.is_empty() or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "detached"}
	var use_stage := stage
	if notice_feed.entry_for_situation(sit_kind, use_stage).is_empty():
		for fb: String in ["crisis", "strike", "boil", "simmer", "closed"]:
			if not notice_feed.entry_for_situation(sit_kind, fb).is_empty():
				use_stage = fb
				break
	if notice_feed.entry_for_situation(sit_kind, use_stage).is_empty():
		return {"ok": false, "routed": "unknown"}
	return notice_feed.push_situation(player_slot, sit_kind, use_stage, {
		"event_id": event_id,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": tick,
		"now_ms": tick * 1000,
		"importance": clampf(importance, 0.05, 1.0),
		"player_caused": player_caused,
		"text": text,
	})


func _emit_slot_deed_notice(
	player_slot: int,
	deed_kind: String,
	settlement_id: int,
	event_id: int,
	tick: int,
	importance: float,
	player_caused: bool,
	text: String
) -> Dictionary:
	if notice_feed == null or deed_kind.is_empty() or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "detached"}
	if notice_feed.entry_for_deed(deed_kind).is_empty():
		return {"ok": false, "routed": "unknown"}
	return notice_feed.push_deed(player_slot, deed_kind, {
		"event_id": event_id,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"is_actor": player_caused,
		"witnessed": true,
		"target_alive": true,
		"acted_on": true,
		"succeeded": true,
		"discovered": true,
		"tick": tick,
		"now_ms": tick * 1000,
		"importance": clampf(importance, 0.05, 1.0),
		"player_caused": player_caused,
		"text": text,
	})


static func _parse_int64(v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if v is int and not (v is bool):
		return {"ok": true, "value": int(v)}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_int64:785")
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 1 and d.has(_Rng.I64_TAG):
			return _Rng.from_hex64(d[_Rng.I64_TAG], false)
		return {"ok": false, "value": 0}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_int64:790")
	if v is float:
		var fv := float(v)
		if is_finite(fv) and absf(fv) <= float(_Rng.MAX_JSON_SAFE_INT) and fv == floor(fv):
			return {"ok": true, "value": int(fv)}
		return {"ok": false, "value": 0}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_int64:795")
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return {"ok": true, "value": s.to_int()}
		return {"ok": false, "value": 0}
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _parse_int64:800")
	return {"ok": false, "value": 0}


static func _first_active_quest_id(accepted: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var keys := accepted.keys()
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _first_active_quest_id:805")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _first_active_quest_id:806")
	for k in keys:
		if String((accepted[k] as Dictionary).get("status", "")) == "active":
			return String(k)
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _first_active_quest_id:809")
	return ""


static func _copy_str_array(arr: Variant) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _copy_str_array:814")
	if arr is Array:
		for item in (arr as Array):
			out.append(String(item))
	zzt = LoadTrace.zz(zzt, "player_quest_log.gd _copy_str_array:817")
	return out
