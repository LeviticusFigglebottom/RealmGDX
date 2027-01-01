class_name NoticeFeed
extends RefCounted
## Unified surfacing notice feed (docs/SURFACING.md, data/surfacing/channels.json).
##
## Loads data/surfacing/channels.json at boot and keys all 209 entries by:
##   - "deed.<Kind>"
##   - "event.<Kind>"
##   - (situation_kind, stage)  (including stage = "closed")
##
## Strictly MULTIPLAYER_READY: all queues, toasts, notice boards, and journal logs are keyed
## per player_slot (int). ZERO singletons or static player state.

const SCHEMA_VERSION := 1
const DEFAULT_TOAST_MIN_INTERVAL_MS := 3000
const DEFAULT_MERGE_WINDOW_MS := 10000
const DEFAULT_MAX_ARRIVAL_ITEMS := 5
## Bounded per-slot state (docs/WORLD_VITALITY.md section P2, the walked valley's soak: a year of play grew this slot's
## save by 115 KB, a tenth of a kilobyte more each day, for as long as the game ran). Toasts already shown, the oldest
## notices on a board, news waiting for a place the player never visits and the oldest journal lines are let go.
const TOASTS_KEEP := 64
const BOARD_KEEP := 32
const ARRIVAL_KEEP := 48
const JOURNAL_KEEP := 200

var channels_meta: Dictionary = {}
var urgencies_meta: Dictionary = {}
var major_world_events: Array[String] = []
var covered_elsewhere: Dictionary = {}
var not_surfaced: Dictionary = {}

var _deed_entries: Dictionary = {}       # "deed.<Kind>" -> entry Dictionary
var _event_entries: Dictionary = {}      # "event.<Kind>" -> entry Dictionary
var _situation_entries: Dictionary = {}  # "<kind>|<stage>" -> entry Dictionary

var toast_min_interval_ms: int = DEFAULT_TOAST_MIN_INTERVAL_MS
var merge_window_ms: int = DEFAULT_MERGE_WINDOW_MS

var _slots: Dictionary = {}              # player_slot (int) -> per-slot state Dictionary


func _init(auto_load: bool = true, channels_path: String = "") -> void:
	if auto_load:
		load_channels(channels_path)


## Loads and indexes data/surfacing/channels.json (or an explicit path).
func load_channels(channels_path: String = "") -> Dictionary:
	_deed_entries.clear()
	_event_entries.clear()
	_situation_entries.clear()
	channels_meta.clear()
	urgencies_meta.clear()
	major_world_events.clear()
	covered_elsewhere.clear()
	not_surfaced.clear()

	var target := channels_path if channels_path != "" else DataRoot.surfacing_path()
	# The default table is read through the layered resolver (docs/prod/packs/DESIGN.md): the same document as
	# DataRoot unless a theme override or a data pack touches it. An explicit path is read as given.
	var parsed: Variant = DataRoot.load_json(target) if channels_path != "" else DataPacks.load_json("surfacing/channels.json")
	if not (parsed is Dictionary):
		return {"ok": false, "error": "cannot load surfacing channels from %s" % target, "count": 0}
	var root: Dictionary = parsed

	if root.get("channels") is Dictionary:
		channels_meta = (root["channels"] as Dictionary).duplicate(true)
	if root.get("urgencies") is Dictionary:
		urgencies_meta = (root["urgencies"] as Dictionary).duplicate(true)
	if root.get("major_world_events") is Array:
		for ev in (root["major_world_events"] as Array):
			major_world_events.append(String(ev))
	if root.get("covered_elsewhere") is Dictionary:
		covered_elsewhere = (root["covered_elsewhere"] as Dictionary).duplicate(true)
	if root.get("not_surfaced") is Dictionary:
		not_surfaced = (root["not_surfaced"] as Dictionary).duplicate(true)

	if root.get("deeds") is Dictionary:
		var deeds: Dictionary = root["deeds"]
		for k in deeds.keys():
			if deeds[k] is Dictionary:
				var key := String(k)
				var rec: Dictionary = (deeds[k] as Dictionary).duplicate(true)
				rec["key"] = key
				rec["block"] = "deeds"
				_deed_entries[key] = rec

	if root.get("situations") is Dictionary:
		var sits: Dictionary = root["situations"]
		for sk in sits.keys():
			if not (sits[sk] is Dictionary):
				continue
			var sdict: Dictionary = sits[sk]
			var kind := String(sk)
			if sdict.get("stages") is Dictionary:
				var stages: Dictionary = sdict["stages"]
				for st_k in stages.keys():
					if stages[st_k] is Dictionary:
						var st := String(st_k)
						var rec: Dictionary = (stages[st_k] as Dictionary).duplicate(true)
						rec["key"] = "situation.%s.%s" % [kind, st]
						rec["situation_kind"] = kind
						rec["stage"] = st
						rec["block"] = "situations"
						_situation_entries[_sit_key(kind, st)] = rec
			if sdict.get("closed") is Dictionary:
				var crec: Dictionary = (sdict["closed"] as Dictionary).duplicate(true)
				crec["key"] = "situation.%s.closed" % kind
				crec["situation_kind"] = kind
				crec["stage"] = "closed"
				crec["block"] = "situations"
				_situation_entries[_sit_key(kind, "closed")] = crec

	if root.get("world_events") is Dictionary:
		var evs: Dictionary = root["world_events"]
		for k in evs.keys():
			if evs[k] is Dictionary:
				var key := String(k)
				var rec: Dictionary = (evs[k] as Dictionary).duplicate(true)
				rec["key"] = key
				rec["block"] = "world_events"
				_event_entries[key] = rec

	return {"ok": true, "error": "", "count": entry_count()}


