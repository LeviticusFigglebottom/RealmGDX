class_name ValleyQuestBoard
extends RefCounted
## Belorgard's notice board and the valley's quest loop (WS5; docs/slice/ws5-deeds/README.md).
##   - Lists the work posted in the valley: Chronicle Situations materialised by QuestDirector (shortage, threat, ...)
##     and the M5 beat quests of SituationDensityDirector / M5BeatEngine, each with its visible clock.
##   - Accepts one from live UI: Chronicle quests through ValleySession.accept_quest_via_bus (the canonical
##     `accept_quest` command), M5 quests through SituationDensityDirector.accept_quest. Either way the quest lands in
##     the player's journal (PlayerQuestLog, the journal screen's source).
##   - Watches QuestDirector.sync results: a quest that resolves by its predicate or goes moot posts a proclamation on
##     the board and a pin on the player's map, with the day it happened.
## `accept_from_hook(slot, giver_id)` is the one call a dialogue `request.hook` needs (WS3).
## Per player slot; no player singletons.

const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _DensityDirector = preload("res://quests/density_director.gd")
const _JourneyKnobs := preload("res://core/journey_knobs.gd")

const TICKS_PER_DAY := 1440
const MAX_PROCLAMATIONS := 12

## The ValleySession, held weakly (the session owns this object; a strong ref back would be a leaked cycle).
var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null
var _session_ref: WeakRef = null
var density: Object = null                 # SituationDensityDirector (owns its M5BeatEngine)
var proclamations: Array = []              # newest first: {quest_id, kind, title, text, tick, date, clock, settlement_id}
var _seen_closed: Dictionary = {}          # quest_id -> true once proclaimed
var _density_joined: Dictionary = {}       # slot -> true
var _open_seen: Dictionary = {}            # Chronicle quest ids open at the last on_sync
## Errands a data pack posts on the board, and the town's own work when the world posts little (ValleyErrands).
var errands: ValleyErrands = null
## The town's own work as it was drawn, {day, rows} (ValleyErrands.refresh), and the taken matters' places and steps, "slot:quest
## id" -> {at, done, mode} (BoardEnds). They are saved with the board.
var town_work: Dictionary = {}
var ends_state: Dictionary = {}
var asked_state: Dictionary = {}           # "slot:errand id" -> what became of a resident's errand (ValleyErrands.asked_state)
var _ends: BoardEnds = null


func _init(p_session: Object = null) -> void:
	session = p_session


## Wires the M5 director to the live Chronicle (settlements, notables, stress) at the current tick.
func ensure_density() -> Object:
	if density != null or session == null or session.get(&"chronicle") == null:
		return density
	density = _DensityDirector.new(null, maxi(1, int(session.get(&"world_seed"))))
	density.real_wishes_only = true         # spec G047: a thwarted wish here is a named townsman's (ValleyMatters), never drawn
	_JourneyKnobs.apply_director(density, _JourneyKnobs.overrides_of(session))   # the journey's quest knobs (c-config)
	density.sync_valley_from_chronicle(session.chronicle, 5, int(session.active_settlement_id))
	if session.get(&"notice_feed") != null:
		density.attach_notice_feed(session.notice_feed)
	return density


func _ensure_density_slot(slot: int) -> void:
	ensure_density()
	if density == null or _density_joined.has(slot):
		return
	var sid := int(session.active_settlement_id)
	var res: Dictionary = density.join_player(slot, sid, "")
	if not bool(res.get("ok", false)):
		var ids: Array = density._sorted_settlement_ids()
		if not ids.is_empty():
			density.join_player(slot, int(ids[0]), "")
	_density_joined[slot] = true


