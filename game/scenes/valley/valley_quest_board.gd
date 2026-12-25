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
## Errands a data pack posts on the board (ValleyErrands, data/quests/errands.json; none as shipped).
var errands: ValleyErrands = null


func _init(p_session: Object = null) -> void:
	session = p_session


## Wires the M5 director to the live Chronicle (settlements, notables, stress) at the current tick.
func ensure_density() -> Object:
	if density != null or session == null or session.get(&"chronicle") == null:
		return density
	density = _DensityDirector.new(null, maxi(1, int(session.get(&"world_seed"))))
	_JourneyKnobs.apply_director(density, _JourneyKnobs.overrides_of(session))   # the journey's quest knobs (c-config)
	density.sync_valley_from_chronicle(session.chronicle, 5)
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
					_proclaim(q2, st, "m5")
		if int(density.current_tick) + TICKS_PER_DAY <= now:
			density.current_tick = now          # a long jump (travel): the M5 clock rejoins the Chronicle's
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


## The visible clock of a quest, in words: "4 days left; the trouble is coming to the boil".
static func clock_text(q: Dictionary) -> String:
	var c: Dictionary = q.get("clock", {})
	var state := String(q.get("state", "active"))
	if state != "active":
		return {"moot": ScreenWords.w("valley.quest_board.settled_by_others"), "resolved": "settled", "failed": ScreenWords.w("valley.quest_board.too_late_2")}.get(state, state)
	var days := int(c.get("days_remaining", 0))
	var stage := String(c.get("stage", "simmer"))
	var stage_words := {"simmer": ScreenWords.w("valley.quest_board.it_simmers"), "boil": ScreenWords.w("valley.quest_board.it_is_coming_to_the_boil"), "crisis": ScreenWords.w("valley.quest_board.it_is_at_crisis"),
		"due": ScreenWords.w("valley.quest_board.it_falls_due"), "strike": ScreenWords.w("valley.quest_board.it_has_struck")}
	var left := ScreenWords.w("valley.quest_board.less_than_a_day_left") if days <= 0 else (ScreenWords.w("valley.quest_board.n_1_day_left") if days == 1 else ScreenWords.w("valley.quest_board.days_left", {"days": days}))
	# A recurring threat (raids) that has struck starts a new term: say so, or the days seem to run backwards (QA WORLDS_1).
	var struck := int(c.get("strikes", 0))
	if struck > 0 and stage != "strike":
		var times := ScreenWords.w("valley.quest_board.once") if struck == 1 else (ScreenWords.w("valley.quest_board.twice") if struck == 2 else ScreenWords.w("valley.quest_board.so_many_times", {"n": struck}))
		var term := ScreenWords.w("valley.quest_board.less_than_a_day") if days <= 0 else (ScreenWords.w("valley.quest_board.one_day") if days == 1 else ScreenWords.w("valley.quest_board.so_many_days", {"n": days}))
		return ScreenWords.w("valley.quest_board.it_has_struck_before", {"times": times, "term": term})
	return "%s; %s" % [left, String(stage_words.get(stage, stage))]


## What the notice board shows `slot`'s player: open work first (most urgent first), then the proclamations.
## Each notice: {quest_id, source ("chronicle" | "m5"), title, offer, objective, clock, days_remaining, stage,
## settlement_id, accepted}.
func notices(slot: int, settlement_id: int = 0) -> Array:
	var out: Array = []
	if session == null:
		return out
	var sid := settlement_id if settlement_id != 0 else int(session.active_settlement_id)
	for q: Dictionary in session.quest_director.get_quests_by_state("active"):
		out.append(_notice(q, "chronicle", not session.quest_log.get_entry(slot, String(q.quest_id)).is_empty(), sid))
	if density != null:
		var acc: Dictionary = (density.get_slot_state(slot).get("accepted_quests", {}) as Dictionary) if _density_joined.has(slot) else {}
		for q: Dictionary in density.beat_engine.get_quests_by_state("active"):
			out.append(_notice(q, "m5", acc.has(String(q.quest_id)), sid))
	for q3: Dictionary in errand_book().open_for(slot):
		var n3 := _notice(q3, "errand", bool(q3.accepted), sid)
		n3["ready"] = bool(q3.ready)
		out.append(n3)
	var st := StoryEngine.of(session)                    # cloud PR: a matter of the town itself (StoryEngine.board), above the realm's work
	for m: Dictionary in st.board(slot) if st != null and not AwayTown.is_away(session) else []:
		out.append({"quest_id": STORY_PREFIX + String(m.line), "source": "story", "title": String(m.title), "offer": String(m.offer), "objective": String(m.objective),
			"clock": StoryEngine.word("board_clock.%s" % ("one" if int(m.days) == 1 else ("many" if int(m.days) > 1 else "none")), {"days": int(m.days)}), "days_remaining": int(m.days),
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
		if int(a.days_remaining) != int(b.days_remaining):
			return int(a.days_remaining) < int(b.days_remaining)
		return String(a.quest_id) < String(b.quest_id))
	return out


func _notice(q: Dictionary, source: String, accepted: bool, sid: int) -> Dictionary:
	var s: Dictionary = q.get("surfaces", {})
	var c: Dictionary = q.get("clock", {})
	return {"quest_id": String(q.get("quest_id", "")), "source": source, "title": String(s.get("title", ScreenWords.w("valley.quest_board.work_posted"))),
		"offer": String(s.get("notice", s.get("giver_offer", ""))), "objective": String(s.get("objective", "")),
		"clock": clock_text(q), "days_remaining": int(c.get("days_remaining", 0)), "stage": String(c.get("stage", "simmer")),
		"settlement_id": int(q.get("settlement_id", 0)), "settlement_name": String(q.get("settlement_name", "")),
		"local": int(q.get("settlement_id", 0)) == sid, "accepted": accepted}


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
	if quest_id.begins_with(WaysDown.PREFIX):            # cloud PR: the journal says whom to hear out
		var heard := WaysDown.hear(session, slot, quest_id.trim_prefix(WaysDown.PREFIX)) and WaysDown.write_journal(session, slot)
		return {"ok": heard, "quest_id": quest_id, "source": "below", "error": "" if heard else "no such notice"}  # l10n: ok (a log line)
	if quest_id.begins_with(AnySword.PREFIX):
		return {"ok": AnySword.accept(session, slot, quest_id), "quest_id": quest_id, "source": "muster"}
	if quest_id.begins_with("q_") and not session.quest_director.get_quest(quest_id).is_empty():
		var res: Dictionary = session.accept_quest_via_bus(slot, quest_id)
		if bool(res.get("ok", false)):
			var q: Dictionary = session.quest_director.get_quest(quest_id)
			_pin(slot, "%s (%s)" % [String((q.get("surfaces", {}) as Dictionary).get("title", quest_id)), clock_text(q)], int(q.get("settlement_id", 0)), int(q.get("giver_id", 0)))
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
		r2["source"] = "m5"
		return r2
	return {"ok": false, "error": "no such notice", "quest_id": quest_id}


## The work `giver` (a cast key) alone gives and asks `slot` for now, as a notice row with their own words (`ask`), {} when
## none. It never stands in `notices`: only a talk with them has it (ValleyErrands, giver_work.json).
func own_work(slot: int, giver: String) -> Dictionary:
	if session == null:
		return {}
	var q := errand_book().offer_of(slot, giver)
	if q.is_empty():
		return {}
	var n := _notice(q, "errand", false, int(session.active_settlement_id))
	n["ask"] = n["offer"]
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