static func _sit_key(situation_kind: String, stage: String) -> String:
	return "%s|%s" % [situation_kind, stage]


func entry_count() -> int:
	return _deed_entries.size() + _situation_entries.size() + _event_entries.size()


func deed_entry_count() -> int:
	return _deed_entries.size()


func situation_entry_count() -> int:
	return _situation_entries.size()


func event_entry_count() -> int:
	return _event_entries.size()


func all_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dkeys := _deed_entries.keys()
	dkeys.sort()
	for k in dkeys:
		out.append(_deed_entries[k])
	var skeys := _situation_entries.keys()
	skeys.sort()
	for k in skeys:
		out.append(_situation_entries[k])
	var ekeys := _event_entries.keys()
	ekeys.sort()
	for k in ekeys:
		out.append(_event_entries[k])
	return out


func entry_for_deed(deed_kind: String) -> Dictionary:
	var k := deed_kind if deed_kind.begins_with("deed.") else ("deed." + deed_kind)
	return _deed_entries.get(k, {})


func entry_for_event(event_kind: String) -> Dictionary:
	var k := event_kind if event_kind.begins_with("event.") else ("event." + event_kind)
	return _event_entries.get(k, {})


func entry_for_situation(situation_kind: String, stage: String) -> Dictionary:
	return _situation_entries.get(_sit_key(situation_kind, stage), {})


func is_covered_elsewhere(event_kind: String) -> bool:
	var k := event_kind if event_kind.begins_with("event.") else ("event." + event_kind)
	return covered_elsewhere.has(k) or covered_elsewhere.has(event_kind)


func is_not_surfaced(event_kind: String) -> bool:
	var k := event_kind if event_kind.begins_with("event.") else ("event." + event_kind)
	return not_surfaced.has(k) or not_surfaced.has(event_kind)


# ---- Per-slot lifecycle (ZERO singletons) ----
static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION


## Creates an empty NoticeFeed sharing the loaded channels.json tables (used for transactional load staging).
func clone_empty() -> NoticeFeed:
	var nf := NoticeFeed.new(false)
	nf.channels_meta = channels_meta
	nf.urgencies_meta = urgencies_meta
	nf.major_world_events = major_world_events
	nf.covered_elsewhere = covered_elsewhere
	nf.not_surfaced = not_surfaced
	nf._deed_entries = _deed_entries
	nf._event_entries = _event_entries
	nf._situation_entries = _situation_entries
	nf.toast_min_interval_ms = toast_min_interval_ms
	nf.merge_window_ms = merge_window_ms
	return nf


func register_slot(player_slot: int) -> void:
	if not is_valid_slot(player_slot):
		return
	if not _slots.has(player_slot):
		_slots[player_slot] = _new_slot_state()


func unregister_slot(player_slot: int) -> void:
	_slots.erase(player_slot)