## Called from ValleySession.sync_all with QuestDirector.sync's summary: steps the M5 director one day per Chronicle
## day passed, and posts proclamations for quests that closed.
func on_sync(q_sync: Dictionary) -> void:
	if session == null or session.get(&"chronicle") == null:
		return
	var now := int(session.chronicle.call(&"get_tick"))
	if density != null and int(density.current_tick) > now + TICKS_PER_DAY:
		density = null                          # the Chronicle went back (a save was loaded)
		_density_joined.clear()
	ensure_density()
	if density != null:
		for slot: int in session.quest_log.slot_ids():
			_ensure_density_slot(slot)
		var guard := 0
		while int(density.current_tick) + TICKS_PER_DAY <= now and guard < 30:
			var before: Dictionary = {}
			for q: Dictionary in density.beat_engine.get_quests_by_state("active"):
				before[String(q["quest_id"])] = true
			density.step_day()
			guard += 1
			for qid: String in before:
				var q2: Dictionary = density.beat_engine.get_quest(qid)
				var st := String(q2.get("state", "active"))
				if st != "active":
					close_own(q2, st)
		if int(density.current_tick) + TICKS_PER_DAY <= now:
			density.current_tick = now          # a long jump (travel): the M5 clock rejoins the Chronicle's
	errand_book().refresh()
	for kind: String in ["newly_moot", "newly_resolved", "newly_failed"]:
		for qid_v: Variant in q_sync.get(kind, []):
			var q: Dictionary = session.quest_director.get_quest(String(qid_v))
			if not q.is_empty():
				_proclaim(q, String(q.get("state", kind.trim_prefix("newly_"))), "chronicle")
	# Whoever ran QuestDirector.sync (sync_all, or ws4's clock jobs that pass no summary): a quest seen open before and
	# closed now is proclaimed too.
	var still: Dictionary = {}
	for q: Dictionary in session.quest_director.get_all_quests():
		var qid := String(q.get("quest_id", ""))
		var st := String(q.get("state", "active"))
		if st == "active":
			still[qid] = true
		elif _open_seen.has(qid):
			_proclaim(q, st, "chronicle")
	_open_seen = still


## Cloud MQ (SPEC_LEDGER G131): an errand he took and left has closed without him: somebody of the town comes and says who
## saw to it and what came of it (TownMatters' runner, within its days).
func _left(slot: int, q: Dictionary, entry: Dictionary, state: String, said: String) -> void:
	if int(q.get("resolved_by_slot", -1)) == slot or not (state in ["moot", "failed"]) or String(entry.get("status", "")) == "completed":
		return
	var t := TownMatters.of(session)
	if t == null:
		return
	var words: Dictionary = TownMatters.data().get("left", {})
	var what := ""
	var id := int(q.get("close_event", 0))
	if id != 0:
		for ev: Dictionary in session.chronicle.call(&"events_since", id - 1, 0.0, false):
			if int(ev.get("id", 0)) == id:
				what = PeopleTies.news_words(String(ev.get("text", "")))
			break
	if what == "":
		what = String(q.get("moot_cause", q.get("close_cause", "")))
		if what.contains("]"):
			what = what.get_slice("]", 1).strip_edges()       # "Y2 M07 - [Caravan] A missing caravan reaches ..."
		elif what.contains("rganically") or what.contains("player"):
			what = ""                                            # the log's own words, nobody's in the town
	what = what.trim_suffix(".")
	var args := {"title": String((q.get("surfaces", {}) as Dictionary).get("title", "")), "event": (what.left(1).to_upper() + what.substr(1) + ". ") if what != "" else "", "said": said if state == "moot" else ""}      # the giver's thanks are not for him who let it run out
	t.add_word(slot, String(words.get("title", "")).format(args), String(words.get(state, "")).format(args).replace(". \"", ".\""))


## A quest of the M5 engine closed: the journals that hold it say so too, and the board (`slot`: who ended it, -1 the world).
func close_own(q: Dictionary, state: String, line := "", slot := -1) -> void:
	var s: Dictionary = q.get("surfaces", {})
	session.quest_log.record_transition_for_subscribers(String(q["quest_id"]), state, int(session.chronicle.call(&"get_tick")), String(q.get("moot_cause", "")),
		line if line != "" else String(s.get("giver_thanks" if state == "resolved" else "giver_moot", "")), [], slot >= 0, slot, "", false, String(s.get("giver_moot", "")))
	_proclaim(q, state, "m5")


