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
##   - Offers only what the player can do (cloud PR, QA's fifth round): see `doable`. What nobody here can act on is told
##     as news (`tidings`); a hungry town elsewhere is fed from the granary here, by its own carter (`grain_calls`).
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
				_pin(slot, ("Settled: %s" % title) if state != "failed" else ("Too late: %s" % title), int(q.get("settlement_id", 0)))
	elif session != null and density != null:
		for slot: int in density.slot_ids():
			var acc: Dictionary = (density.get_slot_state(slot).get("accepted_quests", {}) as Dictionary)
			if acc.has(qid):
				_pin(slot, ("Settled: %s" % title), int(q.get("settlement_id", 0)))


## The visible clock of a quest, in words: "4 days left; the trouble is coming to the boil".
static func clock_text(q: Dictionary) -> String:
	var c: Dictionary = q.get("clock", {})
	if c.has("words"):
		return String(c["words"])          # work without a last day (ValleyErrands `slain`)
	var state := String(q.get("state", "active"))
	if state != "active":
		return {"moot": "settled by others", "resolved": "settled", "failed": "too late"}.get(state, state)
	var days := int(c.get("days_remaining", 0))
	var stage := String(c.get("stage", "simmer"))
	var stage_words := {"simmer": "it simmers", "boil": "it is coming to the boil", "crisis": "it is at crisis",
		"due": "it falls due", "strike": "it has struck"}
	var left := "less than a day left" if days <= 0 else ("1 day left" if days == 1 else "%d days left" % days)
	# A recurring threat (raids) that has struck starts a new term: say so, or the days seem to run backwards (QA WORLDS_1).
	var struck := int(c.get("strikes", 0))
	if struck > 0 and stage != "strike":
		var times := "once" if struck == 1 else ("twice" if struck == 2 else "%d times" % struck)
		return "it has struck %s already; %s before the next" % [times, left.replace(" left", "")]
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
		var taken: bool = not session.quest_log.get_entry(slot, String(q.quest_id)).is_empty()
		if taken or doable(q, "chronicle"):
			out.append(_notice(slot, q, "chronicle", taken, sid))
	if density != null:
		var acc: Dictionary = (density.get_slot_state(slot).get("accepted_quests", {}) as Dictionary) if _density_joined.has(slot) else {}
		for q: Dictionary in density.beat_engine.get_quests_by_state("active"):
			if acc.has(String(q.quest_id)) or doable(q, "m5"):
				out.append(_notice(slot, q, "m5", acc.has(String(q.quest_id)), sid))
	var idle := out.all(func(n: Dictionary) -> bool: return bool(n.accepted))
	for q3: Dictionary in errand_book().open_for(slot):
		if bool(q3.get("when_idle", false)) and not idle and not bool(q3.accepted):
			continue
		var n3 := _notice(slot, q3, "errand", bool(q3.accepted), sid)
		n3["ready"] = bool(q3.ready)
		out.append(n3)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a.local) != bool(b.local):
			return bool(a.local)
		if bool(a.dear) != bool(b.dear):
			return bool(b.dear)              # what the purse cannot pay for today comes last
		if int(a.days_remaining) != int(b.days_remaining):
			return int(a.days_remaining) < int(b.days_remaining)
		return String(a.quest_id) < String(b.quest_id))
	return out


## The deeds of ValleySession.perform_deed that end a kind of work, where they are done.
const ENDED_BY := {"deliver_grain": "relieve_shortage", "kill_bandit_captain": "clear_threat", "escort_caravan": "recover_caravan"}