func has_slot(player_slot: int) -> bool:
	return _slots.has(player_slot)


func slot_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func _get_slot_state(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {}
	return _slots[player_slot]


static func _new_slot_state() -> Dictionary:
	return {
		"toasts": [],             # shown on-screen toasts
		"pending_toasts": [],     # rate-limited toasts waiting for next toast slot
		"arrival_queues": {},     # settlement_id (int) -> Array[Dictionary]
		"notice_boards": {},      # settlement_id (int) -> Array[Dictionary]
		"journal": [],            # seen now / next_visit entries linked to event_id for "Why?"
		"last_toast_ms": -1000000,
		"last_event_index": 0,
		"next_seq": 1,
	}


## Extracts the quoted line from a surfacing entry's example (docs/SURFACING.md step 3 placeholder text).
static func extract_notice_line(entry: Dictionary, custom_text: String = "") -> String:
	if custom_text.strip_edges() != "":
		return custom_text.strip_edges()
	var ex := String(entry.get("example", ""))
	var q1 := ex.find("\"")
	if q1 >= 0:
		var q2 := ex.find("\"", q1 + 1)
		if q2 > q1 + 1:
			return ex.substr(q1 + 1, q2 - q1 - 1)
	return ex


## Evaluates a `now` entry's `toast_when` condition against an event context dictionary.
static func evaluate_toast_when(toast_when: String, ctx: Dictionary) -> bool:
	if ctx.has("toast_when_override"):
		return bool(ctx["toast_when_override"])
	var tw := toast_when.strip_edges().to_lower()
	var is_actor := bool(ctx.get("is_actor", false))
	var witnessed := bool(ctx.get("witnessed", false))
	var traced := bool(ctx.get("traced_to_player", false))
	var caught := bool(ctx.get("caught", false))
	var sid := int(ctx.get("settlement_id", 0))
	var psid := int(ctx.get("player_settlement_id", 0))
	var in_same_setl := bool(ctx.get("in_settlement", false)) or (sid != 0 and psid == sid)
	var other_sid := int(ctx.get("other_settlement_id", 0))
	var rid := int(ctx.get("realm_id", 0))
	var other_rid := int(ctx.get("other_realm_id", 0))
	var prid := int(ctx.get("player_realm_id", 0))

	match tw:
		"always: you chose it", "always: you cast it", "always: you fought it", "always: you yielded", "always: it is yours":
			return bool(ctx.get("is_actor", true))
		"always, for every other player":
			return not is_actor
		"witnessed or traced to you":
			return witnessed or traced
		"caught in the act", "caught on the property":
			return caught or witnessed
		"a resident sees you":
			return witnessed or bool(ctx.get("resident_present", false))
		"the threat lands":
			return bool(ctx.get("succeeded", ctx.get("threat_landed", false)))
		"the rescued person or a witness lives":
			return bool(ctx.get("target_alive", false)) or witnessed
		"the accusation is acted on":
			return bool(ctx.get("acted_on", false))
		"the betrayed learn of it":
			return bool(ctx.get("discovered", witnessed))
		"you are in or entering the settlement":
			return in_same_setl or bool(ctx.get("entering_settlement", false))
		"you are in the building or the street outside":
			return in_same_setl or bool(ctx.get("in_building", false))
		"you are in, near or travelling to the town":
			return in_same_setl or bool(ctx.get("near_settlement", false)) or bool(ctx.get("travelling_to_settlement", false))
		"you are on that road or in either end town":
			return bool(ctx.get("on_road", false)) or in_same_setl or (other_sid != 0 and psid == other_sid)
		"your current settlement belonged to it":
			return bool(ctx.get("same_realm", false)) or (rid != 0 and prid == rid)
		"your current settlement belongs to either realm":
			return bool(ctx.get("same_realm", false)) or (rid != 0 and prid == rid) or (other_rid != 0 and prid == other_rid)
		_:
			return in_same_setl or is_actor or witnessed


## Ingests a deed event for a player slot.
func push_deed(player_slot: int, deed_kind: String, ctx: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "routed": "invalid_slot", "error": "unregistered or invalid player_slot %d" % player_slot}
	var entry := entry_for_deed(deed_kind)
	if entry.is_empty():
		return {"ok": false, "routed": "unknown", "error": "unknown deed kind: %s" % deed_kind}
	return _route_entry(player_slot, entry, ctx)


## Ingests a world event for a player slot.
func push_event(player_slot: int, event_kind: String, ctx: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "routed": "invalid_slot", "error": "unregistered or invalid player_slot %d" % player_slot}
	if is_not_surfaced(event_kind):
		return {"ok": true, "routed": "not_surfaced", "entry_key": event_kind}
	if is_covered_elsewhere(event_kind):
		if (event_kind == "Deed" or event_kind == "event.Deed") and ctx.has("deed_kind"):
			return push_deed(player_slot, String(ctx["deed_kind"]), ctx)
		if (event_kind == "SituationOpened" or event_kind == "event.SituationOpened" or event_kind == "SituationClosed" or event_kind == "event.SituationClosed") and ctx.has("situation_kind"):
			var stage := String(ctx.get("stage", "closed" if event_kind.ends_with("Closed") else "simmer"))
			return push_situation(player_slot, String(ctx["situation_kind"]), stage, ctx)
		return {"ok": true, "routed": "covered_elsewhere", "entry_key": event_kind}
	var entry := entry_for_event(event_kind)
	if entry.is_empty():
		return {"ok": false, "routed": "unknown", "error": "unknown event kind: %s" % event_kind}
	return _route_entry(player_slot, entry, ctx)


## Lane M: a notice the world itself has no event for (a herald's proclamation, a levy, refugees at the gate), told
## to `player_slot` now: an on-screen notice, the journal, and the board of `ctx.settlement_id`. `entry_key` is the
## channels.json entry it is closest to ("event.WarDeclared") or its own key ("event.Levy"); an unknown key routes as
## a `now` entry on the notice board. ctx: as push_event (text, settlement_id, tick, now_ms, importance, event_id).
func push_notice(player_slot: int, entry_key: String, ctx: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "routed": "invalid_slot", "error": "unregistered or invalid player_slot %d" % player_slot}
	var k := entry_key if entry_key.contains(".") else ("event." + entry_key)
	var entry: Dictionary = (_event_entries.get(k, {}) as Dictionary).duplicate(true)
	if entry.is_empty():
		entry = {"key": k, "block": "world_events", "urgency": "now", "toast_when": "",
			"channels": ["on_screen_notice", "notice_board", "chronicle_page", "news_on_arrival"]}
	entry["urgency"] = "now"
	var channels: Array = entry.get("channels", [])
	if not ("notice_board" in channels):
		channels.append("notice_board")
	entry["channels"] = channels
	var c := ctx.duplicate()
	c["toast_when_override"] = true
	return _route_entry(player_slot, entry, c)


## Ingests a notice the game reads from Chronicle STATE because the Chronicle emits no Event for it (a caravan's
## arrival: OP_CARAVAN_ARRIVE emits none). `entry_key` must not shadow a channels.json entry; the entry is built here
## ({urgency, channels, toast_when}) and routed exactly like a world event for that slot.
func push_presented(player_slot: int, entry_key: String, entry: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "routed": "invalid_slot", "error": "unregistered or invalid player_slot %d" % player_slot}
	if _event_entries.has(entry_key) or _deed_entries.has(entry_key):
		return {"ok": false, "routed": "unknown", "error": "%s is a channels.json entry; use push_event" % entry_key}
	var rec := entry.duplicate(true)
	rec["key"] = entry_key
	rec["block"] = "presented"
	return _route_entry(player_slot, rec, ctx)


## Ingests a situation stage change or close for a player slot.
func push_situation(player_slot: int, situation_kind: String, stage: String, ctx: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "routed": "invalid_slot", "error": "unregistered or invalid player_slot %d" % player_slot}
	var entry := entry_for_situation(situation_kind, stage)
	if entry.is_empty():
		return {"ok": false, "routed": "unknown", "error": "unknown situation (%s, %s)" % [situation_kind, stage]}
	return _route_entry(player_slot, entry, ctx)


func _route_entry(player_slot: int, entry: Dictionary, ctx: Dictionary) -> Dictionary:
	var st := _get_slot_state(player_slot)
	if st.is_empty():
		return {"ok": false, "routed": "invalid_slot", "error": "unregistered or invalid player_slot %d" % player_slot}
	var urgency := String(entry.get("urgency", "background"))
	var channels: Array = entry.get("channels", [])
	var entry_key := String(entry.get("key", ""))
	var event_id := int(ctx.get("event_id", 0))
	var settlement_id := int(ctx.get("settlement_id", 0))
	var tick := int(ctx.get("tick", 0))
	var raw_imp: Variant = ctx.get("importance", 0.5)
	var importance := float(raw_imp) if ((raw_imp is float or raw_imp is int) and not (raw_imp is bool)) else 0.5
	if not is_finite(importance):
		importance = 0.5
	var player_caused := bool(ctx.get("player_caused", false))
	var now_ms := int(ctx.get("now_ms", tick * 1000))
	var text := extract_notice_line(entry, String(ctx.get("text", "")))
	var short := String(ctx.get("short", entry.get("short", "")))      # the teller's own line for a list (the journal); kept only where there is one

	if urgency == "background":
		return {"ok": true, "routed": "background", "entry_key": entry_key}
	# Lane M (realm-aware routing): news of the player's own realm (a peace, a new ruler) is told now, not on the next
	# visit to the capital. `force_now` lifts a `next_visit` entry to `now`; the caller decides with toast_when_override.
	if urgency == "next_visit" and bool(ctx.get("force_now", false)):
		urgency = "now"

	# Check `now` urgency: evaluate toast_when; if false, fall through to `next_visit`.
	if urgency == "now":
		var tw := String(entry.get("toast_when", ""))
		if evaluate_toast_when(tw, ctx):
			var toast_res := _enqueue_toast(st, entry_key, event_id, settlement_id, tick, importance, player_caused, text, now_ms, channels, bool(ctx.get("told", false)), short)
			if "notice_board" in channels and settlement_id != 0:
				_post_notice_board(st, settlement_id, entry_key, event_id, tick, text, short)
			return toast_res
		# Fall through to next_visit when toast_when is false (docs/SURFACING.md §Urgency)

	# `next_visit` (or `now` fallthrough)
	var item := {
		"seq": int(st["next_seq"]),
		"entry_key": entry_key,
		"event_id": event_id,
		"settlement_id": settlement_id,
		"tick": tick,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
		"urgency": urgency,
		"channels": channels.duplicate(),
	}
	if short != "":
		item["short"] = short
	st["next_seq"] = int(st["next_seq"]) + 1

	var queues: Dictionary = st["arrival_queues"]
	if not queues.has(settlement_id):
		queues[settlement_id] = []
	(queues[settlement_id] as Array).append(item)
	_trim(queues[settlement_id], ARRIVAL_KEEP)

	if "notice_board" in channels and settlement_id != 0:
		_post_notice_board(st, settlement_id, entry_key, event_id, tick, text, short)

	return {"ok": true, "routed": "next_visit", "entry_key": entry_key, "settlement_id": settlement_id, "item": item}


func _enqueue_toast(
	st: Dictionary,
	entry_key: String,
	event_id: int,
	settlement_id: int,
	tick: int,
	importance: float,
	player_caused: bool,
	text: String,
	now_ms: int,
	channels: Array,
	told := false,         # said already on a card of its own (the journal's pop-up): it is written down, no toast comes up
	short := ""
) -> Dictionary:
	var merge_key := "%s|%d|%s" % [entry_key, settlement_id, text]
	var toasts: Array = st["toasts"]
	var pending: Array = st["pending_toasts"]

	# Merge duplicate toasts within merge_window_ms (checking both active and pending lists)
	for list_arr: Array in [toasts, pending]:
		for i in range(list_arr.size() - 1, -1, -1):
			var existing: Dictionary = list_arr[i]
			var delta := now_ms - int(existing.get("last_ms", 0))
			if String(existing.get("merge_key", "")) == merge_key and delta >= 0 and delta <= merge_window_ms:
				existing["count"] = int(existing.get("count", 1)) + 1
				existing["last_ms"] = now_ms
				existing["last_tick"] = tick
				var eids: Array = existing.get("event_ids", [])
				if event_id != 0 and not (event_id in eids):
					eids.append(event_id)
				existing["event_ids"] = eids
				# Update linked journal entry count if already shown
				_update_journal_merge(st, int(existing["seq"]), int(existing["count"]), event_id)
				return {"ok": true, "routed": "now_merged", "entry_key": entry_key, "toast": existing}

	var seq := int(st["next_seq"])
	st["next_seq"] = seq + 1
	var eids_init: Array = [event_id] if event_id != 0 else []
	var toast := {
		"seq": seq,
		"entry_key": entry_key,
		"merge_key": merge_key,
		"event_id": event_id,
		"event_ids": eids_init,
		"settlement_id": settlement_id,
		"tick": tick,
		"last_tick": tick,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
		"count": 1,
		"first_ms": now_ms,
		"last_ms": now_ms,
		"channels": channels.duplicate(),
	}
	if short != "":
		toast["short"] = short

	if short != "":
		toast["short"] = short

	if told:
		_append_journal(st, toast, "now")
		return {"ok": true, "routed": "told", "entry_key": entry_key, "toast": toast}

	var last_ms := int(st["last_toast_ms"])
	if (now_ms - last_ms) >= toast_min_interval_ms:
		st["last_toast_ms"] = now_ms
		toasts.append(toast)
		_trim(toasts, TOASTS_KEEP)
		_append_journal(st, toast, "now")
		return {"ok": true, "routed": "now", "entry_key": entry_key, "toast": toast}

	# Rate-limited: defer to pending queue until toast_min_interval_ms elapses
	pending.append(toast)
	return {"ok": true, "routed": "now_rate_limited", "entry_key": entry_key, "toast": toast}


## Releases rate-limited pending toasts once toast_min_interval_ms has elapsed.
func flush_pending_toasts(player_slot: int, now_ms: int) -> Array[Dictionary]:
	var st := _get_slot_state(player_slot)
	if st.is_empty():
		return []
	var pending: Array = st["pending_toasts"]
	var released: Array[Dictionary] = []
	while not pending.is_empty():
		var last_ms := int(st["last_toast_ms"])
		if (now_ms - last_ms) < toast_min_interval_ms:
			break
		var toast: Dictionary = pending.pop_front()
		toast["shown_ms"] = now_ms
		st["last_toast_ms"] = now_ms
		(st["toasts"] as Array).append(toast)
		_trim(st["toasts"], TOASTS_KEEP)
		_append_journal(st, toast, "now")
		released.append(toast)
	return released


func _post_notice_board(st: Dictionary, settlement_id: int, entry_key: String, event_id: int, tick: int, text: String, short := "") -> void:
	var boards: Dictionary = st["notice_boards"]
	if not boards.has(settlement_id):
		boards[settlement_id] = []
	(boards[settlement_id] as Array).append({
		"entry_key": entry_key,
		"event_id": event_id,
		"settlement_id": settlement_id,
		"tick": tick,
		"text": text,
	})
	if short != "":
		((boards[settlement_id] as Array)[-1] as Dictionary)["short"] = short
	_trim(boards[settlement_id], BOARD_KEEP)


## Drops the oldest entries of `arr` (in place) beyond `keep`.
static func _trim(arr: Array, keep: int) -> void:
	if arr.size() > keep:
		var cut := arr.size() - keep
		for i in keep:
			arr[i] = arr[i + cut]
		arr.resize(keep)


func _append_journal(st: Dictionary, item: Dictionary, source: String) -> void:
	var j: Array = st["journal"]
	j.append({
		"seq": int(item.get("seq", 0)),
		"source": source,
		"entry_key": String(item.get("entry_key", "")),
		"event_id": int(item.get("event_id", 0)),
		"event_ids": (item.get("event_ids", [int(item.get("event_id", 0))]) as Array).duplicate(),
		"settlement_id": int(item.get("settlement_id", 0)),
		"tick": int(item.get("tick", 0)),
		"importance": float(item.get("importance", 0.5)),
		"player_caused": bool(item.get("player_caused", false)),
		"text": String(item.get("text", "")),
		"count": int(item.get("count", 1)),
	})
	if String(item.get("short", "")) != "":
		(j[-1] as Dictionary)["short"] = String(item["short"])
	_trim(j, JOURNAL_KEEP)


func _update_journal_merge(st: Dictionary, seq: int, new_count: int, event_id: int) -> void:
	var j: Array = st["journal"]
	for i in range(j.size() - 1, -1, -1):
		var rec: Dictionary = j[i]
		if int(rec.get("seq", -1)) == seq:
			rec["count"] = new_count
			if event_id != 0:
				var eids: Array = rec.get("event_ids", [])
				if not (event_id in eids):
					eids.append(event_id)
				rec["event_ids"] = eids
			return


## Pops the arrival digest for (player_slot, settlement_id): at most max_items (default 5),
## ranked by importance descending, with player-caused items placed LAST (docs/SURFACING.md).
## Every item surfaced in the digest is appended to the slot's journal log (linked to event_id for "Why?").
func pop_arrival_digest(player_slot: int, settlement_id: int, max_items: int = DEFAULT_MAX_ARRIVAL_ITEMS) -> Array[Dictionary]:
	var st := _get_slot_state(player_slot)
	if st.is_empty():
		return []
	var queues: Dictionary = st["arrival_queues"]
	if not queues.has(settlement_id):
		return []
	var raw: Array = queues[settlement_id]
	queues.erase(settlement_id)
	if raw.is_empty():
		return []

	# 1. Pick top max_items by importance (deterministic tie-break: tick desc, event_id asc, seq asc)
	var ranked: Array = raw.duplicate()
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia := float(a.get("importance", 0.0))
		var ib := float(b.get("importance", 0.0))
		if absf(ia - ib) > 1e-9:
			return ia > ib
		var ta := int(a.get("tick", 0))
		var tb := int(b.get("tick", 0))
		if ta != tb:
			return ta > tb
		var ea := int(a.get("event_id", 0))
		var eb := int(b.get("event_id", 0))
		if ea != eb:
			return ea < eb
		return int(a.get("seq", 0)) < int(b.get("seq", 0))
	)
	var cap := maxi(0, max_items)
	var chosen: Array = ranked.slice(0, mini(cap, ranked.size()))

	# 2. Order chosen items: non-player-caused first (by importance desc), player-caused LAST (by importance desc)
	chosen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := 1 if bool(a.get("player_caused", false)) else 0
		var pb := 1 if bool(b.get("player_caused", false)) else 0
		if pa != pb:
			return pa < pb
		var ia := float(a.get("importance", 0.0))
		var ib := float(b.get("importance", 0.0))
		if absf(ia - ib) > 1e-9:
			return ia > ib
		var ta := int(a.get("tick", 0))
		var tb := int(b.get("tick", 0))
		if ta != tb:
			return ta > tb
		return int(a.get("event_id", 0)) < int(b.get("event_id", 0))
	)

	var out: Array[Dictionary] = []
	for item_v in chosen:
		var item: Dictionary = item_v
		_append_journal(st, item, "next_visit")
		out.append(item)
	return out


