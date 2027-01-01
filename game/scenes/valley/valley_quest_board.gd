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
	session = p_session


## Wires the M5 director to the live Chronicle (settlements, notables, stress) at the current tick.
func ensure_density() -> Object:
	if density != null or session == null or session.get(&"chronicle") == null:
		return density
	density = _DensityDirector.new(null, maxi(1, int(session.get(&"world_seed"))))
	density.real_wishes_only = true         # spec G047: a thwarted wish here is a named townsman's (ValleyMatters), never drawn
	_JourneyKnobs.apply_director(density, _JourneyKnobs.overrides_of(session))   # the journey's quest knobs (c-config)
	# The town he lives in is always one of the director's, and it thinks up only what somebody there can be met about (cloud MQ).
	var home := AwayTown.home_of(session)
	density.sync_valley_from_chronicle(session.chronicle, 5, home)
	if not PleaBook.planted_nobody:
		density.kinds_allowed = PleaBook.thought_up()
		density.spawn_only_at = home
		if density.opening_hook and density.density_knob > 0.0:
			density.try_spawn_situation("", home)  # somebody at home wants something on the first evening too
	density.kind_lean = TownWorld.board_lean(TownWorld.of_session(session))   # cloud PR: this world's own troubles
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
	if density != null and not PleaBook.planted_nobody and not density._settlements.has(AwayTown.home_of(session)):
		density.sync_valley_from_chronicle(session.chronicle, 5, AwayTown.home_of(session))   # a save from before the home was among them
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
	WishPleas.tend(session)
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


## The journal of whoever took a quest of the density director's closes with it, as a Chronicle quest's does by QuestDirector.sync.
func _journal_closes(q: Dictionary, state: String) -> void:
	var s: Dictionary = q.get("surfaces", {})
	var line := String(s.get("giver_moot", "")) if state == "moot" else String(q.get("moot_cause", ""))
	session.quest_log.record_transition_for_subscribers(String(q["quest_id"]), state, int(session.chronicle.call(&"get_tick")),
		String(q.get("moot_cause", "")) if state == "moot" else ScreenWords.w("valley.quest_board.nobody_came_in_time"), line, [], false)


## `slot` ended quest `qid` by a way of his own (ValleyPleas): it is proclaimed in the words of what he did.
func answered(qid: String, title: String, settlement_id: int, words: String) -> void:
	if session == null or _seen_closed.has(qid):
		return
	_seen_closed[qid] = true
	var tick := int(session.chronicle.call(&"get_tick"))
	proclamations.push_front({"quest_id": qid, "kind": "resolved", "source": "pleas", "title": title, "tick": tick, "settlement_id": settlement_id,
		"date": _ChronicleFormat.format_calendar_tick(tick), "text": PleaBook.word("answered", {"place": session.settlement_name(settlement_id), "title": title, "text": words})})
	if proclamations.size() > MAX_PROCLAMATIONS:
		proclamations.resize(MAX_PROCLAMATIONS)


func _proclaim(q: Dictionary, state: String, source: String) -> void:
	var qid := String(q.get("quest_id", ""))
	if qid == "" or _seen_closed.has(qid):
		return
	_seen_closed[qid] = true
	var s: Dictionary = q.get("surfaces", {})
	var title := String(s.get("title", ScreenWords.w("valley.quest_board.a_matter_of_the_valley")))
	var where := String(q.get("settlement_name", session.settlement_name(int(q.get("settlement_id", 0))) if session != null else ""))
	var cause := String(q.get("moot_cause", "")) if state == "moot" else String(q.get("close_cause", ""))
	var said := String(s.get("giver_moot", "")) if state == "moot" else String(s.get("giver_thanks", ""))
	var text := ""
	match state:
		"moot":
			text = ScreenWords.w("valley.quest_board.let_it_be_known_in_is_answered", {"where": where, "title": title, "said": said if said != "" else cause})
		"resolved", "completed":
			text = ScreenWords.w("valley.quest_board.let_it_be_known_in_is_answered_2", {"where": where, "title": title, "said": said if said != "" else cause})
		_:
			text = ScreenWords.w("valley.quest_board.let_it_be_known_in_the_time_for", {"where": where, "title": title})
			if String(q.get("situation_kind", "")) == "shortage" and session != null and session.deeds != null:      # its notice comes down at midnight, bread or no bread: the market is asked
				text += " " + ScreenWords.w("valley.quest_board.bread_is_as_short_as_it_was" if session.deeds.bread_short(int(q.get("settlement_id", 0))) else "valley.quest_board.there_is_grain_to_be_had_at_the")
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
				_pin(slot, (ScreenWords.w("valley.quest_board.settled", {"title": title})) if state != "failed" else (ScreenWords.w("valley.quest_board.too_late", {"title": title})), int(q.get("settlement_id", 0)))
	elif session != null and density != null:
		for slot: int in density.slot_ids():
			var acc: Dictionary = (density.get_slot_state(slot).get("accepted_quests", {}) as Dictionary)
			if acc.has(qid):
				_pin(slot, (ScreenWords.w("valley.quest_board.settled", {"title": title})), int(q.get("settlement_id", 0)))


