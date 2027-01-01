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

## Something was written into the journal of `player_slot`: a task begun, moved on, done or lost, with the paragraph as it
## stands there. Whoever listens shows it (LivingValley: the journal's pop-up); while somebody does, no toast says it too.
signal told(player_slot: int, kind: StringName, entry: Dictionary, paragraph: String)
## An open task has gone one step on (`done`), or asks another thing without his doing: for the ear (audio/aim_sound.gd).
signal aim_turned(player_slot: int, quest_id: String, done: bool)

const SCHEMA_VERSION := 1

var _slots: Dictionary = {}              # player_slot: int -> Dictionary
var notice_feed: _NoticeFeed = null      # Optional per-slot NoticeFeed sink


## Cloud Z (test_z_long_play, P soak band S8): rumours kept per slot, newest first out of the save.
const RUMORS_KEEP := 300

func attach_notice_feed(feed: _NoticeFeed) -> void:
	notice_feed = feed


## GameSession subsystem hooks (`PLYR`, per-slot)
func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	ensure_slot(slot)


func on_leave_slot(_slot: int) -> void:
	pass


func sync_from_player_slots(slots: PlayerSlots) -> void:
	if slots == null:
		return
	for row_v in slots.players():
		if row_v is Dictionary:
			ensure_slot(int((row_v as Dictionary).get("slot", -1)))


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
			"chronicle_bookmarks": {},  # String(settlement_id) -> {settlement_id, chapter, page}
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


## A hint that is said once in a journey: whether it was said, and that it is now. Kept with the slot's journal, which every
## kind of start has (the guided road's own save is there only for who takes that road).
func was_hinted(player_slot: int, key: String) -> bool:
	return has_slot(player_slot) and (_slots[int(player_slot)].get("hinted", {}) as Dictionary).has(key)


func note_hinted(player_slot: int, key: String) -> void:
	if int(player_slot) < 0 or key.is_empty():
		return
	var st := ensure_slot(player_slot)
	var h: Dictionary = st.get("hinted", {})
	h[key] = true
	st["hinted"] = h


## Up to which tick he has looked at the news and the talk of the road (the journal's second leaf); -1: never.
func heard_until(player_slot: int) -> int:
	return int(_slots[int(player_slot)].get("heard_until", -1)) if has_slot(player_slot) else -1


func note_heard(player_slot: int, tick: int) -> void:
	if int(player_slot) >= 0 and tick > heard_until(player_slot):
		ensure_slot(player_slot)["heard_until"] = tick


func allocate_seq(player_slot: int, floor_seq: int = 0) -> int:
	if int(player_slot) < 0:
		return -1
	var st := ensure_slot(player_slot)
	var cur := int(st.get("next_seq", 1))
	if floor_seq >= cur:
		cur = floor_seq + 1
	st["next_seq"] = cur + 1
	return cur


## Rewords an active quest's objective (the hour has changed what it asks). Nothing is told again.
func set_objective(player_slot: int, quest_id: String, objective: String) -> void:
	var accepted: Dictionary = (_slots.get(player_slot, {}) as Dictionary).get("accepted", {})
	if objective != "" and accepted.has(quest_id) and String((accepted[quest_id] as Dictionary).get("status", "")) == "active":
		(accepted[quest_id] as Dictionary)["objective"] = objective


## Whoever owns a kind of quest says here that its step is done, or has become another; the words come by `set_objective`.
func turn_aim(player_slot: int, quest_id: String, done := true) -> void:
	if String(accepted_entry(player_slot, quest_id).get("status", "")) == "active":
		aim_turned.emit(player_slot, quest_id, done)


# ------------------------------------------------------------------ a task, the same for every kind of quest

## What the card on the screen and the journal say of an open task, whatever kind it is (the lead, 31 December: one standard for every
## quest). The owner of a kind writes what it knows with `set_task`; INTERFACE draws `tasks`. It lies in the entry under "task" and is
## saved with it; a field nobody wrote has its default here.
##   aim       what to do now, begins with a verb ("" : the entry's objective)          who, why   who wants it, and why, one sentence
##   scale     0 an errand, 1 a town's matter, 2 a realm's; may rise                      gain, loss what he may win or lose, "" where he cannot know
##   due       the world's day it must be done by, -1: time does not count                due_hour  the hour of that day, -1: any
##   due_what  what falls on that day ("the hearing")                                     if_late   what happens if he does not come
##   fresh     the step changed and nobody has just said so to him: a notice may come up
const TASK := {"aim": "", "who": "", "why": "", "scale": 0, "due": -1, "due_hour": -1, "due_what": "", "if_late": "", "gain": "", "loss": "", "fresh": false}
const SCALE_ERRAND := 0
const SCALE_TOWN := 1
const SCALE_REALM := 2