func get_toasts(player_slot: int) -> Array:
	var st := _get_slot_state(player_slot)
	return [] if st.is_empty() else (st["toasts"] as Array).duplicate(true)


func get_pending_toasts(player_slot: int) -> Array:
	var st := _get_slot_state(player_slot)
	return [] if st.is_empty() else (st["pending_toasts"] as Array).duplicate(true)


## The last thing told to `player_slot` ({} none): its journal line itself, to be read and not written.
func newest(player_slot: int) -> Dictionary:
	var j: Array = _get_slot_state(player_slot).get("journal", [])
	return {} if j.is_empty() else j[-1] as Dictionary


func get_journal(player_slot: int) -> Array:
	var st := _get_slot_state(player_slot)
	return [] if st.is_empty() else (st["journal"] as Array).duplicate(true)


func get_notice_board(player_slot: int, settlement_id: int) -> Array:
	var st := _get_slot_state(player_slot)
	if st.is_empty():
		return []
	var boards: Dictionary = st["notice_boards"]
	if not boards.has(settlement_id):
		return []
	return (boards[settlement_id] as Array).duplicate(true)


func pending_arrival_count(player_slot: int, settlement_id: int) -> int:
	var st := _get_slot_state(player_slot)
	if st.is_empty():
		return 0
	var queues: Dictionary = st["arrival_queues"]
	if not queues.has(settlement_id):
		return 0
	return (queues[settlement_id] as Array).size()


