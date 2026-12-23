class_name ValleyNight
extends RefCounted
## Cloud X, the night (docs/cloud/x/night.md): the rules. The curfew the town proclaims and what it costs to be out in it,
## the one theft or parcel a night may hold, and the reeve who judges a reported townsman where no player does. The walked
## town (who comes, who walks, the cards) is ValleyNightLife; who is away under a sentence is ValleyLaw.sentenced.
##
## Bounded (docs/VISION.md 2.1): a curfew stands `nights` nights and none is proclaimed for `gap_days` after; one stop a
## night; at most one affair a night, never two nights running; coin moves between purses that exist (the keeper's, the
## thief's, the player's); whom the bench sentenced keeps his hands to himself for `rest_days`.
##
## State: ValleyCourt.state_of(session)["night"], saved with the court (CRIM valley_court, optional):
##   curfew {reason, at, until}, curfew_over (tick), slots {slot: {stop, word, bell, knows {...}}}, rolled (night), on,
##   last (night of the last affair), affair {...}, unknown [store deed ids nobody told of], done {person: tick sentenced}
## Per player slot where a slot acts; no singletons. The one roll of a night is a counter draw (RealmRng), the answers of
## a watchman or a thief hash the night, so asking again is no new throw.

const DATA_PATH := "progression/night_live.json"
const DAY := 1440
const E := preload("res://people/people_enums.gd")
const Rng := preload("res://people/people_rng.gd")
const _ChronicleFormat := preload("res://core/chronicle_format.gd")
const UNKNOWN_KEEP := 24
const SALT_ROLL := 0x7C01
const SALT_WHO := 0x7C02
const SALT_KIND := 0x7C03
const FREE := ["acquit", "pardon"]

## Tests only: the reeve who never sits (test_life_sentence).
static var planted_no_reeve := false
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = (raw as Dictionary) if raw is Dictionary else {"words": {}}
	return _data


static func cfg(part: String, key: String, dflt: Variant) -> Variant:
	return (data().get(part, {}) as Dictionary).get(key, dflt)


static func num(part: String, key: String, dflt: float) -> float:
	return float(cfg(part, key, dflt))


static func word(key: String, args: Dictionary = {}) -> String:
	var w: Variant = (data().get("words", {}) as Dictionary).get(key, key)
	return VoiceWords.fill(String(w), args)


static func state(session: Object) -> Dictionary:
	if session == null:
		return {}
	var st := ValleyCourt.state_of(session)
	if not st.get("night") is Dictionary or (st["night"] as Dictionary).is_empty():
		st["night"] = {"curfew": {}, "curfew_over": -1, "slots": {}, "rolled": -1, "on": false, "last": -1, "affair": {}, "unknown": [], "done": {}}
	return st["night"]


static func slot_of(session: Object, slot: int) -> Dictionary:
	var sl: Dictionary = state(session)["slots"]
	if not sl.has(str(slot)):
		sl[str(slot)] = {"stop": -1, "word": -1, "bell": -1, "knows": {}}
	return sl[str(slot)]


static func now_of(session: Object) -> int:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	return int((ch as Object).call(&"get_tick")) if ch is Object and ch != null else 0


static func store_of(session: Object) -> Object:
	var d: Variant = session.get(&"deeds") if session != null else null
	return (d as Object).call(&"ensure") if d is Object and d != null else null


## The number of the night the minute `t` belongs to (noon to noon).
static func night_of(t: int) -> int:
	return ValleyRankVerbs.night_of(t)


static func date(tick: int) -> String:
	return "d" + _ChronicleFormat.format_calendar_tick(tick).get_slice(",", 0).substr(1) if tick >= 0 else ""


static func clock(hour: int) -> String:
	return "%02d:00" % posmod(hour, 24)


static func when(tick: int) -> String:
	return word("until", {"hour": "%02d:%02d" % [posmod(tick, DAY) / 60, posmod(tick, 60)], "day": date(tick)})


# ------------------------------------------------------------------ the curfew

## The hours of a curfew: the town rhythm's own (the bell and the taverns keep them too).
static func from_hour() -> int:
	return int((TownRhythm.doc().get("curfew", {}) as Dictionary).get("from", 21))