## The visible clock of a quest, as people say it: "4 days left, and it grows worse". Never the board's own names for a stage (PR's
## third blind reading: "it simmers", "hidden" were read as clockwork).
static func clock_text(q: Dictionary) -> String:
	var c: Dictionary = q.get("clock", {})
	var state := String(q.get("state", "active"))
	if state != "active":
		return {"moot": ScreenWords.w("valley.quest_board.settled_by_others"), "resolved": "settled", "failed": ScreenWords.w("valley.quest_board.too_late_2")}.get(state, state)
	var days := int(c.get("days_remaining", 0))
	var stage := String(c.get("stage", "simmer"))
	# A recurring threat (raids) that has struck starts a new term: say so, or the days seem to run backwards (QA WORLDS_1).
	var struck := int(c.get("strikes", 0))
	if struck > 0 and stage != "strike":
		var times := ScreenWords.w("valley.quest_board.once") if struck == 1 else (ScreenWords.w("valley.quest_board.twice") if struck == 2 else ScreenWords.w("valley.quest_board.so_many_times", {"n": struck}))
		var term := ScreenWords.w("valley.quest_board.less_than_a_day") if days <= 0 else (ScreenWords.w("valley.quest_board.one_day") if days == 1 else ScreenWords.w("valley.quest_board.so_many_days", {"n": days}))
		return ScreenWords.w("valley.quest_board.it_has_struck_before", {"times": times, "term": term})
	if stage == "strike":
		return ScreenWords.w("valley.quest_board.it_has_struck")
	if stage == "due":
		return ScreenWords.w("valley.quest_board.it_falls_due")
	var left := ScreenWords.w("valley.quest_board.less_than_a_day_left") if days <= 0 else (ScreenWords.w("valley.quest_board.n_1_day_left") if days == 1 else ScreenWords.w("valley.quest_board.days_left", {"days": days}))
	match stage:
		"boil":
			return left + ScreenWords.w("valley.quest_board.it_is_coming_to_the_boil")
		"crisis":
			return left + ScreenWords.w("valley.quest_board.it_is_at_crisis")
	return left


## The country is closed (ValleyRoadTravel.roads_shut; the valley says so): no way leads to another town.
var roads_shut := false


## Can the work of `q` be done from the town `sid`? A want of grain: at the granary here, elsewhere by the carters (ValleyCarters).
## Anything else only where somebody stands he can do the deed with, which is at home (PleaBook.offered). What nobody can end from
## here is not on the board (QA AUDIT_PLAYTEST_2, fifth round).
func doable(q: Dictionary, sid: int) -> bool:
	if PleaBook.planted_nobody:
		return true
	if String(q.get("situation_kind", "")) == "shortage":
		return q.has("subject_ids") and (int(q.get("settlement_id", 0)) == sid or wants_grain(q))      # the density director's own has no stores behind it
	if String(q.get("situation_kind", "")) == "caravan_missing" and q.has("subject_ids") and ValleyPleas._cart_of(session, q) == 0:
		return false                                     # robbed to the last wheel: the Chronicle has no deed that brings it in
	return PleaBook.offered(q, 0 if AwayTown.is_away(session) else AwayTown.home_of(session))