func _proclaim(q: Dictionary, state: String, source: String) -> void:
	var qid := String(q.get("quest_id", ""))
	if qid == "" or _seen_closed.has(qid):
		return
	_seen_closed[qid] = true
	var s: Dictionary = q.get("surfaces", {})
	var title := String(s.get("title", "A matter of the valley"))
	var where := String(q.get("settlement_name", session.settlement_name(int(q.get("settlement_id", 0))) if session != null else ""))
	var cause := String(q.get("moot_cause", "")) if state == "moot" else String(q.get("close_cause", ""))
	var said := String(s.get("giver_moot", "")) if state == "moot" else String(s.get("giver_thanks", ""))
	var text := ""
	match state:
		"moot":
			text = "Let it be known in %s: \"%s\" is answered, and by other hands than yours. %s" % [where, title, said if said != "" else cause]
		"resolved", "completed":
			text = "Let it be known in %s: \"%s\" is answered. %s" % [where, title, said if said != "" else cause]
		_:
			text = "Let it be known in %s: the time for \"%s\" has run out." % [where, title]
	var tick := int(q.get("closed_tick", -1))
	if tick < 0:
		tick = int(session.chronicle.call(&"get_tick")) if session != null else 0
	var p := {"quest_id": qid, "kind": state, "source": source, "title": title, "text": text.strip_edges(), "tick": tick,
		"date": _ChronicleFormat.format_calendar_tick(tick),
		"settlement_id": int(q.get("settlement_id", 0))}
	proclamations.push_front(p)
	if proclamations.size() > MAX_PROCLAMATIONS:
		proclamations.resize(MAX_PROCLAMATIONS)
	if session != null and source == "chronicle":
		for slot: int in session.quest_log.slot_ids():
			var ent: Dictionary = session.quest_log.get_entry(slot, qid)
			if not ent.is_empty():
				_left(slot, q, ent, state, said)
				_pin(slot, ("Settled: %s" % title) if state != "failed" else ("Too late: %s" % title), int(q.get("settlement_id", 0)))
	elif session != null and density != null:
		for slot: int in density.slot_ids():
			var acc: Dictionary = (density.get_slot_state(slot).get("accepted_quests", {}) as Dictionary)
			if acc.has(qid):
				_pin(slot, ("Settled: %s" % title), int(q.get("settlement_id", 0)))


## The visible clock of a quest, in words: "4 days left; the trouble is coming to the boil".
static func clock_text(q: Dictionary) -> String:
	var c: Dictionary = q.get("clock", {})
	var state := String(q.get("state", "active"))
	if state != "active":
		return {"moot": "settled by others", "resolved": "settled", "failed": "too late"}.get(state, state)
	var days := int(c.get("days_remaining", 0))
	var stage := String(c.get("stage", "simmer"))
	var stage_words := {"simmer": "it simmers", "boil": "it is coming to the boil", "crisis": "it is at crisis",
		"due": "it falls due", "strike": "it has struck"}
	var left := "less than a day left" if days <= 0 else ("1 day left" if days == 1 else "%d days left" % days)
	return "%s; %s" % [left, String(stage_words.get(stage, stage))]


## The country is closed (ValleyRoadTravel.roads_shut; the valley says so): no way leads to another town.
var roads_shut := false


## Can the work of `q` be done from the town `sid`? Here: when an act of the player ends it (BoardEnds.ends). Elsewhere, with
## the roads shut, only a want of grain: the carters take that (ValleyCarters; QA AUDIT_PLAYTEST_2, fifth round). The beat
## engine's own quests are ended only here.
func doable(q: Dictionary, sid: int) -> bool:
	if int(q.get("settlement_id", 0)) in [0, sid]:
		return ends_book().ends(q)
	return not BoardEnds.is_m5(q) and (not roads_shut or wants_grain(q))


func ends_book() -> BoardEnds:
	if _ends == null:
		_ends = BoardEnds.new(self)
	return _ends


static func wants_grain(q: Dictionary) -> bool:
	return String(q.get("situation_kind", "")) == "shortage" and String(q.get("good_theme_id", "")) == "grain"


## The towns whose posted want of grain is open and not the slot's own: [{settlement_id, name, measures}].
func far_wants() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if session == null:
		return out
	for q: Dictionary in session.quest_director.get_quests_by_state("active"):
		var sid := int(q.get("settlement_id", 0))
		if sid == int(session.active_settlement_id) or not wants_grain(q) or out.any(func(o: Dictionary) -> bool: return int(o["settlement_id"]) == sid):
			continue
		var sh := ValleyDeedConsequences.shortage(session, sid)
		if bool(sh.get("open", false)):
			out.append({"settlement_id": sid, "name": String(q.get("settlement_name", "")), "measures": int(sh["measures"])})
	return out