static func until_hour() -> int:
	return int((TownRhythm.doc().get("curfew", {}) as Dictionary).get("until", 6))


## Whether a curfew stands in the walked town at the minute `t` (by day too: it stands until its last morning).
static func stands(session: Object, t := -1) -> bool:
	var c: Dictionary = state(session).get("curfew", {})
	var at := t if t >= 0 else now_of(session)
	return not c.is_empty() and at >= int(c["at"]) and at < int(c["until"])


## Whether the minute `t` is one of its nights' hours and the hour of grace is over.
static func in_hours(session: Object, t: int) -> bool:
	var c: Dictionary = state(session).get("curfew", {})
	if not stands(session, t) or t < int(c["at"]) + int(cfg("curfew", "grace_min", 60)):
		return false
	var h := posmod(t, DAY) / 60
	return h >= from_hour() or h < until_hour()


## One look at the town's troubles (`reasons`: TownPressure tokens): lifts a curfew that has run, proclaims one that is due.
## Returns {event: "proclaimed" | "lifted", text, title} or {}.
static func step_curfew(session: Object, reasons: Array, now: int) -> Dictionary:
	if not bool(cfg("curfew", "enabled", true)):
		return {}
	var st := state(session)
	var c: Dictionary = st["curfew"]
	if not c.is_empty():
		if now < int(c["until"]):
			return {}
		st["curfew"] = {}
		st["curfew_over"] = int(c["until"])
		return {"event": "lifted", "text": word("lifted"), "title": word("procl_title")}
	var why := ""
	for r: Variant in reasons:
		if why == "" and r in (cfg("curfew", "reasons", []) as Array):
			why = String(r)
	if why == "" or (int(st["curfew_over"]) >= 0 and now < int(st["curfew_over"]) + int(cfg("curfew", "gap_days", 7)) * DAY):
		return {}
	var nights := maxi(1, int(cfg("curfew", "nights", 4)))
	# The night this very minute belongs to counts when its hours are still to come or running.
	var h := posmod(now, DAY) / 60
	var first_morning := (now / DAY + (0 if h < until_hour() else 1)) * DAY + until_hour() * 60
	var until := first_morning + (nights - 1) * DAY
	st["curfew"] = {"reason": why, "at": now, "until": until}
	return {"event": "proclaimed", "title": word("procl_title"), "text": proclamation(session)}


## What is nailed to the board: from when to when, how many nights, when it ends.
static func proclamation(session: Object) -> String:
	var c: Dictionary = state(session)["curfew"]
	if c.is_empty():
		return ""
	var s := store_of(session)
	var names: Dictionary = s.get(&"town_names") if s != null and s.get(&"town_names") is Dictionary else {}
	var ruler := String(names.get("ruler", ""))
	var nights := (int(c["until"]) - int(c["at"]) + DAY - 1) / DAY
	return word("procl", {"ruler": ruler if ruler != "" else "the watch", "why": word("why_" + String(c["reason"])), "town": String(names.get("settlement", "the town")),
		"from": clock(from_hour()), "until": clock(until_hour()), "nights": maxi(1, nights), "last": date(int(c["until"]))})


## The slot had his one stop tonight.
static func stopped(session: Object, slot: int, t: int) -> bool:
	return int(slot_of(session, slot)["stop"]) == night_of(t)


static func mark_stopped(session: Object, slot: int, t: int) -> void:
	slot_of(session, slot)["stop"] = night_of(t)


static func pole(s: Object, person: int, name: StringName) -> int:
	return E.pole(s.persons[person].traits, name) if s != null and s.persons.has(person) else 0