## Does `q` hang there for whoever has the journal entry `e` ({}: he has not taken it)? One whose part in it is done sees it no
## more; the matter itself may go on without him.
func _to_end(e: Dictionary, q: Dictionary, sid: int) -> bool:
	return doable(q, sid) if e.is_empty() or PleaBook.planted_nobody else String(e.get("status", "")) == "active"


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
## Each notice: {quest_id, source ("chronicle" | "m5" | "wish" | "errand"), title, offer, objective, clock, days_remaining, stage,
## settlement_id, accepted}.
func notices(slot: int, settlement_id: int = 0) -> Array:
	var out: Array = []
	if session == null:
		return out
	var sid := settlement_id if settlement_id != 0 else int(session.active_settlement_id)
	for q: Dictionary in session.quest_director.get_quests_by_state("active"):
		var e: Dictionary = session.quest_log.get_entry(slot, String(q.quest_id))
		if _to_end(e, q, sid):
			out.append(_with_way(_notice(q, "chronicle", not e.is_empty(), sid), slot, q))
	if density != null:
		var acc: Dictionary = (density.get_slot_state(slot).get("accepted_quests", {}) as Dictionary) if _density_joined.has(slot) else {}
		for q: Dictionary in density.beat_engine.get_quests_by_state("active"):
			if _to_end(session.quest_log.get_entry(slot, String(q.quest_id)), q, sid):
				out.append(_with_way(_notice(q, "m5", acc.has(String(q.quest_id)), sid), slot, q))
	for q: Dictionary in WishPleas.quests(session):          # the town's own people, stopped by one another (spec G047)
		var e: Dictionary = session.quest_log.get_entry(slot, String(q["quest_id"]))
		if _to_end(e, q, sid):
			out.append(_with_way(_notice(q, "wish", not e.is_empty(), sid), slot, q))
	for q3: Dictionary in errand_book().open_for(slot, out.size()):
		var n3 := _notice(q3, "errand", bool(q3.accepted), sid)
		n3["ready"] = bool(q3.ready)
		out.append(n3)
	var st := StoryEngine.of(session)                    # cloud PR: a matter of the town itself (StoryEngine.board), above the realm's work
	for m: Dictionary in st.board(slot) if st != null and not AwayTown.is_away(session) else []:
		out.append({"quest_id": STORY_PREFIX + String(m.line), "source": "story", "title": String(m.title), "offer": String(m.offer), "matter": String(m.matter), "objective": String(m.objective),
			"clock": StoryEngine.word("board_clock.%s%s" % ["taken_" if bool(m.taken) and int(m.days) > 0 else "", "one" if int(m.days) == 1 else ("many" if int(m.days) > 1 else "none")], {"days": int(m.days)}), "days_remaining": int(m.days),
			"stage": "simmer", "settlement_id": sid, "settlement_name": session.settlement_name(sid), "local": true, "accepted": bool(m.taken)})
	if not AwayTown.is_away(session):                    # cloud PR: work below, and the levy's notice, as this world's rules bring them
		out.append_array(WaysDown.notices(session, slot))
		out.append_array(AnySword.notices(session, slot))
	# The card shows five: an errand that can be handed in comes first, one still being done last.
	var turn := func(n: Dictionary) -> int: return 1 if String(n.source) != "errand" or not bool(n.accepted) else (0 if bool(n.ready) else 2)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if turn.call(a) != turn.call(b):
			return int(turn.call(a)) < int(turn.call(b))
		if bool(a.local) != bool(b.local):
			return bool(a.local)
		var own := func(n: Dictionary) -> bool: return not bool(n.accepted) and StoryEngine.beside(String(n.quest_id).trim_prefix(STORY_PREFIX))
		if bool(own.call(a)) != bool(own.call(b)):       # cloud PR: the town's own story first, until he has taken it down
			return bool(own.call(a))
		if int(a.days_remaining) != int(b.days_remaining):
			return int(a.days_remaining) < int(b.days_remaining)
		return String(a.quest_id) < String(b.quest_id))
	if sid == AwayTown.home_of(session):                 # cloud MQ: a word from the villages, right below the first (the card shows five)
		var i := mini(1, out.size())
		if out.size() > 1 and String(out[1]["quest_id"]).begins_with(AnySword.PREFIX):      # the levy of a land at war hangs above it (AS01)
			i = 2
		for row: Dictionary in ValleyHamlets.notices(session, slot).slice(0, 2):
			out.insert(i, row)
			i += 1
	return out


const ON_CARD := 5
static var planted_first_five := false       # tests: as it was, the first five for ever