## Whether the player can do posted work `q` at all. With the wide country open every place is there to walk to, and all
## work is offered as before. While it is closed three kinds have an end the player can reach: a town short of grain,
## near or far (grain_calls), and here at home the raiders, while their captain lives, and the carts. A beat quest's
## shortage is the director's own and not the Chronicle's, so only the Chronicle's is offered.
func doable(q: Dictionary, source: String) -> bool:
	if session == null or SettlementReasons.world_of(session) != null:
		return true
	match String(q.get("quest_kind", "")):
		"relieve_shortage":
			return source == "chronicle" and bool(ValleyDeedConsequences.shortage(session, int(q.get("settlement_id", 0))).get("open", false))
		"clear_threat":
			return int(q.get("settlement_id", 0)) == int(session.active_settlement_id) and (session.deeds == null or session.deeds.captain_alive())
		"recover_caravan":
			return int(q.get("settlement_id", 0)) == int(session.active_settlement_id)
	return false


## Open matters elsewhere that nobody can take on from here: [{place, title}], nearest clock first. News, not work.
func tidings(slot: int, most := 3) -> Array:
	var rows: Array = []
	var qs: Array = []
	for q: Dictionary in session.quest_director.get_quests_by_state("active"):
		qs.append([q, "chronicle"])
	if density != null:
		for q: Dictionary in density.beat_engine.get_quests_by_state("active"):
			qs.append([q, "m5"])
	for p: Array in qs:
		var q: Dictionary = p[0]
		if String(q.get("quest_kind", "")) == "relieve_shortage" or doable(q, String(p[1])) \
				or not session.quest_log.get_entry(slot, String(q.get("quest_id", ""))).is_empty():
			continue
		var place := String(q.get("settlement_name", ""))
		rows.append({"place": place if place != "" else session.settlement_name(int(q.get("settlement_id", 0))),
			"title": String((q.get("surfaces", {}) as Dictionary).get("title", "")),
			"days": int((q.get("clock", {}) as Dictionary).get("days_remaining", 0)), "id": String(q.get("quest_id", ""))})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.days) < int(b.days) if int(a.days) != int(b.days) else String(a.id) < String(b.id))
	return rows.slice(0, most)


## The hungry towns elsewhere whose errand `slot` has taken: their carter loads at the granary here. Each {settlement_id,
## name, measures (that end the shortage today, at least 1), days}, nearest clock first, one row a town.
func grain_calls(slot: int) -> Array:
	var out: Array = []
	var seen := {}
	for e: Dictionary in session.quest_log.get_entries(slot, "active"):
		var sid := int(e.get("settlement_id", 0))
		if String(e.get("quest_kind", "")) != "relieve_shortage" or sid == 0 or sid == int(session.active_settlement_id) or seen.has(sid):
			continue
		if SettlementReasons.region_settlement(session, sid) != 0:
			continue                        # the wide country is open and the town is in it: he goes there himself
		seen[sid] = true
		out.append({"settlement_id": sid, "name": session.settlement_name(sid), "days": int(e.get("days_remaining", 0)),
			"measures": maxi(1, int(ValleyDeedConsequences.shortage(session, sid).get("measures", 0)))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.days) < int(b.days) if int(a.days) != int(b.days) else int(a.settlement_id) < int(b.settlement_id))
	return out


## Called by ValleySession.perform_deed: a deed that ends a kind of work ends the director's own quests of that kind too,
## those `slot` has taken at that place (the Chronicle ends its own).
func on_deed(slot: int, deed: String, sid: int) -> void:
	var kind := String(ENDED_BY.get(deed, ""))
	if kind == "" or density == null or not _density_joined.has(slot):
		return
	if kind == "relieve_shortage" and bool(ValleyDeedConsequences.shortage(session, sid).get("open", false)):
		return                              # there is still too little
	for qid: String in (density.get_slot_state(slot).get("accepted_quests", {}) as Dictionary).keys():
		var q: Dictionary = density.beat_engine.get_quest(qid)
		if String(q.get("state", "")) != "active" or String(q.get("quest_kind", "")) != kind or int(q.get("settlement_id", 0)) != sid:
			continue
		var opts: Array = q.get("resolution_options", [])
		if opts.is_empty():
			continue
		var way := String((opts[0] as Dictionary).get("choice_id", ""))
		for o: Dictionary in opts:
			if String(o.get("approach_id", "")) == ("fight" if kind == "clear_threat" else "deliver"):
				way = String(o.get("choice_id", ""))
				break
		var r: Dictionary = density.resolve_quest_branch(slot, qid, way)
		if bool(r.get("ok", false)):
			var line := String((r["resolution"] as Dictionary).get("chronicle_line", ""))
			session.quest_log.complete_quest(slot, qid, int(session.chronicle.call(&"get_tick")), line)
			_proclaim(density.beat_engine.get_quest(qid), "resolved", "m5")