## What the notice board shows `slot`'s player: open work first (most urgent first), then the proclamations.
## Each notice: {quest_id, source ("chronicle" | "m5"), title, offer, objective, clock, days_remaining, stage,
## settlement_id, accepted}.
func notices(slot: int, settlement_id: int = 0) -> Array:
	var out: Array = []
	if session == null:
		return out
	var sid := settlement_id if settlement_id != 0 else int(session.active_settlement_id)
	for q: Dictionary in session.quest_director.get_quests_by_state("active"):
		var taken: bool = not session.quest_log.get_entry(slot, String(q.quest_id)).is_empty()
		if taken or doable(q, sid):
			out.append(_with_way(_notice(q, "chronicle", taken, sid), slot, q))
	if density != null:
		var acc: Dictionary = (density.get_slot_state(slot).get("accepted_quests", {}) as Dictionary) if _density_joined.has(slot) else {}
		for q: Dictionary in density.beat_engine.get_quests_by_state("active"):
			if acc.has(String(q.quest_id)) or doable(q, sid):
				out.append(_with_way(_notice(q, "m5", acc.has(String(q.quest_id)), sid), slot, q))
	for q3: Dictionary in errand_book().open_for(slot, out.size()):
		var n3 := _notice(q3, "errand", bool(q3.accepted), sid)
		n3["ready"] = bool(q3.ready)
		out.append(n3)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a.local) != bool(b.local):
			return bool(a.local)
		if int(a.days_remaining) != int(b.days_remaining):
			return int(a.days_remaining) < int(b.days_remaining)
		return String(a.quest_id) < String(b.quest_id))
	return out


## Does a notice that hangs here now tell of a shortage or a famine?
func shows_hunger() -> bool:
	var sid := int(session.active_settlement_id) if session != null else 0
	var open: Array = session.quest_director.get_quests_by_state("active") if session != null and session.get(&"quest_director") != null else []
	if density != null:
		open = open + density.beat_engine.get_quests_by_state("active")
	return open.any(func(q: Dictionary) -> bool: return String(q.get("situation_kind", "")) in ["shortage", "famine"] and doable(q, sid))


func _notice(q: Dictionary, source: String, accepted: bool, sid: int) -> Dictionary:
	var s: Dictionary = q.get("surfaces", {})
	var c: Dictionary = q.get("clock", {})
	var offer := String(s.get("notice", s.get("giver_offer", "")))
	if wants_grain(q) and int(q.get("settlement_id", 0)) != sid:
		offer = (offer + " " + ValleyCarters.way_words(roads_shut)).strip_edges()       # nobody stands before a closed road
	return {"quest_id": String(q.get("quest_id", "")), "source": source, "title": String(s.get("title", "Work posted")),
		"offer": offer, "objective": String(s.get("objective", "")),
		"clock": clock_text(q), "days_remaining": int(c.get("days_remaining", 0)), "stage": String(c.get("stage", "simmer")),
		"settlement_id": int(q.get("settlement_id", 0)), "settlement_name": String(q.get("settlement_name", "")),
		"local": int(q.get("settlement_id", 0)) == sid, "accepted": accepted}


## The notice says how it is done, in the words of BoardEnds.way.
func _with_way(n: Dictionary, slot: int, q: Dictionary) -> Dictionary:
	var w := ends_book().way(slot, q, bool(n["local"]))
	if w != "" and not String(n["offer"]).contains(w):
		n["offer"] = (String(n["offer"]) + " " + w).strip_edges()
	if w != "":
		n["objective"] = w
	n["way"] = w
	return n


func errand_book() -> ValleyErrands:
	if errands == null:
		errands = ValleyErrands.new(session)
	return errands


## Accepts a posted quest for `slot` from the notice board. Returns {ok, quest_id, source, error?}.
func accept(slot: int, quest_id: String) -> Dictionary:
	if session == null:
		return {"ok": false, "error": "no session"}
	if ValleyErrands.is_errand_quest(quest_id):
		var r3 := errand_book().accept(slot, quest_id.trim_prefix(ValleyErrands.ERRAND_PREFIX))
		if bool(r3.get("ok", false)):
			var row := errand_book().row(quest_id.trim_prefix(ValleyErrands.ERRAND_PREFIX))
			_pin(slot, String(row.get("title", quest_id)), int(errand_book().quest_of(row).get("settlement_id", 0)))
		r3["source"] = "errand"
		return r3
	if quest_id.begins_with("q_") and not session.quest_director.get_quest(quest_id).is_empty():
		var res: Dictionary = session.accept_quest_via_bus(slot, quest_id)
		if bool(res.get("ok", false)):
			var q: Dictionary = session.quest_director.get_quest(quest_id)
			_pin(slot, "%s (%s)" % [String((q.get("surfaces", {}) as Dictionary).get("title", quest_id)), clock_text(q)], int(q.get("settlement_id", 0)), int(q.get("giver_id", 0)))
			ends_book().begin(slot, q)
		res["source"] = "chronicle"
		return res
	_ensure_density_slot(slot)
	if density != null and not density.beat_engine.get_quest(quest_id).is_empty():
		var r2: Dictionary = density.accept_quest(slot, quest_id)
		if bool(r2.get("ok", false)):
			var q2: Dictionary = density.beat_engine.get_quest(quest_id)
			# The journal is the player's quest log: an M5 quest is written there as well, with its clock.
			session.quest_log.accept_quest(slot, q2, int(session.chronicle.call(&"get_tick")))
			_pin(slot, "%s (%s)" % [String((q2.get("surfaces", {}) as Dictionary).get("title", quest_id)), clock_text(q2)], int(q2.get("settlement_id", 0)), int(q2.get("giver_id", 0)))
			ends_book().begin(slot, q2)
		r2["source"] = "m5"
		return r2
	return {"ok": false, "error": "no such notice", "quest_id": quest_id}


