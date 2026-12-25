class_name ValleyNight
extends RefCounted
## Cloud X, the night (docs/cloud/x/night.md): the rules. The curfew the town proclaims and what it costs to be out in it,
## the one theft or parcel a night may hold, and how what is told of it becomes a case for the bench (ValleyCourt). The walked
## town (who comes, who walks, the cards) is ValleyNightLife; who is under a sentence is ValleyLaw.sentenced.
##
## Bounded (docs/VISION.md 2.1): a curfew stands `nights` nights and none is proclaimed for `gap_days` after; one stop a
## night; at most one affair a night, never two nights running; coin moves between purses that exist (the keeper's, the
## thief's, the player's); whom the bench sentenced keeps his hands to himself for `rest_days`.
##
## State: ValleyCourt.state_of(session)["night"], saved with the court (CRIM valley_court, optional):
##   curfew {reason, at, until}, curfew_over (tick), slots {slot: {stop, word, bell, knows {...}, news [...]}}, rolled (night), on,
##   last (night of the last affair), affair {...}, unknown [store deed ids nobody told of], done {person: tick sentenced}
## Per player slot where a slot acts; no singletons. The one roll of a night is a counter draw (RealmRng), the answers of
## a watchman or a thief hash the night, so asking again is no new throw.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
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

static var _data: Dictionary = {}


static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = (raw as Dictionary) if raw is Dictionary else {"words": {}}
	zzt = LoadTrace.zz(zzt, "valley_night.gd data:36")
	return _data