## How far-off hunger is met from here, in words: "" for all other work.
func _how(q: Dictionary, sid: int, sh: Dictionary) -> String:
	if String(q.get("quest_kind", "")) != "relieve_shortage" or int(q.get("settlement_id", 0)) == sid or not bool(sh.get("open", false)) \
			or SettlementReasons.region_settlement(session, int(q.get("settlement_id", 0))) != 0:
		return ""
	return ThemeData.word("board.grain_call", "Their carter loads at the tithe granary here. {n} will do, and the market asks {p} a measure.").format(
		{"n": VoiceWords.count(maxi(1, int(sh.get("measures", 0))), "measure"), "p": VoiceWords.money(session.surfaces.buy_price(&"grain"))})


func _notice(slot: int, q: Dictionary, source: String, accepted: bool, sid: int) -> Dictionary:
	var sh := ValleyDeedConsequences.shortage(session, int(q.get("settlement_id", 0))) if String(q.get("quest_kind", "")) == "relieve_shortage" else {}
	var row := _notice_row(q, source, accepted, sid)
	row["how"] = _how(q, sid, sh)
	row["dear"] = String(row.how) != "" and session.surfaces.has_player(slot) \
		and maxi(1, int(sh.get("measures", 0))) * int(session.surfaces.buy_price(&"grain")) > int(session.surfaces.coin_of(slot))
	return row


func _notice_row(q: Dictionary, source: String, accepted: bool, sid: int) -> Dictionary:
	var s: Dictionary = q.get("surfaces", {})
	var c: Dictionary = q.get("clock", {})
	return {"quest_id": String(q.get("quest_id", "")), "source": source, "title": String(s.get("title", "Work posted")),
		"offer": String(s.get("notice", s.get("giver_offer", ""))), "objective": String(s.get("objective", "")),
		"clock": clock_text(q), "days_remaining": int(c.get("days_remaining", 0)), "stage": String(c.get("stage", "simmer")),
		"settlement_id": int(q.get("settlement_id", 0)), "settlement_name": String(q.get("settlement_name", "")),
		"local": int(q.get("settlement_id", 0)) == sid, "accepted": accepted}


func errand_book() -> ValleyErrands:
	if errands == null:
		errands = ValleyErrands.new(session)
	return errands


## Accepts a posted quest for `slot` from the notice board. Returns {ok, quest_id, source, how, error?}. How far-off
## hunger is met from here goes into the journal with it.
func accept(slot: int, quest_id: String) -> Dictionary:
	var res := _accept(slot, quest_id)
	if not bool(res.get("ok", false)):
		return res
	var q: Dictionary = session.quest_director.get_quest(quest_id)
	if q.is_empty() and density != null:
		q = density.beat_engine.get_quest(quest_id)
	res["how"] = _how(q, int(session.active_settlement_id), ValleyDeedConsequences.shortage(session, int(q.get("settlement_id", 0)))) if not q.is_empty() else ""
	if String(res.how) != "" and session.surfaces.has_player(slot):
		session.surfaces.submit(slot, &"add_journal", {kind = &"quest", title = String((q.get("surfaces", {}) as Dictionary).get("title", "")), body = String(res.how)})
		session.surfaces.flush()
	return res


func _accept(slot: int, quest_id: String) -> Dictionary:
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
	var n := _notice(slot, q, "errand", false, int(session.active_settlement_id))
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