## The chance that a watchman takes a reason: his opinion, the slot's presence and charm, whether he knows the face.
static func reason_p(session: Object, slot: int, guard: int) -> float:
	var s := store_of(session)
	var law := ValleyLaw.of(session)
	var pid := int((session.get(&"deeds") as Object).call(&"person_of", slot))
	if s == null or law == null or not s.persons.has(pid):
		return 0.0
	var p := num("curfew", "reason_p", 0.4) + float(s.persons[pid].attributes[3]) * num("curfew", "reason_presence", 0.004) \
		+ float(s.opinion(guard, pid)) * num("curfew", "reason_opinion", 0.0025) / 10.0
	p += law._fx(slot, "charm.persuade_add", 0.0)
	if ValleyRegard.of(session, slot) in (cfg("curfew", "known_regards", []) as Array):
		p += num("curfew", "reason_known", 0.2)
	if law.disguised(slot):
		p += num("curfew", "reason_hood", -0.25)
	return clampf(p, 0.05, 0.95)


static func bribe_p(session: Object, guard: int) -> float:
	var s := store_of(session)
	return clampf(num("curfew", "bribe_p", 0.7) - float(pole(s, guard, &"honest")) * num("curfew", "bribe_honest", 0.008)
		+ float(pole(s, guard, &"greedy")) * num("curfew", "bribe_greedy", 0.004), 0.05, 0.95)


## A throw that is the same however often it is asked within a night.
static func throw(session: Object, night: int, who: int, slot: int, what: String) -> float:
	return Rng.Local.new(int(session.get(&"world_seed")) * 131 + night * 7919 + who * 31 + slot * 17 + what.hash()).unit()


## Work a watchman takes for an answer: a day's paid shift anywhere, or a watch stood or a guard's shift on this day or night.
static func worked_today(session: Object, slot: int, t: int) -> bool:
	var ls := ValleySkillLessons.of(session)
	if ls != null and not bool(ls.bound_check(slot, "shift").get("ok", true)):
		return true
	var rv := ValleyRankVerbs.of(session)
	if rv == null:
		return false
	var last: Dictionary = rv.slot_state(slot).get("last_day", {})
	return int(last.get("watch_shift", -9)) >= t / DAY - (1 if posmod(t, DAY) < DAY / 2 else 0) or int(last.get("volunteer_watch", -9)) == night_of(t)


# ------------------------------------------------------------------ the night's affair

## Whether this night holds an affair (one roll a night; never two nights running; after `dry_nights` without one, yes).
static func affair_tonight(session: Object, t: int) -> bool:
	var st := state(session)
	var n := night_of(t)
	if not bool(cfg("affair", "enabled", true)):
		return false
	if int(st["rolled"]) != n:
		st["rolled"] = n
		if int(st["last"]) < 0:
			st["last"] = n - 2          # a journey's first night out: like any other
		var gap := n - int(st["last"])
		var draw := RealmRng.draw_f01(int(session.get(&"world_seed")), 1, RealmRng.STREAM_PPL_SCHEDULE, n, SALT_ROLL)
		st["on"] = gap > 1 and (draw < num("affair", "chance", 0.4) or gap > int(cfg("affair", "dry_nights", 3)))
	return bool(st["on"]) and int(st["last"]) != n


## Who goes out tonight, from `pool` (Person ids at home): the dishonest and the poor first, not always the same one, and
## nobody the bench has just had. 0 when nobody would.
static func who_goes(session: Object, pool: Array, t: int) -> int:
	var s := store_of(session)
	var st := state(session)
	var best := 0
	var bs := -INF
	for id: int in pool:
		var p: Dictionary = s.persons.get(id, {})
		if p.is_empty() or not String(s.token(int(p.role))) in (cfg("affair", "roles", []) as Array) \
				or String((s.extra.get(id, {}) as Dictionary).get("job", "")) in (cfg("affair", "jobs_never", []) as Array):
			continue
		if t < int((st["done"] as Dictionary).get(str(id), -DAY * 99)) + int(cfg("affair", "rest_days", 14)) * DAY:
			continue
		var sc := float(-pole(s, id, &"honest")) * 0.6 - float(int(p.wealth) / E.FX_ONE) * 0.2 + 70.0 * throw(session, night_of(t), id, 0, "who")
		if sc > bs:
			bs = sc
			best = id
	return best


## What a keeper's till gives a thief: a share, bounded, never more than there is.
static func take_of(s: Object, victim: int) -> int:
	var till := int(s.persons[victim].wealth) / E.FX_ONE
	return mini(till, clampi(till / maxi(1, int(cfg("affair", "theft_share", 6))), int(cfg("affair", "theft_min_cp", 5)), int(cfg("affair", "theft_max_cp", 24))))


