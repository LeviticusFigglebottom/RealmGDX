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

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _DensityDirector = preload("res://quests/density_director.gd")
const _JourneyKnobs := preload("res://core/journey_knobs.gd")

const TICKS_PER_DAY := 1440
const MAX_PROCLAMATIONS := 12
const STORY_PREFIX := "story:"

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
## The town's own work as it was drawn, {day, rows} (ValleyErrands.refresh). Saved with the board.
var town_work: Dictionary = {}
var asked_state: Dictionary = {}           # "slot:errand id" -> what became of a resident's errand (ValleyErrands.asked_state)


func _init(p_session: Object = null) -> void:
	var zzt := Time.get_ticks_usec()
	session = p_session


## Wires the M5 director to the live Chronicle (settlements, notables, stress) at the current tick.
func ensure_density() -> Object:
	var zzt := Time.get_ticks_usec()
	if density != null or session == null or session.get(&"chronicle") == null:
		return density
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd ensure_density:50")
	density = _DensityDirector.new(null, maxi(1, int(session.get(&"world_seed"))))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd ensure_density:51")
	density.real_wishes_only = true         # spec G047: a thwarted wish here is a named townsman's (ValleyMatters), never drawn
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd ensure_density:52")
	_JourneyKnobs.apply_director(density, _JourneyKnobs.overrides_of(session))   # the journey's quest knobs (c-config)
	# The town he lives in is always one of the director's, and it thinks up only what somebody there can be met about (cloud MQ).
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd ensure_density:54")
	var home := AwayTown.home_of(session)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd ensure_density:55")
	density.sync_valley_from_chronicle(session.chronicle, 5, home)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd ensure_density:56")
	if not PleaBook.planted_nobody:
		density.kinds_allowed = PleaBook.thought_up()
		density.spawn_only_at = home
		if density.opening_hook and density.density_knob > 0.0:
			density.try_spawn_situation("", home)  # somebody at home wants something on the first evening too
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd ensure_density:61")
	density.kind_lean = TownWorld.board_lean(TownWorld.of_session(session))   # cloud PR: this world's own troubles
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd ensure_density:62")
	if session.get(&"notice_feed") != null:
		density.attach_notice_feed(session.notice_feed)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd ensure_density:64")
	return density