## Hands an accepted errand in at the board (its goal in the player's pack): the reward is paid and the journal
## entry closes. Returns ValleyErrands.turn_in's result plus `source`.
func turn_in(slot: int, quest_id: String) -> Dictionary:
	if session == null:
		return {"ok": false, "error": "no session"}
	var r := errand_book().turn_in(slot, quest_id.trim_prefix(ValleyErrands.ERRAND_PREFIX))
	r["source"] = "errand"
	return r


## The dialogue `request.hook` path (WS3): accept the work `giver_id` / `giver_name` is asking help with (see
## `hook_quest`), at `settlement_id`. One line for the dialogue lane:
##     session.quest_board.accept_from_hook(slot, giver_person_id, giver_name)
## Returns accept()'s result plus the notice's {title, clock}.
func accept_from_hook(slot: int, giver_id: int, giver_name: String = "", settlement_id: int = 0) -> Dictionary:
	if session == null:
		return {"ok": false, "error": "no session"}
	var n := hook_quest(slot, giver_id, giver_name, settlement_id)
	if n.is_empty():
		return {"ok": false, "error": "%s has nothing to ask of you" % (giver_name if giver_name != "" else "nobody here")}
	var res := accept(slot, String(n.quest_id))
	res["title"] = String(n.title)
	res["clock"] = String(n.clock)
	return res


## WS3: the work a giver asks `slot`'s player to take on, as a notice row (see `notices`), {} when none: the first
## open quest that names them as its giver (Chronicle id or name), else the first notice on the board the player has
## not taken (local work first, then the nearest clock). A talk shows this and `accept_from_hook` takes the same one.
## PersonStore ids are not Chronicle ids (the two counters can meet), so a resident is matched by name.
func hook_quest(slot: int, giver_id: int, giver_name: String = "", settlement_id: int = 0) -> Dictionary:
	if session == null:
		return {}
	var rows := notices(slot, settlement_id)
	var mine := {}
	for q: Dictionary in session.quest_director.get_quests_by_state("active"):
		var gid := int(q.get("giver_id", q.get("giver", 0)))
		var gname := String(q.get("giver_name", ""))
		if (giver_id != 0 and gid == giver_id) or (giver_name != "" and gname == giver_name):
			mine[String(q.quest_id)] = true
	for n: Dictionary in rows:
		if mine.has(String(n.quest_id)) and not bool(n.accepted):
			return n
	for n: Dictionary in rows:
		if not bool(n.accepted):
			return n
	return {}


## The player's journal rows for the board's quests (PlayerQuestLog entries).
func journal(slot: int, status := "") -> Array:
	if session == null:
		return []
	return session.quest_log.get_entries(slot, status)


func _pin(slot: int, label: String, settlement_id: int, person_id := 0) -> void:
	if session == null or not session.surfaces.has_player(slot):
		return
	if SettlementReasons.pin(session, slot, label, settlement_id, person_id):   # B1: an outlying settlement's real place (region on)
		return
	var h: Dictionary = session.valley_map.hamlet_by_settlement(settlement_id if settlement_id != 0 else int(session.active_settlement_id))
	session.surfaces.submit(slot, &"add_map_pin", {pos = Vector2i(int(h.get("index", 0)), 100 + proclamations.size()),
		label = label, confidence = 100})
	session.surfaces.flush()