## The notices the card has room for, of `rows` (notices()): what can be handed in, then what he can still take, then what he has in
## hand. When more hang there than it holds, those that find no room take the last place in turn, a day each: a notice that stood
## sixth stood there for its whole life and nobody ever read it (S32: "A Hall for the Sick", five days).
func on_card(slot: int, rows := []) -> Array:
	var all: Array = rows if not rows.is_empty() else notices(slot)
	if planted_first_five or all.size() <= ON_CARD:
		return all.slice(0, ON_CARD)
	var held := func(n: Dictionary) -> bool: return bool(n["accepted"]) and not bool(n.get("ready", false))
	var out: Array = all.filter(func(n: Dictionary) -> bool: return not held.call(n))
	if out.size() > ON_CARD:
		var rest: Array = out.slice(ON_CARD - 1)
		out = out.slice(0, ON_CARD - 1) + [rest[posmod(int(session.chronicle.call(&"get_tick")) / TICKS_PER_DAY, rest.size())]]
	return out + all.filter(held).slice(0, ON_CARD - out.size())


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
	return {"quest_id": String(q.get("quest_id", "")), "source": source, "title": String(s.get("title", ScreenWords.w("valley.quest_board.work_posted"))),
		"offer": offer, "matter": matter_of(q, offer), "objective": String(s.get("objective", "")),
		"clock": clock_text(q), "days_remaining": int(c.get("days_remaining", 0)), "stage": String(c.get("stage", "simmer")),
		"settlement_id": int(q.get("settlement_id", 0)), "settlement_name": String(q.get("settlement_name", "")),
		"local": int(q.get("settlement_id", 0)) == sid, "accepted": accepted}


const MATTER := "quests/matter_words.json"

## What is wrong, in one sentence, for somebody to tell who is not the giver (quests/matter_words.json): by the Chronicle's own
## kind of trouble, with the names it knows. The town's own work says what the town lacks before it says what to bring.
static func matter_of(q: Dictionary, offer: String) -> String:
	var kind := String(q.get("situation_kind", ""))
	var lines: Array = (ThemeData.table(MATTER).get("kinds", {}) as Dictionary).get(kind, [])
	if lines.is_empty():
		return offer.get_slice(" Bring ", 0).get_slice(". ", offer.get_slice(" Bring ", 0).count(". ")) if kind == ValleyErrands.QUEST_KIND and offer != "" and not offer.begins_with("\"") else ""
	var about: Array = q.get("subject_names", [])
	var subject := String(about[0]) if not about.is_empty() else ""
	var known := {"giver": String(q.get("giver_name", "")), "subject": "" if subject.contains("#") else subject, "good": String(q.get("good_name", "")),
		"origin": String(q.get("origin_name", "")), "place": String(q.get("settlement_name", ""))}
	if known["subject"] == known["giver"] or known["subject"] == known["place"]:
		known["subject"] = ""
	var fit := lines.filter(func(l: String) -> bool: return known.keys().all(func(k: String) -> bool: return known[k] != "" or not l.contains("{%s}" % k)))
	var named := fit.filter(func(l: String) -> bool: return l.contains("{"))
	var from: Array = named if not named.is_empty() else fit
	return String(from[posmod(hash(String(q.get("quest_id", ""))), from.size())]).format(known)


## The notice says how it is done: the granary, the carters, or whom to see and where (ValleyPleas has them stand there).
func _with_way(n: Dictionary, slot: int, q: Dictionary) -> Dictionary:
	var w := ""
	if String(q.get("situation_kind", "")) == "shortage":
		n["way_words"] = PleaBook.word("grain_here") if bool(n["local"]) else ValleyCarters.way_words(roads_shut)
		n["offer"] = PleaBook.word("grain_notice", {"town": n["settlement_name"], "way": n["way_words"]})
	elif not PleaBook.planted_nobody:
		w = PleaBook.of(session).whom_to_see(slot, String(n["quest_id"]))
		var told := PleaBook.of(session).notice_of(slot, String(n["quest_id"]))      # the notice is about what the one who asks will say
		n["offer"] = told if told != "" else String(n["offer"])
	if w != "":
		n["offer"] = (String(n["offer"]) + " " + w).strip_edges()
		n["way_words"] = w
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
	if quest_id.begins_with(STORY_PREFIX):               # the one who posted it tells the rest: the journal and the map say where
		return {"ok": StoryEngine.of(session).take_up(slot, quest_id.trim_prefix(STORY_PREFIX)), "quest_id": quest_id, "source": "story"}
	if quest_id.begins_with(HamletBook.QUEST):           # cloud MQ: a village's own notice, met there
		return ValleyHamlets.accept(session, slot, quest_id)
	if quest_id.begins_with(WaysDown.PREFIX):            # cloud PR: the journal says whom to hear out
		var heard := WaysDown.hear(session, slot, quest_id.trim_prefix(WaysDown.PREFIX)) and WaysDown.write_journal(session, slot)
		return {"ok": heard, "quest_id": quest_id, "source": "below", "error": "" if heard else "no such notice"}  # l10n: ok (a log line)
	if quest_id.begins_with(AnySword.PREFIX):
		return {"ok": AnySword.accept(session, slot, quest_id), "quest_id": quest_id, "source": "muster"}
	if WishPleas.is_wish(quest_id):
		var qw := WishPleas.quest(session, quest_id)
		var ok: bool = not qw.is_empty() and session.quest_log.accept_quest(slot, qw, int(session.chronicle.call(&"get_tick")))
		if ok:
			_journal_words(slot, qw)
		return {"ok": ok, "quest_id": quest_id, "source": "wish", "error": "" if ok else "no such notice"}  # l10n: ok (a log line)
	if quest_id.begins_with("q_") and not session.quest_director.get_quest(quest_id).is_empty():
		var res: Dictionary = session.accept_quest_via_bus(slot, quest_id)
		if bool(res.get("ok", false)):
			var q: Dictionary = session.quest_director.get_quest(quest_id)
			_pin(slot, "%s (%s)" % [String((q.get("surfaces", {}) as Dictionary).get("title", quest_id)), clock_text(q)], int(q.get("settlement_id", 0)), int(q.get("giver_id", 0)))
			_journal_words(slot, q)
		res["source"] = "chronicle"
		return res
	_ensure_density_slot(slot)
	if density != null and not density.beat_engine.get_quest(quest_id).is_empty():
		var r2: Dictionary = density.accept_quest(slot, quest_id)
		if bool(r2.get("ok", false)):
			var q2: Dictionary = density.beat_engine.get_quest(quest_id)
			# The journal is the player's quest log: an M5 quest is written there as well, with its clock.
			session.quest_log.accept_quest(slot, q2, int(session.chronicle.call(&"get_tick")))
			_journal_words(slot, q2)
			_pin(slot, "%s (%s)" % [String((q2.get("surfaces", {}) as Dictionary).get("title", quest_id)), clock_text(q2)], int(q2.get("settlement_id", 0)), int(q2.get("giver_id", 0)))
		r2["source"] = "m5"
		return r2
	return {"ok": false, "error": "no such notice", "quest_id": quest_id}