# ---- Per-slot persistence (for PLYR chunk in SaveGame; docs/SAVES.md §2) ----
func to_dict(player_slot: int) -> Dictionary:
	var st := _get_slot_state(player_slot)
	if st.is_empty():
		return {}
	var aq_out: Dictionary = {}
	var aq: Dictionary = st["arrival_queues"]
	var aq_keys: Array[int] = []
	for k in aq.keys():
		aq_keys.append(int(k))
	aq_keys.sort()
	for sid: int in aq_keys:
		aq_out[RealmRng.to_hex64(sid)] = (aq[sid] as Array).duplicate(true)

	var nb_out: Dictionary = {}
	var nb: Dictionary = st["notice_boards"]
	var nb_keys: Array[int] = []
	for k in nb.keys():
		nb_keys.append(int(k))
	nb_keys.sort()
	for sid: int in nb_keys:
		nb_out[RealmRng.to_hex64(sid)] = (nb[sid] as Array).duplicate(true)

	return {
		"schema_version": SCHEMA_VERSION,
		"toasts": (st["toasts"] as Array).duplicate(true),
		"pending_toasts": (st["pending_toasts"] as Array).duplicate(true),
		"arrival_queues": aq_out,
		"notice_boards": nb_out,
		"journal": (st["journal"] as Array).duplicate(true),
		"last_toast_ms": int(st["last_toast_ms"]),
		"last_event_index": int(st["last_event_index"]),
		"next_seq": int(st["next_seq"]),
	}