## Opens the night's affair: `kind` "theft" or "parcel", by `who`; `victim` the keeper stolen from (0 for a parcel).
static func open_affair(session: Object, kind: String, who: int, victim: int, t: int) -> Dictionary:
	var st := state(session)
	var n := night_of(t)
	st["last"] = n
	st["affair"] = {"night": n, "kind": kind, "who": who, "victim": victim, "coin": 0, "goods": int(cfg("affair", "parcel_goods", 2)) if kind == "parcel" else 0,
		"ev": 0, "step": "go", "end": "", "hidden": false, "seen": {}}
	return st["affair"]


## The till is emptied: the coin goes from the keeper's purse to the thief's (the store's own Theft), and nobody knows who.
static func do_theft(session: Object, af: Dictionary, witnesses: Array) -> void:
	var s := store_of(session)
	var coin := take_of(s, int(af["victim"]))
	af["coin"] = coin
	af["ev"] = _deed(session, "Theft", int(af["who"]), int(af["victim"]), witnesses, [coin, E.DF_UNSEEN_BY_VICTIM], "night")
	var u: Array = state(session)["unknown"]
	u.append(int(af["ev"]))
	while u.size() > UNKNOWN_KEEP:
		u.remove_at(0)


## A deed of one of the town's own people in the store. Returns its event.
static func _deed(session: Object, kind: String, agent: int, target: int, witnesses: Array, payload: Array, subkind: String) -> int:
	var d: ValleyDeeds = session.get(&"deeds")
	var s: Object = d.ensure()
	d.sync()
	s.submit_deed(CrimeWitness.deed(kind, agent, [target] if target != 0 else [], int(s.venue), 0.6, witnesses, 2 if not witnesses.is_empty() else 1, payload, -1, subkind))
	s.advance_ticks(0)
	return d._last_deed_event(agent, E.deed_kind(StringName(kind)))


## ValleyCourt.docket: a deed nobody told of is no case.
static func unknown_deed(session: Object, ev: int) -> bool:
	return session != null and ev in (state(session)["unknown"] as Array)


## Moves `cp` from one townsman's purse to another's (0: nobody's).
static func move_coin(session: Object, from: int, to: int, cp: int) -> int:
	var s := store_of(session)
	var n := mini(cp, int(s.persons[from].wealth) / E.FX_ONE) if from != 0 else cp
	if n <= 0:
		return 0
	for side: Array in [[from, -n], [to, n]]:
		if int(side[0]) != 0 and s.persons.has(int(side[0])):
			s.persons[int(side[0])].wealth = int(s.persons[int(side[0])].wealth) + int(side[1]) * E.FX_ONE
			s._touch("persons", int(side[0]))
	return n


static func feel(session: Object, from: int, slot: int, pm: int) -> void:
	var pid := int((session.get(&"deeds") as Object).call(&"join_slot", slot))
	store_of(session).nudge_rel(from, pid, pm, 2)


## Whether they give in when told to stop: might, the rank shown.
static func stop_p(session: Object, slot: int, who: int) -> float:
	var s := store_of(session)
	var pid := int((session.get(&"deeds") as Object).call(&"join_slot", slot))
	var p := num("affair", "stop_p", 0.5) + float(s.persons[pid].attributes[0] - 50) * num("affair", "stop_might", 0.005) - float(pole(s, who, &"bold")) * 0.002
	if ValleyRegard.of(session, slot) in (cfg("curfew", "pass_regards", []) as Array):
		p += num("affair", "stop_rank", 0.3)
	return clampf(p, 0.05, 0.95)


## The parcel changes hands: `slot` has its wares now (the law's stolen goods in the one ledger).
static func parcel_to(session: Object, slot: int, af: Dictionary) -> int:
	var law := ValleyLaw.of(session)
	law.cc(slot)
	var led := law.ledger(slot)
	var n := led.add_goods(slot, ValleyLaw.GOODS_ID, int(af["goods"]), {"stolen": true, "src": ValleyLaw.GOODS_SRC}) if led != null else 0
	af["goods"] = 0
	return n