## What the journal keeps of a notice he takes: the notice, which says who asks and why. A want of grain is nobody's plea: there the
## line says itself what to buy, for whom, and where it goes.
func _journal_words(slot: int, q: Dictionary) -> void:
	var qid := String(q["quest_id"])
	var n := _with_way(_notice(q, "", true, int(session.active_settlement_id)), slot, q)
	var e: Dictionary = session.quest_log.accepted_entry(slot, qid)
	if String(n["offer"]) != "" and not e.is_empty():
		e["notes"] = [String(n["offer"])]
	if String(q.get("situation_kind", "")) == "shortage":
		var way := String(n["way_words"])
		session.quest_log.set_objective(slot, qid, PleaBook.word("grain_line", {"town": n["settlement_name"], "way": way.left(1).to_lower() + way.substr(1)}))
	var run := PleaBook.of(session).run_of(slot, qid)
	var asks := String(run["people"][String((PleaBook.run_def(run)["first"] as Array)[0])]["name"]) if not run.is_empty() else String(q["giver_name"] if q.has("wish") else n["settlement_name"])
	var left := int((q.get("clock", {}) as Dictionary).get("days_remaining", 0))
	session.quest_log.set_task(slot, qid, {"who": asks, "why": String(n["offer"]), "scale": PlayerQuestLog.SCALE_TOWN if String(q.get("situation_kind", "")) in ["shortage", "famine", "threat", "caravan_missing"] else PlayerQuestLog.SCALE_ERRAND,
		"due": int(session.chronicle.call(&"get_tick")) / TICKS_PER_DAY + left if left > 0 else -1, "if_late": PleaBook.word("if_late") if left > 0 else ""})


## The work `giver` (a cast key) alone gives and asks `slot` for now, as a notice row with their own words (`ask`), {} when
## none. It never stands in `notices`: only a talk with them has it (ValleyErrands, giver_work.json).
func own_work(slot: int, giver: String) -> Dictionary:
	if session == null:
		return {}
	var q := errand_book().offer_of(slot, giver)
	if q.is_empty():
		return {}
	var n := _notice(q, "errand", false, int(session.active_settlement_id))
	n.merge(errand_book().asked_aloud(giver, String(n["quest_id"])))
	n["clock"] = ValleyErrands.giver_word("days").replace("{n}", str(int(n["days_remaining"])))
	return n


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
		return {"ok": false, "error": "%s has nothing to ask of you" % (giver_name if giver_name != "" else ScreenWords.w("valley.quest_board.nobody_here"))}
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
			n["spoken"] = String((session.quest_director.get_quest(String(n.quest_id)).get("surfaces", {}) as Dictionary).get("giver_offer", ""))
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