func _ensure_density_slot(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	ensure_density()
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _ensure_density_slot:69")
	if density == null or _density_joined.has(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _ensure_density_slot:71")
	var sid := int(session.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _ensure_density_slot:72")
	var res: Dictionary = density.join_player(slot, sid, "")
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _ensure_density_slot:73")
	if not bool(res.get("ok", false)):
		var ids: Array = density._sorted_settlement_ids()
		if not ids.is_empty():
			density.join_player(slot, int(ids[0]), "")
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _ensure_density_slot:77")
	_density_joined[slot] = true


## Called from ValleySession.sync_all with QuestDirector.sync's summary: steps the M5 director one day per Chronicle
## day passed, and posts proclamations for quests that closed.
func on_sync(q_sync: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null or session.get(&"chronicle") == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd on_sync:85")
	var now := int(session.chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd on_sync:86")
	if density != null and int(density.current_tick) > now + TICKS_PER_DAY:
		density = null                          # the Chronicle went back (a save was loaded)
		_density_joined.clear()
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd on_sync:89")
	ensure_density()
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd on_sync:90")
	if density != null and not PleaBook.planted_nobody and not density._settlements.has(AwayTown.home_of(session)):
		density.sync_valley_from_chronicle(session.chronicle, 5, AwayTown.home_of(session))   # a save from before the home was among them
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd on_sync:92")
	if density != null:
		density.kind_lean = TownWorld.board_lean(TownWorld.of_session(session))
		density.keeper = EnteringLog.of(session).holds     # cloud Y: a town's real trouble is not this clock's to settle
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
					_journal_closes(q2, st)
					_proclaim(q2, st, "m5")
		if int(density.current_tick) + TICKS_PER_DAY <= now:
			density.current_tick = now          # a long jump (travel): the M5 clock rejoins the Chronicle's
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd on_sync:112")
	errand_book().refresh()
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd on_sync:113")
	for kind: String in ["newly_moot", "newly_resolved", "newly_failed"]:
		for qid_v: Variant in q_sync.get(kind, []):
			var q: Dictionary = session.quest_director.get_quest(String(qid_v))
			if not q.is_empty():
				_proclaim(q, String(q.get("state", kind.trim_prefix("newly_"))), "chronicle")
	# Whoever ran QuestDirector.sync (sync_all, or ws4's clock jobs that pass no summary): a quest seen open before and
	# closed now is proclaimed too.
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd on_sync:120")
	var still: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd on_sync:121")
	for q: Dictionary in session.quest_director.get_all_quests():
		var qid := String(q.get("quest_id", ""))
		var st := String(q.get("state", "active"))
		if st == "active":
			still[qid] = true
		elif _open_seen.has(qid):
			_proclaim(q, st, "chronicle")
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd on_sync:128")
	_open_seen = still


## The journal of whoever took a quest of the density director's closes with it, as a Chronicle quest's does by QuestDirector.sync.
func _journal_closes(q: Dictionary, state: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Dictionary = q.get("surfaces", {})
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _journal_closes:134")
	var line := String(s.get("giver_moot", "")) if state == "moot" else String(q.get("moot_cause", ""))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _journal_closes:135")
	session.quest_log.record_transition_for_subscribers(String(q["quest_id"]), state, int(session.chronicle.call(&"get_tick")),
		String(q.get("moot_cause", "")) if state == "moot" else ScreenWords.w("valley.quest_board.nobody_came_in_time"), line, [], false)


## `slot` ended quest `qid` by a way of his own (ValleyPleas): it is proclaimed in the words of what he did.
func answered(qid: String, title: String, settlement_id: int, words: String) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null or _seen_closed.has(qid):
		return
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd answered:143")
	_seen_closed[qid] = true
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd answered:144")
	var tick := int(session.chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd answered:145")
	proclamations.push_front({"quest_id": qid, "kind": "resolved", "source": "pleas", "title": title, "tick": tick, "settlement_id": settlement_id,
		"date": _ChronicleFormat.format_calendar_tick(tick), "text": PleaBook.word("answered", {"place": session.settlement_name(settlement_id), "title": title, "text": words})})
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd answered:147")
	if proclamations.size() > MAX_PROCLAMATIONS:
		proclamations.resize(MAX_PROCLAMATIONS)


func _proclaim(q: Dictionary, state: String, source: String) -> void:
	var zzt := Time.get_ticks_usec()
	var qid := String(q.get("quest_id", ""))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:153")
	if qid == "" or _seen_closed.has(qid):
		return
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:155")
	_seen_closed[qid] = true
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:156")
	var s: Dictionary = q.get("surfaces", {})
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:157")
	var title := String(s.get("title", ScreenWords.w("valley.quest_board.a_matter_of_the_valley")))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:158")
	var where := String(q.get("settlement_name", session.settlement_name(int(q.get("settlement_id", 0))) if session != null else ""))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:159")
	var cause := String(q.get("moot_cause", "")) if state == "moot" else String(q.get("close_cause", ""))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:160")
	var said := String(s.get("giver_moot", "")) if state == "moot" else String(s.get("giver_thanks", ""))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:161")
	var text := ""
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:162")
	match state:
		"moot":
			text = ScreenWords.w("valley.quest_board.let_it_be_known_in_is_answered", {"where": where, "title": title, "said": said if said != "" else cause})
		"resolved", "completed":
			text = ScreenWords.w("valley.quest_board.let_it_be_known_in_is_answered_2", {"where": where, "title": title, "said": said if said != "" else cause})
		_:
			text = ScreenWords.w("valley.quest_board.let_it_be_known_in_the_time_for", {"where": where, "title": title})
			if String(q.get("situation_kind", "")) == "shortage" and session != null and session.deeds != null:      # its notice comes down at midnight, bread or no bread: the market is asked
				text += " " + ScreenWords.w("valley.quest_board.bread_is_as_short_as_it_was" if session.deeds.bread_short(int(q.get("settlement_id", 0))) else "valley.quest_board.there_is_grain_to_be_had_at_the")
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:171")
	var tick := int(q.get("closed_tick", -1))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:172")
	if tick < 0:
		tick = int(session.chronicle.call(&"get_tick")) if session != null else 0
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:174")
	var p := {"quest_id": qid, "kind": state, "source": source, "title": title, "text": text.strip_edges(), "tick": tick,
		"date": _ChronicleFormat.format_calendar_tick(tick),
		"settlement_id": int(q.get("settlement_id", 0))}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:177")
	proclamations.push_front(p)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:178")
	if proclamations.size() > MAX_PROCLAMATIONS:
		proclamations.resize(MAX_PROCLAMATIONS)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _proclaim:180")
	if session != null and source == "chronicle":
		for slot: int in session.quest_log.slot_ids():
			var ent: Dictionary = session.quest_log.get_entry(slot, qid)
			if not ent.is_empty():
				_pin(slot, (ScreenWords.w("valley.quest_board.settled", {"title": title})) if state != "failed" else (ScreenWords.w("valley.quest_board.too_late", {"title": title})), int(q.get("settlement_id", 0)))
	elif session != null and density != null:
		for slot: int in density.slot_ids():
			var acc: Dictionary = (density.get_slot_state(slot).get("accepted_quests", {}) as Dictionary)
			if acc.has(qid):
				_pin(slot, (ScreenWords.w("valley.quest_board.settled", {"title": title})), int(q.get("settlement_id", 0)))


## The visible clock of a quest, as people say it: "4 days left, and it grows worse". Never the board's own names for a stage (PR's
## third blind reading: "it simmers", "hidden" were read as clockwork).
static func clock_text(q: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = q.get("clock", {})
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:196")
	var state := String(q.get("state", "active"))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:197")
	if state != "active":
		return {"moot": ScreenWords.w("valley.quest_board.settled_by_others"), "resolved": "settled", "failed": ScreenWords.w("valley.quest_board.too_late_2")}.get(state, state)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:199")
	var days := int(c.get("days_remaining", 0))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:200")
	var stage := String(c.get("stage", "simmer"))
	# A recurring threat (raids) that has struck starts a new term: say so, or the days seem to run backwards (QA WORLDS_1).
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:202")
	var struck := int(c.get("strikes", 0))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:203")
	if struck > 0 and stage != "strike":
		var times := ScreenWords.w("valley.quest_board.once") if struck == 1 else (ScreenWords.w("valley.quest_board.twice") if struck == 2 else ScreenWords.w("valley.quest_board.so_many_times", {"n": struck}))
		var term := ScreenWords.w("valley.quest_board.less_than_a_day") if days <= 0 else (ScreenWords.w("valley.quest_board.one_day") if days == 1 else ScreenWords.w("valley.quest_board.so_many_days", {"n": days}))
		return ScreenWords.w("valley.quest_board.it_has_struck_before", {"times": times, "term": term})
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:207")
	if stage == "strike":
		return ScreenWords.w("valley.quest_board.it_has_struck")
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:209")
	if stage == "due":
		return ScreenWords.w("valley.quest_board.it_falls_due")
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:211")
	var left := ScreenWords.w("valley.quest_board.less_than_a_day_left") if days <= 0 else (ScreenWords.w("valley.quest_board.n_1_day_left") if days == 1 else ScreenWords.w("valley.quest_board.days_left", {"days": days}))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:212")
	match stage:
		"boil":
			return left + ScreenWords.w("valley.quest_board.it_is_coming_to_the_boil")
		"crisis":
			return left + ScreenWords.w("valley.quest_board.it_is_at_crisis")
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd clock_text:217")
	return left


## The country is closed (ValleyRoadTravel.roads_shut; the valley says so): no way leads to another town.
var roads_shut := false


## Can the work of `q` be done from the town `sid`? A want of grain: at the granary here, elsewhere by the carters (ValleyCarters).
## Anything else only where somebody stands he can do the deed with, which is at home (PleaBook.offered). What nobody can end from
## here is not on the board (QA AUDIT_PLAYTEST_2, fifth round).
func doable(q: Dictionary, sid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if PleaBook.planted_nobody:
		return true
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd doable:230")
	if String(q.get("situation_kind", "")) == "shortage":
		return q.has("subject_ids") and (int(q.get("settlement_id", 0)) == sid or wants_grain(q))      # the density director's own has no stores behind it
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd doable:232")
	if String(q.get("situation_kind", "")) == "caravan_missing" and q.has("subject_ids") and ValleyPleas._cart_of(session, q) == 0:
		return false                                     # robbed to the last wheel: the Chronicle has no deed that brings it in
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd doable:234")
	return PleaBook.offered(q, 0 if AwayTown.is_away(session) else AwayTown.home_of(session))


## Does `q` hang there for whoever has the journal entry `e` ({}: he has not taken it)? One whose part in it is done sees it no
## more; the matter itself may go on without him.
func _to_end(e: Dictionary, q: Dictionary, sid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return doable(q, sid) if e.is_empty() or PleaBook.planted_nobody else String(e.get("status", "")) == "active"


static func wants_grain(q: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(q.get("situation_kind", "")) == "shortage" and String(q.get("good_theme_id", "")) == "grain"


## The towns whose posted want of grain is open and not the slot's own: [{settlement_id, name, measures}].
func far_wants() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd far_wants:250")
	if session == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd far_wants:252")
	for q: Dictionary in session.quest_director.get_quests_by_state("active"):
		var sid := int(q.get("settlement_id", 0))
		if sid == int(session.active_settlement_id) or not wants_grain(q) or out.any(func(o: Dictionary) -> bool: return int(o["settlement_id"]) == sid):
			continue
		var sh := ValleyDeedConsequences.shortage(session, sid)
		if bool(sh.get("open", false)):
			out.append({"settlement_id": sid, "name": String(q.get("settlement_name", "")), "measures": int(sh["measures"])})
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd far_wants:259")
	return out


## What the notice board shows `slot`'s player: open work first (most urgent first), then the proclamations.
## Each notice: {quest_id, source ("chronicle" | "m5"), title, offer, objective, clock, days_remaining, stage,
## settlement_id, accepted}.
func notices(slot: int, settlement_id: int = 0) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:267")
	if session == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:269")
	var sid := settlement_id if settlement_id != 0 else int(session.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:270")
	for q: Dictionary in session.quest_director.get_quests_by_state("active"):
		var e: Dictionary = session.quest_log.get_entry(slot, String(q.quest_id))
		if _to_end(e, q, sid):
			out.append(_with_way(_notice(q, "chronicle", not e.is_empty(), sid), slot, q))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:274")
	if density != null:
		var acc: Dictionary = (density.get_slot_state(slot).get("accepted_quests", {}) as Dictionary) if _density_joined.has(slot) else {}
		for q: Dictionary in density.beat_engine.get_quests_by_state("active"):
			if _to_end(session.quest_log.get_entry(slot, String(q.quest_id)), q, sid):
				out.append(_with_way(_notice(q, "m5", acc.has(String(q.quest_id)), sid), slot, q))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:279")
	for q3: Dictionary in errand_book().open_for(slot, out.size()):
		var n3 := _notice(q3, "errand", bool(q3.accepted), sid)
		n3["ready"] = bool(q3.ready)
		out.append(n3)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:283")
	var st := StoryEngine.of(session)                    # cloud PR: a matter of the town itself (StoryEngine.board), above the realm's work
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:284")
	for m: Dictionary in st.board(slot) if st != null and not AwayTown.is_away(session) else []:
		out.append({"quest_id": STORY_PREFIX + String(m.line), "source": "story", "title": String(m.title), "offer": String(m.offer), "objective": String(m.objective),
			"clock": StoryEngine.word("board_clock.%s" % ("one" if int(m.days) == 1 else ("many" if int(m.days) > 1 else "none")), {"days": int(m.days)}), "days_remaining": int(m.days),
			"stage": "simmer", "settlement_id": sid, "settlement_name": session.settlement_name(sid), "local": true, "accepted": bool(m.taken)})
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:288")
	if not AwayTown.is_away(session):                    # cloud PR: work below, and the levy's notice, as this world's rules bring them
		out.append_array(WaysDown.notices(session, slot))
		out.append_array(AnySword.notices(session, slot))
	# The card shows five: an errand that can be handed in comes first, one still being done last.
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:292")
	var turn := func(n: Dictionary) -> int: return 1 if String(n.source) != "errand" or not bool(n.accepted) else (0 if bool(n.ready) else 2)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:293")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if turn.call(a) != turn.call(b):
			return int(turn.call(a)) < int(turn.call(b))
		if bool(a.local) != bool(b.local):
			return bool(a.local)
		if int(a.days_remaining) != int(b.days_remaining):
			return int(a.days_remaining) < int(b.days_remaining)
		return String(a.quest_id) < String(b.quest_id))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:301")
	if sid == AwayTown.home_of(session):                 # cloud MQ: a word from the villages, right below the first (the card shows five)
		var i := mini(1, out.size())
		for row: Dictionary in ValleyHamlets.notices(session, slot).slice(0, 2):
			out.insert(i, row)
			i += 1
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd notices:306")
	return out


## Does a notice that hangs here now tell of a shortage or a famine?
func shows_hunger() -> bool:
	var zzt := Time.get_ticks_usec()
	var sid := int(session.active_settlement_id) if session != null else 0
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd shows_hunger:312")
	var open: Array = session.quest_director.get_quests_by_state("active") if session != null and session.get(&"quest_director") != null else []
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd shows_hunger:313")
	if density != null:
		open = open + density.beat_engine.get_quests_by_state("active")
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd shows_hunger:315")
	return open.any(func(q: Dictionary) -> bool: return String(q.get("situation_kind", "")) in ["shortage", "famine"] and doable(q, sid))


func _notice(q: Dictionary, source: String, accepted: bool, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Dictionary = q.get("surfaces", {})
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _notice:320")
	var c: Dictionary = q.get("clock", {})
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _notice:321")
	var offer := String(s.get("notice", s.get("giver_offer", "")))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _notice:322")
	return {"quest_id": String(q.get("quest_id", "")), "source": source, "title": String(s.get("title", ScreenWords.w("valley.quest_board.work_posted"))),
		"offer": offer, "objective": String(s.get("objective", "")),
		"clock": clock_text(q), "days_remaining": int(c.get("days_remaining", 0)), "stage": String(c.get("stage", "simmer")),
		"settlement_id": int(q.get("settlement_id", 0)), "settlement_name": String(q.get("settlement_name", "")),
		"local": int(q.get("settlement_id", 0)) == sid, "accepted": accepted}


## The notice says how it is done: the granary, the carters, or whom to see and where (ValleyPleas has them stand there).
func _with_way(n: Dictionary, slot: int, q: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := ""
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _with_way:332")
	if String(q.get("situation_kind", "")) == "shortage":
		w = PleaBook.word("grain_here") if bool(n["local"]) else ValleyCarters.way_words(roads_shut)
	elif not PleaBook.planted_nobody:
		w = PleaBook.of(session).whom_to_see(slot, String(n["quest_id"]))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _with_way:336")
	if w != "":
		n["offer"] = (String(n["offer"]) + " " + w).strip_edges()
		n["way_words"] = w
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _with_way:339")
	return n


func errand_book() -> ValleyErrands:
	var zzt := Time.get_ticks_usec()
	if errands == null:
		errands = ValleyErrands.new(session)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd errand_book:345")
	return errands


## Accepts a posted quest for `slot` from the notice board. Returns {ok, quest_id, source, error?}.
func accept(slot: int, quest_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {"ok": false, "error": "no session"}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept:352")
	if ValleyErrands.is_errand_quest(quest_id):
		var r3 := errand_book().accept(slot, quest_id.trim_prefix(ValleyErrands.ERRAND_PREFIX))
		if bool(r3.get("ok", false)):
			var row := errand_book().row(quest_id.trim_prefix(ValleyErrands.ERRAND_PREFIX))
			_pin(slot, String(row.get("title", quest_id)), int(errand_book().quest_of(row).get("settlement_id", 0)))
		r3["source"] = "errand"
		return r3
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept:359")
	if quest_id.begins_with(STORY_PREFIX):               # the one who posted it tells the rest: the journal and the map say where
		return {"ok": StoryEngine.of(session).take_up(slot, quest_id.trim_prefix(STORY_PREFIX)), "quest_id": quest_id, "source": "story"}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept:361")
	if quest_id.begins_with(HamletBook.QUEST):           # cloud MQ: a village's own notice, met there
		return ValleyHamlets.accept(session, slot, quest_id)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept:363")
	if quest_id.begins_with(WaysDown.PREFIX):            # cloud PR: the journal says whom to hear out
		var heard := WaysDown.hear(session, slot, quest_id.trim_prefix(WaysDown.PREFIX)) and WaysDown.write_journal(session, slot)
		return {"ok": heard, "quest_id": quest_id, "source": "below", "error": "" if heard else "no such notice"}  # l10n: ok (a log line)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept:366")
	if quest_id.begins_with(AnySword.PREFIX):
		return {"ok": AnySword.accept(session, slot, quest_id), "quest_id": quest_id, "source": "muster"}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept:368")
	if quest_id.begins_with("q_") and not session.quest_director.get_quest(quest_id).is_empty():
		var res: Dictionary = session.accept_quest_via_bus(slot, quest_id)
		if bool(res.get("ok", false)):
			var q: Dictionary = session.quest_director.get_quest(quest_id)
			_pin(slot, "%s (%s)" % [String((q.get("surfaces", {}) as Dictionary).get("title", quest_id)), clock_text(q)], int(q.get("settlement_id", 0)), int(q.get("giver_id", 0)))
			_grain_way(slot, q)
		res["source"] = "chronicle"
		return res
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept:376")
	_ensure_density_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept:377")
	if density != null and not density.beat_engine.get_quest(quest_id).is_empty():
		var r2: Dictionary = density.accept_quest(slot, quest_id)
		if bool(r2.get("ok", false)):
			var q2: Dictionary = density.beat_engine.get_quest(quest_id)
			# The journal is the player's quest log: an M5 quest is written there as well, with its clock.
			session.quest_log.accept_quest(slot, q2, int(session.chronicle.call(&"get_tick")))
			_pin(slot, "%s (%s)" % [String((q2.get("surfaces", {}) as Dictionary).get("title", quest_id)), clock_text(q2)], int(q2.get("settlement_id", 0)), int(q2.get("giver_id", 0)))
		r2["source"] = "m5"
		return r2
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept:386")
	return {"ok": false, "error": "no such notice", "quest_id": quest_id}


## A want of grain is nobody's plea: the journal says itself where the grain goes.
func _grain_way(slot: int, q: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if String(q.get("situation_kind", "")) == "shortage":
		var here := int(q.get("settlement_id", 0)) == int(session.active_settlement_id)
		session.quest_log.set_objective(slot, String(q["quest_id"]), PleaBook.word("grain_here") if here else ValleyCarters.way_words(roads_shut))


## The work `giver` (a cast key) alone gives and asks `slot` for now, as a notice row with their own words (`ask`), {} when
## none. It never stands in `notices`: only a talk with them has it (ValleyErrands, giver_work.json).
func own_work(slot: int, giver: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd own_work:401")
	var q := errand_book().offer_of(slot, giver)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd own_work:402")
	if q.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd own_work:404")
	var n := _notice(q, "errand", false, int(session.active_settlement_id))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd own_work:405")
	n["ask"] = n["offer"]
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd own_work:406")
	n["clock"] = ValleyErrands.giver_word("days").replace("{n}", str(int(n["days_remaining"])))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd own_work:407")
	return n


## Hands an accepted errand in at the board (its goal in the player's pack): the reward is paid and the journal
## entry closes. Returns ValleyErrands.turn_in's result plus `source`.
func turn_in(slot: int, quest_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {"ok": false, "error": "no session"}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd turn_in:415")
	var r := errand_book().turn_in(slot, quest_id.trim_prefix(ValleyErrands.ERRAND_PREFIX))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd turn_in:416")
	r["source"] = "errand"
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd turn_in:417")
	return r


## The dialogue `request.hook` path (WS3): accept the work `giver_id` / `giver_name` is asking help with (see
## `hook_quest`), at `settlement_id`. One line for the dialogue lane:
##     session.quest_board.accept_from_hook(slot, giver_person_id, giver_name)
## Returns accept()'s result plus the notice's {title, clock}.
func accept_from_hook(slot: int, giver_id: int, giver_name: String = "", settlement_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {"ok": false, "error": "no session"}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept_from_hook:427")
	var n := hook_quest(slot, giver_id, giver_name, settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept_from_hook:428")
	if n.is_empty():
		return {"ok": false, "error": "%s has nothing to ask of you" % (giver_name if giver_name != "" else ScreenWords.w("valley.quest_board.nobody_here"))}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept_from_hook:430")
	var res := accept(slot, String(n.quest_id))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept_from_hook:431")
	res["title"] = String(n.title)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept_from_hook:432")
	res["clock"] = String(n.clock)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd accept_from_hook:433")
	return res


## WS3: the work a giver asks `slot`'s player to take on, as a notice row (see `notices`), {} when none: the first
## open quest that names them as its giver (Chronicle id or name), else the first notice on the board the player has
## not taken (local work first, then the nearest clock). A talk shows this and `accept_from_hook` takes the same one.
## PersonStore ids are not Chronicle ids (the two counters can meet), so a resident is matched by name.
func hook_quest(slot: int, giver_id: int, giver_name: String = "", settlement_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd hook_quest:443")
	var rows := notices(slot, settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd hook_quest:444")
	var mine := {}
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd hook_quest:445")
	for q: Dictionary in session.quest_director.get_quests_by_state("active"):
		var gid := int(q.get("giver_id", q.get("giver", 0)))
		var gname := String(q.get("giver_name", ""))
		if (giver_id != 0 and gid == giver_id) or (giver_name != "" and gname == giver_name):
			mine[String(q.quest_id)] = true
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd hook_quest:450")
	for n: Dictionary in rows:
		if mine.has(String(n.quest_id)) and not bool(n.accepted):
			return n
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd hook_quest:453")
	for n: Dictionary in rows:
		if not bool(n.accepted):
			return n
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd hook_quest:456")
	return {}


## The player's journal rows for the board's quests (PlayerQuestLog entries).
func journal(slot: int, status := "") -> Array:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd journal:463")
	return session.quest_log.get_entries(slot, status)


func _pin(slot: int, label: String, settlement_id: int, person_id := 0) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null or not session.surfaces.has_player(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _pin:469")
	if SettlementReasons.pin(session, slot, label, settlement_id, person_id):   # B1: an outlying settlement's real place (region on)
		return
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _pin:471")
	var h: Dictionary = session.valley_map.hamlet_by_settlement(settlement_id if settlement_id != 0 else int(session.active_settlement_id))
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _pin:472")
	session.surfaces.submit(slot, &"add_map_pin", {pos = Vector2i(int(h.get("index", 0)), 100 + proclamations.size()),
		label = label, confidence = 100})
	zzt = LoadTrace.zz(zzt, "valley_quest_board.gd _pin:474")
	session.surfaces.flush()