## The syndicate's side of a parcel: `standing` for the slot, `heat` on the street.
static func syndicate(session: Object, slot: int, standing: int, heat: float) -> void:
	var c := ValleyLaw.of(session).cc(slot)
	if c == null:
		return
	if standing != 0:
		c.underworld.set_standing(slot, ValleyLaw.SYNDICATE, c.underworld.get_standing(slot, ValleyLaw.SYNDICATE) + standing)
	if heat != 0.0:
		c.underworld.set_syndicate_heat(ValleyLaw.SYNDICATE, clampf(float(c.underworld.get_syndicate(ValleyLaw.SYNDICATE).get("heat", 0.0)) + heat, 0.0, 0.7))


# ------------------------------------------------------------------ told: the bench, the reeve

## `slot` tells the law of the affair `af`; `how` "caught" (the watch has them), "shown" (he saw where it went) or "word".
## The case goes on ValleyCourt's docket; caught, they are held in the lock-up until the bench sits. Returns
## {ok, bench (the player judges himself), hear_at, case}.
static func report(session: Object, court: ValleyCourt, slot: int, af: Dictionary, how: String) -> Dictionary:
	var who := int(af["who"])
	var victim := int(af["victim"])
	var ch: Dictionary = (data().get("charges", {}) as Dictionary).get(String(af["kind"]), {})
	var s := store_of(session)
	var law := ValleyLaw.of(session)
	var now := now_of(session)
	var words := VoiceWords.fill(String(ch.get("words", "")), {"victim": s.display_name(victim) if victim != 0 else ""})
	var proof_of: Dictionary = cfg("reeve", "proof", {})
	var proof := int(proof_of.get(how, 45))
	if how != "caught" and ValleyRegard.of(session, slot) in (cfg("curfew", "pass_regards", []) as Array):
		proof += int(proof_of.get("word_rank", 25))
	var hear := now - posmod(now, DAY) + int(cfg("reeve", "hear_hour", 8)) * 60
	if hear <= now:
		hear += DAY
	var bench := bool(court.may_judge(slot).get("ok", false))
	var case := court.add_report(who, victim, words, String(ch.get("deed", "Theft")), int(ch.get("fine_cp", 25)), int(af["ev"]),
		{"proof": mini(proof, 95), "report_slot": slot, "hear_at": hear + (int(cfg("reeve", "seat_days", 2)) * DAY if bench else 0), "coin": int(af["coin"])})
	if case.is_empty():
		return {"ok": false}
	(state(session)["unknown"] as Array).erase(int(af["ev"]))
	if how == "caught":
		law.sentence_person(who, ValleyLaw.HELD, hear - now, {"charge": words})
	feel(session, who, slot, int(cfg("affair", "told_pm", -220)))
	for q: int in court.kin_of(who):
		feel(session, q, slot, int(cfg("affair", "kin_told_pm", -110)))
	if victim != 0:
		feel(session, victim, slot, int(cfg("affair", "victim_told_pm", 90)))
	# What the town can say of it afterwards: he accused them, and they know it.
	(session.get(&"deeds") as ValleyDeeds).record(slot, &"Accuse", {"victim": who, "observers": [], "subkind": "night"})
	return {"ok": true, "bench": bench, "hear_at": hear, "case": case, "charge": words}


## The reeve: who judges when no player does (the town's clerk, its noble, its priest; never a party or their kin). 0 when none.
static func reeve_of(session: Object, court: ValleyCourt, cs: Dictionary) -> int:
	var s := store_of(session)
	var ids: Array = s.persons.keys()
	ids.sort()
	var kin := court.kin_of(int(cs["accused"]))
	for role: String in ["role.official", "role.noble", "role.priest"]:
		for id: int in ids:
			var p: Dictionary = s.persons[id]
			if String(s.token(int(p.role))) == role and (int(p.flags) & E.P_ALIVE) != 0 and (int(p.flags) & (E.P_PLAYER | E.P_OUTLAW)) == 0 \
					and not id in kin and id != int(cs["accused"]) and id != int(cs["plaintiff"]):
				return id
	return 0