static func cfg(part: String, key: String, dflt: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	return (data().get(part, {}) as Dictionary).get(key, dflt)


static func num(part: String, key: String, dflt: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float(cfg(part, key, dflt))


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Variant = (data().get("words", {}) as Dictionary).get(key, key)
	zzt = LoadTrace.zz(zzt, "valley_night.gd word:49")
	return VoiceWords.fill(String(w), args)


static func state(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_night.gd state:55")
	var st := ValleyCourt.state_of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd state:56")
	if not st.get("night") is Dictionary or (st["night"] as Dictionary).is_empty():
		st["night"] = {"curfew": {}, "curfew_over": -1, "slots": {}, "rolled": -1, "on": false, "last": -1, "affair": {}, "unknown": [], "done": {}}
	zzt = LoadTrace.zz(zzt, "valley_night.gd state:58")
	return st["night"]


static func slot_of(session: Object, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sl: Dictionary = state(session)["slots"]
	zzt = LoadTrace.zz(zzt, "valley_night.gd slot_of:63")
	if not sl.has(str(slot)):
		sl[str(slot)] = {"stop": -1, "word": -1, "bell": -1, "knows": {}}
	zzt = LoadTrace.zz(zzt, "valley_night.gd slot_of:65")
	return sl[str(slot)]


static func now_of(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var ch: Variant = session.get(&"chronicle") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_night.gd now_of:70")
	return int((ch as Object).call(&"get_tick")) if ch is Object and ch != null else 0


static func store_of(session: Object) -> Object:
	var zzt := Time.get_ticks_usec()
	var d: Variant = session.get(&"deeds") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_night.gd store_of:75")
	return (d as Object).call(&"ensure") if d is Object and d != null else null


## The number of the night the minute `t` belongs to (noon to noon).
static func night_of(t: int) -> int:
	var zzt := Time.get_ticks_usec()
	return ValleyRankVerbs.night_of(t)


static func date(tick: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "d" + _ChronicleFormat.format_calendar_tick(tick).get_slice(",", 0).substr(1) if tick >= 0 else ""


static func clock(hour: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "%02d:00" % posmod(hour, 24)


static func when(tick: int) -> String:
	var zzt := Time.get_ticks_usec()
	return word("until", {"hour": "%02d:%02d" % [posmod(tick, DAY) / 60, posmod(tick, 60)], "day": date(tick)})


# ------------------------------------------------------------------ the curfew

## The hours of a curfew: the town rhythm's own (the bell and the taverns keep them too).
static func from_hour() -> int:
	var zzt := Time.get_ticks_usec()
	return int((TownRhythm.doc().get("curfew", {}) as Dictionary).get("from", 21))


static func until_hour() -> int:
	var zzt := Time.get_ticks_usec()
	return int((TownRhythm.doc().get("curfew", {}) as Dictionary).get("until", 6))


## Whether a curfew stands in the walked town at the minute `t` (by day too: it stands until its last morning).
static func stands(session: Object, t := -1) -> bool:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = state(session).get("curfew", {})
	zzt = LoadTrace.zz(zzt, "valley_night.gd stands:109")
	if c.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_night.gd stands:111")
	return t >= int(c["at"]) and t < int(c["until"]) if t >= 0 else now_of(session) < int(c["until"])      # (the Chronicle's tick lags the clock on the wall)


## Whether the minute `t` is one of its nights' hours and the hour of grace is over.
static func in_hours(session: Object, t: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = state(session).get("curfew", {})
	zzt = LoadTrace.zz(zzt, "valley_night.gd in_hours:117")
	if not stands(session, t) or t < int(c["at"]) + int(cfg("curfew", "grace_min", 60)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_night.gd in_hours:119")
	var h := posmod(t, DAY) / 60
	zzt = LoadTrace.zz(zzt, "valley_night.gd in_hours:120")
	return h >= from_hour() or h < until_hour()


## One look at the town's troubles (`reasons`: TownPressure tokens): lifts a curfew that has run, proclaims one that is due.
## Returns {event: "proclaimed" | "lifted", text, title} or {}.
static func step_curfew(session: Object, reasons: Array, now: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not bool(cfg("curfew", "enabled", true)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:128")
	var st := state(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:129")
	var c: Dictionary = st["curfew"]
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:130")
	if not c.is_empty():
		if now < int(c["until"]):
			return {}
		st["curfew"] = {}
		st["curfew_over"] = int(c["until"])
		return {"event": "lifted", "text": word("lifted"), "title": word("procl_title")}
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:136")
	var why := ""
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:137")
	for r: Variant in reasons:
		if why == "" and r in (cfg("curfew", "reasons", []) as Array):
			why = String(r)
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:140")
	if why == "" or (int(st["curfew_over"]) >= 0 and now < int(st["curfew_over"]) + int(cfg("curfew", "gap_days", 7)) * DAY):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:142")
	var nights := maxi(1, int(cfg("curfew", "nights", 4)))
	# The night this very minute belongs to counts when its hours are still to come or running.
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:144")
	var h := posmod(now, DAY) / 60
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:145")
	var first_morning := (now / DAY + (0 if h < until_hour() else 1)) * DAY + until_hour() * 60
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:146")
	var until := first_morning + (nights - 1) * DAY
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:147")
	st["curfew"] = {"reason": why, "at": now, "until": until}
	zzt = LoadTrace.zz(zzt, "valley_night.gd step_curfew:148")
	return {"event": "proclaimed", "title": word("procl_title"), "text": proclamation(session)}


## What is nailed to the board: from when to when, how many nights, when it ends.
static func proclamation(session: Object) -> String:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = state(session)["curfew"]
	zzt = LoadTrace.zz(zzt, "valley_night.gd proclamation:154")
	if c.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_night.gd proclamation:156")
	var s := store_of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd proclamation:157")
	var names: Dictionary = s.get(&"town_names") if s != null and s.get(&"town_names") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_night.gd proclamation:158")
	var ruler := String(names.get("ruler", ""))
	zzt = LoadTrace.zz(zzt, "valley_night.gd proclamation:159")
	var nights := (int(c["until"]) - int(c["at"]) + DAY - 1) / DAY
	zzt = LoadTrace.zz(zzt, "valley_night.gd proclamation:160")
	return word("procl", {"ruler": ruler if ruler != "" else ScreenWords.w("valley.night.the_watch"), "why": word("why_" + String(c["reason"])), "town": String(names.get("settlement", ScreenWords.w("valley.night.the_town"))),
		"from": clock(from_hour()), "until": clock(until_hour()), "nights": maxi(1, nights), "last": date(int(c["until"]))})


## The slot had his one stop tonight.
static func stopped(session: Object, slot: int, t: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(slot_of(session, slot)["stop"]) == night_of(t)


static func mark_stopped(session: Object, slot: int, t: int) -> void:
	var zzt := Time.get_ticks_usec()
	slot_of(session, slot)["stop"] = night_of(t)


static func pole(s: Object, person: int, name: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	return E.pole(s.persons[person].traits, name) if s != null and s.persons.has(person) else 0


## The chance that a watchman takes a reason: his opinion, the slot's presence and charm, whether he knows the face.
static func reason_p(session: Object, slot: int, guard: int) -> float:
	var zzt := Time.get_ticks_usec()
	var s := store_of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd reason_p:180")
	var law := ValleyLaw.of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd reason_p:181")
	var pid := int((session.get(&"deeds") as Object).call(&"person_of", slot))
	zzt = LoadTrace.zz(zzt, "valley_night.gd reason_p:182")
	if s == null or law == null or not s.persons.has(pid):
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_night.gd reason_p:184")
	var p := num("curfew", "reason_p", 0.4) + float(s.persons[pid].attributes[3]) * num("curfew", "reason_presence", 0.004) \
		+ float(s.opinion(guard, pid)) * num("curfew", "reason_opinion", 0.0025) / 10.0
	zzt = LoadTrace.zz(zzt, "valley_night.gd reason_p:186")
	p += law._fx(slot, "charm.persuade_add", 0.0)
	zzt = LoadTrace.zz(zzt, "valley_night.gd reason_p:187")
	if ValleyRegard.of(session, slot) in (cfg("curfew", "known_regards", []) as Array):
		p += num("curfew", "reason_known", 0.2)
	zzt = LoadTrace.zz(zzt, "valley_night.gd reason_p:189")
	if law.disguised(slot):
		p += num("curfew", "reason_hood", -0.25)
	zzt = LoadTrace.zz(zzt, "valley_night.gd reason_p:191")
	return clampf(p, 0.05, 0.95)


static func bribe_p(session: Object, guard: int) -> float:
	var zzt := Time.get_ticks_usec()
	var s := store_of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd bribe_p:196")
	return clampf(num("curfew", "bribe_p", 0.7) - float(pole(s, guard, &"honest")) * num("curfew", "bribe_honest", 0.008)
		+ float(pole(s, guard, &"greedy")) * num("curfew", "bribe_greedy", 0.004), 0.05, 0.95)


## A throw that is the same however often it is asked within a night.
static func throw(session: Object, night: int, who: int, slot: int, what: String) -> float:
	var zzt := Time.get_ticks_usec()
	return Rng.Local.new(int(session.get(&"world_seed")) * 131 + night * 7919 + who * 31 + slot * 17 + what.hash()).unit()


## Work a watchman takes for an answer: a day's paid shift anywhere, or a watch stood or a guard's shift on this day or night.
static func worked_today(session: Object, slot: int, t: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var ls := ValleySkillLessons.of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd worked_today:208")
	if ls != null and not bool(ls.bound_check(slot, "shift").get("ok", true)):
		return true
	zzt = LoadTrace.zz(zzt, "valley_night.gd worked_today:210")
	var rv := ValleyRankVerbs.of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd worked_today:211")
	if rv == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_night.gd worked_today:213")
	var last: Dictionary = rv.slot_state(slot).get("last_day", {})
	zzt = LoadTrace.zz(zzt, "valley_night.gd worked_today:214")
	return int(last.get("watch_shift", -9)) >= t / DAY - (1 if posmod(t, DAY) < DAY / 2 else 0) or int(last.get("volunteer_watch", -9)) == night_of(t)


# ------------------------------------------------------------------ the night's affair

## Whether this night holds an affair (one roll a night; never two nights running; after `dry_nights` without one, yes).
static func affair_tonight(session: Object, t: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var st := state(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd affair_tonight:222")
	var n := night_of(t)
	zzt = LoadTrace.zz(zzt, "valley_night.gd affair_tonight:223")
	if not bool(cfg("affair", "enabled", true)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_night.gd affair_tonight:225")
	if int(st["rolled"]) != n:
		st["rolled"] = n
		if int(st["last"]) < 0:
			st["last"] = n - 2          # a journey's first night out: like any other
		var gap := n - int(st["last"])
		var draw := RealmRng.draw_f01(int(session.get(&"world_seed")), 1, RealmRng.STREAM_PPL_SCHEDULE, n, SALT_ROLL)
		st["on"] = gap > 1 and (draw < num("affair", "chance", 0.4) or gap > int(cfg("affair", "dry_nights", 3)))
	zzt = LoadTrace.zz(zzt, "valley_night.gd affair_tonight:232")
	return bool(st["on"]) and int(st["last"]) != n


## Who goes out tonight, from `pool` (Person ids at home): the dishonest and the poor first, not always the same one, and
## nobody the bench has just had. 0 when nobody would.
static func who_goes(session: Object, pool: Array, t: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := store_of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd who_goes:239")
	var st := state(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd who_goes:240")
	var best := 0
	zzt = LoadTrace.zz(zzt, "valley_night.gd who_goes:241")
	var bs := -INF
	zzt = LoadTrace.zz(zzt, "valley_night.gd who_goes:242")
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
	zzt = LoadTrace.zz(zzt, "valley_night.gd who_goes:253")
	return best


## What a keeper's till gives a thief: a share, bounded, never more than there is.
static func take_of(s: Object, victim: int) -> int:
	var zzt := Time.get_ticks_usec()
	var till := int(s.persons[victim].wealth) / E.FX_ONE
	zzt = LoadTrace.zz(zzt, "valley_night.gd take_of:259")
	return mini(till, clampi(till / maxi(1, int(cfg("affair", "theft_share", 6))), int(cfg("affair", "theft_min_cp", 5)), int(cfg("affair", "theft_max_cp", 24))))


## Opens the night's affair: `kind` "theft" or "parcel", by `who`; `victim` the keeper stolen from (0 for a parcel).
static func open_affair(session: Object, kind: String, who: int, victim: int, t: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := state(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd open_affair:265")
	var n := night_of(t)
	zzt = LoadTrace.zz(zzt, "valley_night.gd open_affair:266")
	st["last"] = n
	zzt = LoadTrace.zz(zzt, "valley_night.gd open_affair:267")
	st["affair"] = {"night": n, "kind": kind, "who": who, "victim": victim, "coin": 0, "goods": int(cfg("affair", "parcel_goods", 2)) if kind == "parcel" else 0,
		"ev": 0, "step": "go", "end": "", "hidden": false, "seen": {}}
	zzt = LoadTrace.zz(zzt, "valley_night.gd open_affair:269")
	return st["affair"]


## The till is emptied: the coin goes from the keeper's purse to the thief's (the store's own Theft), and nobody knows who.
static func do_theft(session: Object, af: Dictionary, witnesses: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var s := store_of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd do_theft:275")
	var coin := take_of(s, int(af["victim"]))
	zzt = LoadTrace.zz(zzt, "valley_night.gd do_theft:276")
	af["coin"] = coin
	zzt = LoadTrace.zz(zzt, "valley_night.gd do_theft:277")
	af["ev"] = _deed(session, "Theft", int(af["who"]), int(af["victim"]), witnesses, [coin, E.DF_UNSEEN_BY_VICTIM], "night")  # l10n: ok (a deed's kind in the rules)
	zzt = LoadTrace.zz(zzt, "valley_night.gd do_theft:278")
	var u: Array = state(session)["unknown"]
	zzt = LoadTrace.zz(zzt, "valley_night.gd do_theft:279")
	u.append(int(af["ev"]))
	zzt = LoadTrace.zz(zzt, "valley_night.gd do_theft:280")
	while u.size() > UNKNOWN_KEEP:
		u.remove_at(0)


## A deed of one of the town's own people in the store. Returns its event.
static func _deed(session: Object, kind: String, agent: int, target: int, witnesses: Array, payload: Array, subkind: String) -> int:
	var zzt := Time.get_ticks_usec()
	var d: ValleyDeeds = session.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_night.gd _deed:287")
	var s: Object = d.ensure()
	zzt = LoadTrace.zz(zzt, "valley_night.gd _deed:288")
	d.sync()
	zzt = LoadTrace.zz(zzt, "valley_night.gd _deed:289")
	s.submit_deed(CrimeWitness.deed(kind, agent, [target] if target != 0 else [], int(s.venue), 0.6, witnesses, 2 if not witnesses.is_empty() else 1, payload, -1, subkind))
	zzt = LoadTrace.zz(zzt, "valley_night.gd _deed:290")
	s.advance_ticks(0)
	zzt = LoadTrace.zz(zzt, "valley_night.gd _deed:291")
	return d._last_deed_event(agent, E.deed_kind(StringName(kind)))


## ValleyCourt.docket: a deed nobody told of is no case.
static func unknown_deed(session: Object, ev: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return session != null and ev in (state(session)["unknown"] as Array)


## Moves `cp` from one townsman's purse to another's (0: nobody's).
static func move_coin(session: Object, from: int, to: int, cp: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := store_of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd move_coin:302")
	var n := mini(cp, int(s.persons[from].wealth) / E.FX_ONE) if from != 0 else cp
	zzt = LoadTrace.zz(zzt, "valley_night.gd move_coin:303")
	if n <= 0:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_night.gd move_coin:305")
	for side: Array in [[from, -n], [to, n]]:
		if int(side[0]) != 0 and s.persons.has(int(side[0])):
			s.persons[int(side[0])].wealth = int(s.persons[int(side[0])].wealth) + int(side[1]) * E.FX_ONE
			s._touch("persons", int(side[0]))
	zzt = LoadTrace.zz(zzt, "valley_night.gd move_coin:309")
	return n


static func feel(session: Object, from: int, slot: int, pm: int) -> void:
	var zzt := Time.get_ticks_usec()
	var pid := int((session.get(&"deeds") as Object).call(&"join_slot", slot))
	zzt = LoadTrace.zz(zzt, "valley_night.gd feel:314")
	store_of(session).nudge_rel(from, pid, pm, 2)


## Whether they give in when told to stop: might, the rank shown.
static func stop_p(session: Object, slot: int, who: int) -> float:
	var zzt := Time.get_ticks_usec()
	var s := store_of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd stop_p:320")
	var pid := int((session.get(&"deeds") as Object).call(&"join_slot", slot))
	zzt = LoadTrace.zz(zzt, "valley_night.gd stop_p:321")
	var p := num("affair", "stop_p", 0.5) + float(s.persons[pid].attributes[0] - 50) * num("affair", "stop_might", 0.005) - float(pole(s, who, &"bold")) * 0.002
	zzt = LoadTrace.zz(zzt, "valley_night.gd stop_p:322")
	if ValleyRegard.of(session, slot) in (cfg("curfew", "pass_regards", []) as Array):
		p += num("affair", "stop_rank", 0.3)
	zzt = LoadTrace.zz(zzt, "valley_night.gd stop_p:324")
	return clampf(p, 0.05, 0.95)


## The parcel changes hands: `slot` has its wares now (the law's stolen goods in the one ledger).
static func parcel_to(session: Object, slot: int, af: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var law := ValleyLaw.of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd parcel_to:330")
	law.cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_night.gd parcel_to:331")
	var led := law.ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_night.gd parcel_to:332")
	var n := led.add_goods(slot, ValleyLaw.GOODS_ID, int(af["goods"]), {"stolen": true, "src": ValleyLaw.GOODS_SRC}) if led != null else 0
	zzt = LoadTrace.zz(zzt, "valley_night.gd parcel_to:333")
	af["goods"] = 0
	zzt = LoadTrace.zz(zzt, "valley_night.gd parcel_to:334")
	return n


## The syndicate's side of a parcel: `standing` for the slot, `heat` on the street.
static func syndicate(session: Object, slot: int, standing: int, heat: float) -> void:
	var zzt := Time.get_ticks_usec()
	var c := ValleyLaw.of(session).cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_night.gd syndicate:340")
	if c == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_night.gd syndicate:342")
	if standing != 0:
		c.underworld.set_standing(slot, ValleyLaw.SYNDICATE, c.underworld.get_standing(slot, ValleyLaw.SYNDICATE) + standing)
	zzt = LoadTrace.zz(zzt, "valley_night.gd syndicate:344")
	if heat != 0.0:
		c.underworld.set_syndicate_heat(ValleyLaw.SYNDICATE, clampf(float(c.underworld.get_syndicate(ValleyLaw.SYNDICATE).get("heat", 0.0)) + heat, 0.0, 0.7))


# ------------------------------------------------------------------ told: the bench

## `slot` tells the law of the affair `af`; `how` "caught" (the watch has them), "shown" (he saw where it went) or "word".
## The case goes on ValleyCourt's docket; caught, the law's record holds them until the bench opens. Returns
## {ok, bench (the player judges himself), until, case, charge}.
static func report(session: Object, court: ValleyCourt, slot: int, af: Dictionary, how: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var who := int(af["who"])
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:355")
	var victim := int(af["victim"])
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:356")
	var ch: Dictionary = (data().get("charges", {}) as Dictionary).get(String(af["kind"]), {})
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:357")
	var s := store_of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:358")
	var law := ValleyLaw.of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:359")
	var now := now_of(session)
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:360")
	var words := VoiceWords.fill(String(ch.get("words", "")), {"victim": s.display_name(victim) if victim != 0 else ""})
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:361")
	var proof_of: Dictionary = cfg("told", "proof", {})
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:362")
	var proof := int(proof_of.get(how, 45))
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:363")
	if how != "caught" and ValleyRegard.of(session, slot) in (cfg("curfew", "pass_regards", []) as Array):
		proof += int(proof_of.get("word_rank", 25))
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:365")
	var hear := now - posmod(now, DAY) + int(cfg("told", "hold_until_hour", 8)) * 60
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:366")
	if hear <= now:
		hear += DAY
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:368")
	var bench := bool(court.may_judge(slot).get("ok", false))
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:369")
	var case := court.add_report(who, victim, words, String(ch.get("deed", "Theft")), int(ch.get("fine_cp", 25)), int(af["ev"]),  # l10n: ok (a deed's kind in the rules)
		{"proof": mini(proof, 95), "report_slot": slot, "coin": int(af["coin"])})
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:371")
	if case.is_empty():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:373")
	(state(session)["unknown"] as Array).erase(int(af["ev"]))
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:374")
	if how == "caught":
		law.sentence_person(who, ValleyLaw.HELD, hear - now, {"charge": words})
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:376")
	feel(session, who, slot, int(cfg("affair", "told_pm", -220)))
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:377")
	for q: int in court.kin_of(who):
		feel(session, q, slot, int(cfg("affair", "kin_told_pm", -110)))
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:379")
	if victim != 0:
		feel(session, victim, slot, int(cfg("affair", "victim_told_pm", 90)))
	# What the town can say of it afterwards: he accused them, and they know it.
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:382")
	(session.get(&"deeds") as ValleyDeeds).record(slot, &"Accuse", {"victim": who, "observers": [], "subkind": "night"})
	zzt = LoadTrace.zz(zzt, "valley_night.gd report:383")
	return {"ok": true, "bench": bench, "until": hear, "case": case, "charge": words}


## A reported case was judged (ValleyCourt.judge; `judge_slot` the player who judged, -1 the town's reeve). Guilt found, what was
## stolen goes back to whom it was taken from, the keeper thanks the one who told with a part of it, and the guilty one
## keeps his hands to himself for a while. Who told is told either way (`take_news`).
static func on_verdict(session: Object, cs: Dictionary, verdict: String, judge_slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not cs.has("report_slot"):
		return
	zzt = LoadTrace.zz(zzt, "valley_night.gd on_verdict:392")
	var slot := int(cs["report_slot"])
	zzt = LoadTrace.zz(zzt, "valley_night.gd on_verdict:393")
	var victim := int(cs["plaintiff"])
	zzt = LoadTrace.zz(zzt, "valley_night.gd on_verdict:394")
	var got := 0
	zzt = LoadTrace.zz(zzt, "valley_night.gd on_verdict:395")
	if not verdict in FREE:
		(state(session)["done"] as Dictionary)[str(int(cs["accused"]))] = now_of(session)
		var back := move_coin(session, int(cs["accused"]), victim, int(cs.get("coin", 0))) if victim != 0 and int(cs.get("coin", 0)) > 0 else 0
		if back > 0 and judge_slot != slot:
			got = move_coin(session, victim, 0, maxi(1, back * int(cfg("affair", "reward_bp", 2500)) / 10000))
			ValleyLaw.of(session).pay(slot, got)
	zzt = LoadTrace.zz(zzt, "valley_night.gd on_verdict:401")
	if judge_slot == slot:
		return                                  # he has just said it himself
	zzt = LoadTrace.zz(zzt, "valley_night.gd on_verdict:403")
	var line := word("told_" + ("free" if verdict in FREE else "guilty"), {"name": String(cs["name"]), "charge": String(cs["charge"])})
	zzt = LoadTrace.zz(zzt, "valley_night.gd on_verdict:404")
	if got > 0:
		line += " " + word("reward", {"victim": store_of(session).display_name(victim), "reward": got})
	zzt = LoadTrace.zz(zzt, "valley_night.gd on_verdict:406")
	(slot_of(session, slot).get_or_add("news", []) as Array).append(line)


## The lines waiting for `slot`, each once.
static func take_news(session: Object, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = slot_of(session, slot).get("news", [])
	zzt = LoadTrace.zz(zzt, "valley_night.gd take_news:412")
	slot_of(session, slot)["news"] = []
	zzt = LoadTrace.zz(zzt, "valley_night.gd take_news:413")
	return out