static func _validate_dict_array(val: Variant, field: String) -> String:
	if not (val is Array):
		return "notice_feed.%s must be an Array" % field
	for item in (val as Array):
		if not (item is Dictionary):
			return "notice_feed.%s elements must be Dictionaries" % field
		var rec: Dictionary = item
		if rec.has("importance"):
			var imp: Variant = rec["importance"]
			if (imp is bool) or not (imp is float or imp is int) or not is_finite(float(imp)):
				return "notice_feed.%s contains non-finite importance" % field
	return ""


static func _parse_settlement_key(ks: String) -> Dictionary:
	var parsed_hex := RealmRng.from_hex64(ks, false)
	if bool(parsed_hex["ok"]):
		return {"ok": true, "value": int(parsed_hex["value"])}
	if ks.is_valid_int():
		return {"ok": true, "value": ks.to_int()}
	return {"ok": false, "value": 0}


func from_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "notice_feed snapshot must be a Dictionary"}
	var snap: Dictionary = d
	if not snap.has("schema_version"):
		return {"ok": false, "error": "notice_feed snapshot missing schema_version"}
	var ver_v: Variant = snap["schema_version"]
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported notice_feed schema_version %s" % str(ver_v)}

	var st := _new_slot_state()
	for list_key: String in ["toasts", "pending_toasts", "journal"]:
		if snap.has(list_key):
			var lerr := _validate_dict_array(snap[list_key], list_key)
			if lerr != "":
				return {"ok": false, "error": lerr}
			st[list_key] = (snap[list_key] as Array).duplicate(true)

	for map_key: String in ["arrival_queues", "notice_boards"]:
		if snap.has(map_key):
			if not (snap[map_key] is Dictionary):
				return {"ok": false, "error": "notice_feed.%s must be a Dictionary" % map_key}
			var map_in: Dictionary = snap[map_key]
			var map_out: Dictionary = {}
			for k in map_in.keys():
				if not (k is String or k is StringName):
					return {"ok": false, "error": "notice_feed.%s key must be a String" % map_key}
				var ks := String(k)
				var pid := _parse_settlement_key(ks)
				if not bool(pid["ok"]):
					return {"ok": false, "error": "notice_feed.%s has invalid settlement key '%s'" % [map_key, ks]}
				var merr := _validate_dict_array(map_in[k], "%s[%s]" % [map_key, ks])
				if merr != "":
					return {"ok": false, "error": merr}
				map_out[int(pid["value"])] = (map_in[k] as Array).duplicate(true)
			st[map_key] = map_out

	for int_key: String in ["last_toast_ms", "last_event_index", "next_seq"]:
		if snap.has(int_key):
			var iv: Variant = snap[int_key]
			if (iv is bool) or not (iv is int):
				return {"ok": false, "error": "notice_feed.%s must be an int" % int_key}
			st[int_key] = int(iv)
	if int(st["next_seq"]) < 1:
		return {"ok": false, "error": "notice_feed.next_seq must be >= 1"}

	_slots[player_slot] = st
	return {"ok": true, "error": ""}