## What the reeve gives: freedom, a fine or the stocks. Never gaol: only a player sends a neighbour there.
static func reeve_verdict(cs: Dictionary, purse: int, fine: int) -> String:
	var proof := int(cs.get("proof", 45))
	if proof < int(cfg("reeve", "guilty_from", 50)):
		return "acquit"
	return "stocks" if proof >= int(cfg("reeve", "stocks_from", 80)) or purse < fine else "fine"


## Hears every reported case whose hour has come and that nobody has judged. Returns [{line, verdict, name, slot, until}].
static func hear_due(session: Object, court: ValleyCourt) -> Array:
	var out: Array = []
	if planted_no_reeve or court.get(&"day") != null:            # the people lane's court day has its own reeve
		return out
	var t := court.town(court._sid())
	var now := now_of(session)
	for cs: Dictionary in (t["docket"] as Array).duplicate():
		if not cs.has("hear_at") or now < int(cs["hear_at"]):
			continue
		(t["docket"] as Array).erase(cs)
		var judge := reeve_of(session, court, cs)
		if judge == 0 or not court._alive_resident(store_of(session), int(cs["accused"])):
			ValleyLaw.of(session).end_sentence_of(int(cs["accused"]))
			continue
		out.append(_judge(session, court, t, cs, judge, now))
	return out


static func _judge(session: Object, court: ValleyCourt, t: Dictionary, cs: Dictionary, judge: int, now: int) -> Dictionary:
	var s := store_of(session)
	var law := ValleyLaw.of(session)
	var who := int(cs["accused"])
	var tm := court.terms(cs)
	var v := reeve_verdict(cs, int(tm["purse"]), int(tm["fine"]))
	var args := {"judge": s.display_name(judge), "name": String(cs["name"]), "charge": String(cs["charge"]), "fine": int(tm["fine"]), "hours": int(tm["hours"]), "until": ""}
	law.end_sentence_of(who)
	var kin := court.kin_of(who)
	var ev := _deed(session, {"acquit": "Free", "fine": "Accuse", "stocks": "Imprison"}[v], judge, who, kin.slice(0, 8), [0, E.DF_PUBLIC if v == "stocks" else 0], "court_" + v)
	if v == "stocks":
		var rec := law.sentence_person(who, ValleyLaw.STOCKS, int(tm["hours"]) * 60, {"charge": String(cs["charge"]), "judge": judge})
		args["until"] = when(int(rec["until"]))
	elif v == "fine":
		move_coin(session, who, int(cs["plaintiff"]), int(tm["fine"]))
	if int(cs["plaintiff"]) != 0:
		s.nudge_rel(int(cs["plaintiff"]), judge, int((ValleyCourt.cfg().get("plaintiff_pm", {}) as Dictionary).get(v, 0)), 2)
	var roll: Array = t["roll"]
	roll.append({"tick": now, "name": String(cs["name"]), "charge": String(cs["charge"]), "verdict": word("roll_" + ("free" if v == "acquit" else v), args), "judge_slot": -1})
	while roll.size() > int(ValleyCourt.cfg().get("roll_keep", 12)):
		roll.remove_at(0)
	on_verdict(session, cs, v)
	return {"line": word("verdict_" + ("free" if v == "acquit" else v), args), "verdict": v, "name": String(cs["name"]), "slot": int(cs.get("report_slot", -1)), "event": ev, "person": who}


## A reported case was judged (by the reeve, or by the player at the bench: ValleyCourt.judge): what was stolen goes back
## to whom it was taken from when guilt was found, and the guilty one stays at home for a while.
static func on_verdict(session: Object, cs: Dictionary, verdict: String) -> void:
	if not cs.has("report_slot") or verdict in FREE:
		return
	(state(session)["done"] as Dictionary)[str(int(cs["accused"]))] = now_of(session)
	if int(cs.get("coin", 0)) > 0 and int(cs["plaintiff"]) != 0:
		move_coin(session, int(cs["accused"]), int(cs["plaintiff"]), int(cs["coin"]))