## Writes `fields` (of TASK) into the open entry of `quest_id`; what is not named stays. False when there is no open entry, or a name or a
## type is not TASK's: then nothing is written.
func set_task(player_slot: int, quest_id: String, fields: Dictionary) -> bool:
	var e := accepted_entry(player_slot, quest_id)
	if e.is_empty() or String(e.get("status", "")) != "active":
		return false
	for k: Variant in fields:
		if not TASK.has(k) or typeof(fields[k]) != typeof(TASK[k]):
			push_warning("PlayerQuestLog.set_task: %s: '%s' is no field of a task, or not of its type" % [quest_id, k])
			return false
	var had: Dictionary = e.get("task", {})
	var grown := not had.is_empty() and int(fields.get("scale", 0)) > int(had.get("scale", 0))
	(e.get_or_add("task", {}) as Dictionary).merge(fields, true)
	if grown:
		told.emit(player_slot, &"grown", e, String(e["task"].get("why", "")))      # an errand has become a town's matter: a card says so
	return true


## Every open task of the slot, the tracked one first: {quest_id, title, quest_kind, tracked, and every field of TASK}. `today`, the world's
## day, makes a due day of the days an entry counts down where its owner has written none (an owner who knows of no day writes -1).
func tasks(player_slot: int, today := -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pin := get_pinned_quest_id(player_slot) if has_slot(player_slot) else ""
	for e: Dictionary in get_entries(player_slot, "active"):
		var t: Dictionary = TASK.merged(e.get("task", {}), true)
		for k: String in ["scale", "due", "due_hour"]:
			t[k] = int(t[k])                              # read back from a file a number may be a float
		if String(t["aim"]) == "":
			t["aim"] = String(e.get("objective", ""))
		if String(t["who"]) == "":
			t["who"] = String(e.get("giver_name", ""))
		if String(t["why"]) == "" and not (e.get("notes", []) as Array).is_empty():
			t["why"] = String((e["notes"] as Array)[0])
		if not (e.get("task", {}) as Dictionary).has("due") and today >= 0 and String(e.get("clock_kind", "none")) != "none" and int(e.get("days_remaining", 0)) > 0:
			t["due"] = today + int(e["days_remaining"])
		t.merge({"quest_id": String(e["quest_id"]), "title": String(e.get("title", "")), "quest_kind": String(e.get("quest_kind", "")), "tracked": String(e["quest_id"]) == pin}, true)
		if bool(t["tracked"]):
			out.push_front(t)
		else:
			out.append(t)
	return out


## Marks an active entry with a tick under `key` (an errand's word was given). Saved with the entry. False when there is none.
func mark_entry(player_slot: int, quest_id: String, key: String, tick: int) -> bool:
	var accepted: Dictionary = (_slots.get(player_slot, {}) as Dictionary).get("accepted", {})
	if not accepted.has(quest_id) or String((accepted[quest_id] as Dictionary).get("status", "")) != "active":
		return false
	(accepted[quest_id] as Dictionary)[key] = tick
	return true


## The live entry of an accepted quest (not a copy), {} when it is not in the journal: for whoever owns the quest to add a note.
func accepted_entry(player_slot: int, quest_id: String) -> Dictionary:
	return ((_slots.get(player_slot, {}) as Dictionary).get("accepted", {}) as Dictionary).get(quest_id, {})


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
	var sit_kind := String(quest.get("situation_kind", ""))
	var setl_id := int(quest.get("settlement_id", 0))
	var ev_id := int(quest.get("event", int(quest.get("situation_id", 0))))
	var title_txt := String(surfaces.get("title", qid))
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
	if String(st.get("pinned_quest_id", "")) == "":
		st["pinned_quest_id"] = qid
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
	if not bool(quest.get("heard", false)):           # "heard": somebody has just said it to him, and he said yes: nothing comes up
		told.emit(int(player_slot), &"begun", accepted[qid], String((accepted[qid]["notes"] as Array)[0]))
	return true


## An active entry grows by a paragraph, and its aim with it: the task moved on. False when there is no such task.
func add_paragraph(player_slot: int, quest_id: String, text: String, aim := "") -> bool:
	var entry := accepted_entry(player_slot, quest_id)
	if String(entry.get("status", "")) != "active" or text.strip_edges() == "" or text in (entry["notes"] as Array):
		return false
	(entry["notes"] as Array).append(text)
	if aim != "":
		entry["objective"] = aim
	told.emit(player_slot, &"moved", entry, text)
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
				told.emit(player_slot, &"moved", entry, note)


func complete_quest(player_slot: int, quest_id: String, tick: int, outcome_note: String, why: Array = [], player_linked: bool = true, resolved_by_slot: int = -1, deed_kind: String = "") -> bool:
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
	var sit_kind := String(entry.get("situation_kind", ""))
	var setl_id := int(entry.get("settlement_id", 0))
	var ev_id := int(entry.get("situation_id", 0))
	if not deed_kind.is_empty():
		_emit_slot_deed_notice(slot_key, deed_kind, setl_id, ev_id, int(tick), 0.75, player_linked, outcome_note)
	_emit_slot_situation_notice(slot_key, sit_kind, "closed", setl_id, ev_id, int(tick), 0.75, player_linked, outcome_note)
	told.emit(slot_key, &"done", entry, outcome_note)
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
	var sit_kind := String(entry.get("situation_kind", ""))
	var setl_id := int(entry.get("settlement_id", 0))
	var ev_id := int(entry.get("situation_id", 0))
	var fail_stage := _resolve_fail_stage(sit_kind)
	_emit_slot_situation_notice(slot_key, sit_kind, fail_stage, setl_id, ev_id, int(tick), 0.70, false, reason)
	told.emit(slot_key, &"lost", entry, reason)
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
	var sit_kind := String(entry.get("situation_kind", ""))
	var setl_id := int(entry.get("settlement_id", 0))
	var ev_id := int(entry.get("situation_id", 0))
	_emit_slot_situation_notice(slot_key, sit_kind, "closed", setl_id, ev_id, int(tick), 0.50, false, moot_line if not moot_line.is_empty() else moot_cause)
	told.emit(slot_key, &"lost", entry, moot_line)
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
	if String(rumor.get("short", "")) != "":        # the teller's own line for a list (the journal); absent where nobody wrote one
		(list[-1] as Dictionary)["short"] = String(rumor["short"])
	if list.size() > RUMORS_KEEP:       # cloud Z: the newest only (the save grew with every rumour heard)
		st["discovered_rumors"] = list.slice(list.size() - RUMORS_KEEP)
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


## Deterministic SHA-256 digest of a single player slot's quest log (via canonical RealmRng.hash_variant).
func slot_hash(player_slot: int) -> String:
	return _Rng.hash_variant(get_slot_state(player_slot))


## Deterministic SHA-256 digest of all player slots' quest logs (via canonical RealmRng.hash_variant).
func all_slots_hash() -> String:
	return _Rng.hash_variant(_build_all_raw_dict())


# ------------------------------------------------------------------ SaveGame Envelope Persistence (PLYR)
## Lossless `$i64` JSON-safe Dictionary for a single player slot (for `SaveGame.slot_section` / `PLYR`).
func to_slot_save_dict(player_slot: int) -> Dictionary:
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
	var raw := _build_slot_raw_dict(int(player_slot))
	return _Rng.encode_json_safe(raw, false)


## Restores a single player slot from a `PLYR` section dict (accepts both decoded ints and `$i64` dicts).
func from_slot_save_dict(player_slot: int, d: Variant) -> Dictionary:
	var slot_key := int(player_slot)
	if slot_key < 0:
		return {"ok": false, "error": "invalid negative player_slot %d" % slot_key}
	var parsed := _parse_slot_dict(slot_key, d)
	if not bool(parsed["ok"]):
		return parsed
	_slots[slot_key] = parsed["value"]
	return {"ok": true, "error": ""}


## Lossless `$i64` JSON-safe Dictionary for ALL player slots.
func to_save_dict() -> Dictionary:
	return _Rng.encode_json_safe(_build_all_raw_dict(), false)


## Restores ALL player slots from a `to_save_dict()` payload (no-op on invalid input; see `from_save_dict_checked`).
func from_save_dict(d: Dictionary) -> void:
	from_save_dict_checked(d)


func from_save_dict_checked(data: Variant) -> Dictionary:
	if not (data is Dictionary):
		return {"ok": false, "error": "quest_log snapshot must be a Dictionary"}
	var d: Dictionary = data
	var fmt := String(d.get("format", ""))
	if fmt != "" and fmt != "realm-m4-player-quest-log" and fmt != "realm-player-quest-log":
		return {"ok": false, "error": "unsupported quest_log format '%s'" % fmt}
	var ver_v: Variant = d.get("schema_version", d.get("version", -1))
	var parsed_ver := _parse_int64(ver_v)
	if not bool(parsed_ver["ok"]) or int(parsed_ver["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported quest_log schema_version"}
	var raw_slots: Variant = d.get("slots", null)
	if not (raw_slots is Dictionary):
		return {"ok": false, "error": "quest_log missing slots Dictionary"}

	var parsed_slots: Dictionary = {}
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

	_slots = parsed_slots
	return {"ok": true, "error": ""}


## Unified SaveGame / GameSession adapter:
##   - `to_dict(slot)` -> per-slot `PLYR` section dict (called by GameSession)
##   - `to_dict()`     -> full multi-slot dict (backwards-compatible with M4 callers)
func to_dict(player_slot: int = -1) -> Dictionary:
	if player_slot >= 0:
		return to_slot_save_dict(player_slot)
	return to_save_dict()


## Unified SaveGame / GameSession adapter:
##   - `from_dict(slot: int, d: Dictionary)` -> returns `{ok, error}` (called by GameSession)
##   - `from_dict(d: Dictionary)`            -> returns `bool` (backwards-compatible with M4 callers)
func from_dict(arg1: Variant, arg2: Variant = null) -> Variant:
	if arg1 is int and not (arg1 is bool) and arg2 != null:
		return from_slot_save_dict(int(arg1), arg2)
	var res := from_save_dict_checked(arg1)
	return bool(res["ok"])


# ------------------------------------------------------------------ Internal Helpers
func _build_slot_raw_dict(slot_key: int) -> Dictionary:
	var st: Dictionary = (_slots[slot_key] as Dictionary).duplicate(true)
	var acc_out: Dictionary = {}
	var acc_in: Dictionary = st.get("accepted", {})
	var qkeys := acc_in.keys()
	qkeys.sort()
	for qid in qkeys:
		var e: Dictionary = (acc_in[qid] as Dictionary).duplicate(true)
		e["situation_id"] = int(e.get("situation_id", 0))
		e["settlement_id"] = int(e.get("settlement_id", 0))
		e["accepted_tick"] = int(e.get("accepted_tick", 0))
		e["closed_tick"] = int(e.get("closed_tick", -1))
		e["days_remaining"] = maxi(0, int(e.get("days_remaining", 0)))
		e["resolved_by_slot"] = int(e.get("resolved_by_slot", -1))
		acc_out[String(qid)] = e
	var rum_out: Array = []
	for r in st.get("discovered_rumors", []):
		if r is Dictionary:
			var rd: Dictionary = (r as Dictionary).duplicate(true)
			rd["situation_id"] = int(rd.get("situation_id", 0))
			rd["settlement_id"] = int(rd.get("settlement_id", 0))
			rd["tick"] = int(rd.get("tick", 0))
			rum_out.append(rd)
	var bm_out: Dictionary = {}
	var bm_in: Dictionary = st.get("chronicle_bookmarks", {})
	var bkeys := bm_in.keys()
	bkeys.sort()
	for bk in bkeys:
		var b: Dictionary = (bm_in[bk] as Dictionary).duplicate(true)
		b["settlement_id"] = int(b.get("settlement_id", String(bk).to_int()))
		b["chapter"] = int(b.get("chapter", 0))
		b["page"] = int(b.get("page", 0))
		bm_out[String(bk)] = b
	var out := {
		"schema_version": SCHEMA_VERSION,
		"player_slot": slot_key,
		"accepted": acc_out,
		"pinned_quest_id": String(st.get("pinned_quest_id", "")),
		"discovered_rumors": rum_out,
		"chronicle_bookmarks": bm_out,
		"next_seq": int(st.get("next_seq", 1)),
	}
	var hinted: Array = (st.get("hinted", {}) as Dictionary).keys()
	if not hinted.is_empty():
		hinted.sort()
		out["hinted"] = hinted
	if int(st.get("heard_until", -1)) >= 0:
		out["heard_until"] = int(st["heard_until"])
	return out


func _build_all_raw_dict() -> Dictionary:
	var out_slots: Dictionary = {}
	for slot_key: int in slot_ids():
		out_slots[str(slot_key)] = _build_slot_raw_dict(slot_key)
	return {
		"format": "realm-player-quest-log",
		"schema_version": SCHEMA_VERSION,
		"version": SCHEMA_VERSION,
		"slots": out_slots,
	}


func _parse_slot_dict(slot_key: int, raw_slot_v: Variant) -> Dictionary:
	if not (raw_slot_v is Dictionary):
		return {"ok": false, "error": "quest_log slot %d must be a Dictionary" % slot_key}
	var raw_slot: Dictionary = raw_slot_v
	if raw_slot.has("schema_version"):
		var sv := _parse_int64(raw_slot["schema_version"])
		if not bool(sv["ok"]) or int(sv["value"]) != SCHEMA_VERSION:
			return {"ok": false, "error": "unsupported quest_log slot schema_version"}

	var next_seq_p := _parse_int64(raw_slot.get("next_seq", 1))
	if not bool(next_seq_p["ok"]) or int(next_seq_p["value"]) < 1:
		return {"ok": false, "error": "invalid next_seq for slot %d" % slot_key}

	var raw_acc: Variant = raw_slot.get("accepted", {})
	if not (raw_acc is Dictionary):
		return {"ok": false, "error": "quest_log.accepted must be a Dictionary for slot %d" % slot_key}
	var clean_acc: Dictionary = {}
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

	var raw_rums: Variant = raw_slot.get("discovered_rumors", [])
	if not (raw_rums is Array):
		return {"ok": false, "error": "discovered_rumors must be an Array for slot %d" % slot_key}
	var clean_rums: Array = []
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
		if rd.has("short"):
			rd["short"] = String(rd["short"])
		clean_rums.append(rd)

	var raw_bm: Variant = raw_slot.get("chronicle_bookmarks", {})
	if not (raw_bm is Dictionary):
		return {"ok": false, "error": "chronicle_bookmarks must be a Dictionary for slot %d" % slot_key}
	var clean_bm: Dictionary = {}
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

	var pin_id := String(raw_slot.get("pinned_quest_id", ""))
	if not pin_id.is_empty():
		if not clean_acc.has(pin_id) or String((clean_acc[pin_id] as Dictionary).get("status", "")) != "active":
			pin_id = _first_active_quest_id(clean_acc)

	var hinted: Dictionary = {}
	var raw_hinted: Variant = raw_slot.get("hinted", [])
	if raw_hinted is Array:
		for k: Variant in raw_hinted:
			hinted[String(k)] = true
	var heard_p := _parse_int64(raw_slot.get("heard_until", -1))

	var value := {
		"player_slot": slot_key,
		"accepted": clean_acc,
		"pinned_quest_id": pin_id,
		"discovered_rumors": clean_rums,
		"chronicle_bookmarks": clean_bm,
		"next_seq": int(next_seq_p["value"]),
	}
	# Only when there is something: a journal read back is the one that was saved, key by key (QuestIntegration INT-SAV hashes it).
	if not hinted.is_empty():
		value["hinted"] = hinted
	if bool(heard_p["ok"]) and int(heard_p["value"]) >= 0:
		value["heard_until"] = int(heard_p["value"])
	return {"ok": true, "error": "", "value": value}


func _resolve_fail_stage(sit_kind: String) -> String:
	if notice_feed == null or sit_kind.is_empty():
		return "due"
	if not notice_feed.entry_for_situation(sit_kind, "due").is_empty():
		return "due"
	if not notice_feed.entry_for_situation(sit_kind, "strike").is_empty():
		return "strike"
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
		"told": not told.get_connections().is_empty(),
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
	if v is int and not (v is bool):
		return {"ok": true, "value": int(v)}
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 1 and d.has(_Rng.I64_TAG):
			return _Rng.from_hex64(d[_Rng.I64_TAG], false)
		return {"ok": false, "value": 0}
	if v is float:
		var fv := float(v)
		if is_finite(fv) and absf(fv) <= float(_Rng.MAX_JSON_SAFE_INT) and fv == floor(fv):
			return {"ok": true, "value": int(fv)}
		return {"ok": false, "value": 0}
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return {"ok": true, "value": s.to_int()}
		return {"ok": false, "value": 0}
	return {"ok": false, "value": 0}


static func _first_active_quest_id(accepted: Dictionary) -> String:
	var keys := accepted.keys()
	keys.sort()
	for k in keys:
		if String((accepted[k] as Dictionary).get("status", "")) == "active":
			return String(k)
	return ""


static func _copy_str_array(arr: Variant) -> Array[String]:
	var out: Array[String] = []
	if arr is Array:
		for item in (arr as Array):
			out.append(String(item))
	return out
