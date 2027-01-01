class_name RealmNews
extends RefCounted
## Cloud PR (the lead, 1 January: what politics changes must be seen and heard). One reader of the Chronicle's events for the four acts of politics,
## so that the herald, the crier, the clerk at the hall and whoever one meets on the road speak of the same thing and agree how it came about:
##   a lord killed      a ruler gone and how (died | slain | battle | gallows | coup | claim | voted), a lesser lord (lord_slain | lord_fell | lord_hanged)
##   an heir married    wed (an heir or ruler of this realm) | pact (two realms bound by it)
##   a petition         heard | unheard: a town that stood before its granary, and what its ruler did (EK_RIOT)
##                      motion_passed | motion_failed: what was put before the home town's council; the hall and the town have words of their own
##                      for it (ValleyCouncil), so these are for the road alone
##   a claim pressed    crisis (a rival at a succession) | blood (another realm claims ours by descent)
## Words: data/surfacing/realm_news.json, or a theme's own themes/<theme>/realm/news.json. Pure reads; no draws; nothing is saved.
## A secret event is never read. A lord who dies in bed is no news of state: the town's own talk has it.

const _Enums := preload("res://people/people_enums.gd")

const DEFAULT := "surfacing/realm_news.json"
const THEME_REL := "themes/%s/realm/news.json"
const DAY := 1440
const BACK := 4000                    # events looked at, at most: some weeks of a busy world
const STEP := 120
const FLOOR := 0.19                   # the Chronicle's weight of the least of them (a town heard); what is under it is not even put into words
const T_PERSON := 1                   # an actor's `type` (chronicle/src/ids.h)
const T_REALM := 5
const HIGH := 0.35                    # the Chronicle's weight of a wedding of a ruler or an heir, and of a lord killed by somebody
const RIOT := 64
const RIOT_HEARD := 2
const RIOT_UNHEARD := 3
const INHERITANCE := "Inheritance"
const UNION := "UNION"
## The gravest first: where there is room for one thing only, it is this one.
const ORDER: Array[String] = ["slain", "gallows", "battle", "coup", "claim", "voted", "died", "crisis", "blood", "lord_slain", "lord_hanged", "lord_fell", "pact", "wed", "unheard", "heard", "motion_passed", "motion_failed"]
const MATTERS: Array[String] = ["Succession", "SuccessionCrisis", "Execution", "FellInBattle", "Death", "Married", "MarriagePact", "Inheritance", "Riot"]
const THRONE: Array[String] = ["died", "slain", "battle", "gallows", "coup", "claim", "voted"]

static var _rx := {}  # op_lint: static ok, compiled patterns
static var _docs := {}  # op_lint: static ok, words read once a theme


static func doc(session: Object) -> Dictionary:
	var theme := String(session.get(&"theme_id")) if session != null and session.get(&"theme_id") != null else "fantasy"      # theme-lint: ok (the theme of a session without one, as RealmWatch._texts)
	if not _docs.has(theme):
		var d: Variant = DataRoot.load_json(THEME_REL % theme)
		if not (d is Dictionary):
			d = DataRoot.load_json(DEFAULT)
		_docs[theme] = d if d is Dictionary else {}
	return _docs[theme]


## What politics did to the realm that holds the town `sid` in the last `days` days, the gravest first.
static func of(session: Object, sid: int, days: int) -> Array:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	if sid == 0 or not (ch is Object) or ch == null or not (ch as Object).has_method(&"events_since"):
		return []
	var setl := {}
	for s: Dictionary in (ch as Object).call(&"get_settlements"):
		setl[int(s["id"])] = s
	RealmWatch.name_towns(session, setl)
	var realm := int((setl.get(sid, {}) as Dictionary).get("owner", 0))
	return of_realm(ch, realm, setl, days) + _council(session, sid, int((ch as Object).call(&"get_tick")), days)


static func _council(session: Object, sid: int, now: int, days: int) -> Array:
	var out: Array = []
	var c := ValleyCouncil.of(session)
	if c == null or sid != int(session.get(&"active_settlement_id")):
		return out
	for o: Dictionary in c.last_outcomes():
		var ago := now / DAY - int(o.get("day", -999999))
		if String(o.get("kind", "")) == "sitting" and ago >= 0 and ago <= days:
			out.push_front({"what": "motion_passed" if bool(o["passed"]) else "motion_failed", "event": -int(o["seq"]), "tick": int(o["day"]) * DAY, "days": ago, "place": sid,
				"by_player": 0, "vars": {"place": c.place_name(), "title": String(o["title"]), "realm": c.realm_name(String(o["faction_id"]))}})
	return out


static func of_realm(ch: Object, realm: int, setl: Dictionary, days: int) -> Array:
	if realm == 0:
		return []
	# From the end backwards, in growing steps, until the days asked for are covered (and one more: what a thing was caused by): three days of a
	# busy world are some dozens of events, and each one read is put into words.
	var total := int(ch.call(&"event_count"))
	var since := int(ch.call(&"get_tick")) - (days + 1) * DAY
	var evs: Array = []
	var step := STEP
	while true:
		evs = ch.call(&"events_since", maxi(0, total - step), FLOOR, false)
		if step >= mini(total, BACK) or (not evs.is_empty() and int((evs[0] as Dictionary)["tick"]) < since):
			break
		step *= 3
	if not evs.any(func(e: Dictionary) -> bool: return int(e["tick"]) >= since and MATTERS.has(_kind(e))):
		return []                                  # most days: nothing of state, and nothing more is asked
	var names := {}
	for r: Dictionary in ch.call(&"get_realms"):
		names[int(r["id"])] = String(r["name"])
	var players: Array[int] = []
	if ch.has_method(&"players"):
		for p: Dictionary in ch.call(&"players"):
			players.append(int(p.get("person", 0)))
	var because := func(id: int) -> int:
		var chain: Array = ch.call(&"why_events", id) if ch.has_method(&"why_events") else []
		return int((chain[1] as Dictionary)["id"]) if chain.size() > 1 else 0
	return pick(evs, realm, int(ch.call(&"get_tick")), days, names, setl, players, because)


## `evs` as Chronicle.events_since gives them, oldest first; `because`: event id -> the id of its first cause (0: none).
## [{what, event, tick, days, by_player (a person id, 0: nobody's doing but the world's), vars}]
static func pick(evs: Array, realm: int, now: int, days: int, names: Dictionary, setl: Dictionary, players: Array[int], because: Callable) -> Array:
	var out: Array = []
	var by_id := {}
	var gone := {}                                 # who lost a throne: their death is told with it, not beside it
	var killed := {}                               # who died by somebody's hand -> that event
	var bound := {}                                # whose wedding is told as a pact
	for e: Dictionary in evs:
		by_id[int(e["id"])] = e
	for e: Dictionary in evs:
		var acts := _ids(e)
		match _kind(e):
			"Succession":
				if acts.size() > 2:
					gone[acts[2]] = true
			"Death":
				if _people(e).size() > 1:
					killed[acts[0]] = e
			"MarriagePact":
				for i in range(2, acts.size()):
					bound[acts[i]] = int(e["tick"])
	for i in range(evs.size() - 1, -1, -1):
		var e: Dictionary = evs[i]
		if now - int(e["tick"]) > days * DAY:
			break
		if bool(e.get("secret", false)):
			continue
		var acts := _ids(e)
		var v := {"realm": String(names.get(realm, "")), "place": String((setl.get(int(e.get("place", 0)), {}) as Dictionary).get("name", ""))}
		var what := ""
		var by := 0
		match _kind(e):
			"Succession":
				if acts.size() > 2 and acts[0] == realm:
					var cause: Dictionary = by_id.get(int(because.call(int(e["id"]))), {})
					what = how_of(e, cause)
					if killed.has(acts[2]) and what in ["died", "claim"]:      # the crown in blood: the claimant sits there because the old one was killed
						cause = killed[acts[2]]
						what = "slain"
					var m := _throne(String(e["text"]))
					v["ruler"] = String(m.get("new", ""))
					v["old"] = String(m.get("old", ""))
					by = _player_in(acts.slice(1, 2) + acts.slice(3) + (_ids(cause).slice(1) if what == "slain" else []), players)
					if acts[1] in players:
						what = ""                         # he knows that he rules
			"SuccessionCrisis":
				if acts.size() > 1 and acts[1] == realm:
					what = "crisis"
					v["who"] = _cut(String(e["text"]), "^CRISIS\\s+(?<a>.+) disputes the succession in ").get("a", "")
					by = _player_in(acts.slice(0, 1), players)
			"Execution":
				if acts.size() > 1 and not gone.has(acts[0]) and _of_realm(e, realm):
					what = "lord_hanged"
					v.merge(_who(String(e["text"]), "^GALLOWS\\s+(?<a>.+) is hanged at .+ by order of (?<b>.+)$"))
			"FellInBattle":
				if acts.size() > 1 and not gone.has(acts[0]) and acts[1] == realm:
					what = "lord_fell"
					v.merge(_who(String(e["text"]), "^FALLEN\\s+(?<a>.+) \\(.+\\) falls leading the host of "))
			"Death":
				if acts.size() > 1 and not gone.has(acts[0]) and _people(e).size() > 1 and _of_realm(e, realm) and is_lord(String(e["text"])):
					what = "lord_slain"                   # somebody's hand was in it
					v.merge(_who(String(e["text"]), "^DEATH\\s+(?<a>.+) \\(.+\\) dies aged "))
					by = _player_in(acts.slice(1), players)
			"Married":
				if float(e.get("importance", 0.0)) >= HIGH - 0.001 and _of_realm(e, realm) and int(bound.get(acts[0], -1)) != int(e["tick"]):
					what = "wed"
					v.merge(_who(String(e["text"]), "^MARRIAGE\\s+(?<a>.+) weds (?<b>.+) at "))
					by = _player_in(acts, players)
			"MarriagePact":
				if acts.size() > 3 and realm in acts.slice(0, 2):
					what = "pact"
					v["other"] = String(names.get(acts[1] if acts[0] == realm else acts[0], ""))
					var w: Dictionary = by_id.get(int(because.call(int(e["id"]))), {})
					var m := _who(String(w.get("text", "")), "^MARRIAGE\\s+(?<a>.+) weds (?<b>.+) at ")
					v.merge(m)
					if not m.has("who"):
						what = ""
			INHERITANCE:
				if acts.size() > 2 and acts[1] == realm and not String(e["text"]).begins_with(UNION):
					what = "blood"
					v["other"] = String(names.get(acts[0], ""))
					v.merge(_who(String(e["text"]), " by the blood of (?<a>.+), child of (?<b>.+)$"))
			"Riot":
				if int((setl.get(int(e.get("place", 0)), {}) as Dictionary).get("owner", 0)) == realm and int(e.get("subkind", 0)) in [RIOT_HEARD, RIOT_UNHEARD]:
					what = "heard" if int(e["subkind"]) == RIOT_HEARD else "unheard"
					by = _player_in(acts, players)
		if what == "" or (THRONE.has(what) and (v["ruler"] == "" or v["old"] == "")):
			continue
		out.append({"what": what, "event": int(e["id"]), "tick": int(e["tick"]), "days": maxi(0, (now - int(e["tick"])) / DAY), "by_player": by, "place": int(e.get("place", 0)), "vars": v})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x := ORDER.find(String(a["what"]))
		var y := ORDER.find(String(b["what"]))
		return x < y if x != y else int(a["event"]) > int(b["event"]))
	# One throne: whoever sits on it now. Whoever sat there for a day in between is not told.
	var seen := false
	return out.filter(func(r: Dictionary) -> bool:
		if not THRONE.has(String(r["what"])):
			return true
		var newest := not out.any(func(o: Dictionary) -> bool: return THRONE.has(String(o["what"])) and int(o["event"]) > int(r["event"]))
		var keep := newest and not seen
		seen = seen or keep
		return keep)


## How a throne came to somebody else, out of the event and what it was caused by.
static func how_of(e: Dictionary, cause: Dictionary) -> String:
	match int(e.get("subkind", 0)):
		1: return "coup"
		2: return "claim"
		3: return "voted"
	match _kind(cause) if not cause.is_empty() else "":
		"FellInBattle": return "battle"
		"Execution": return "gallows"
		"Death": return "slain" if _people(cause).size() > 1 else "died"
	return "died"


## The Chronicle's own word for what the dead were: a captain of raiders or a shopkeeper is no lord.
static func is_lord(text: String) -> bool:
	var role := String(_cut(text, "^DEATH\\s+.+ \\((?<a>[a-z_ ]+)\\) dies").get("a", ""))
	return role in ["ruler", "heir", "noble", "governor", "official"]     # theme-lint: ok (Chronicle role tokens)


## One line for `row` from the pool `where` ("cried", "road", "court"); "" where the words have none. `n` picks among the ways to say it.
static func line(session: Object, where: String, row: Dictionary, n := 0) -> String:
	var pool: Variant = (doc(session).get(where, {}) as Dictionary).get(String(row["what"]), [])
	if pool is String:
		pool = [pool]
	if (pool as Array).is_empty():
		return ""
	var t := RealmWatch.fill(String((pool as Array)[posmod(n, (pool as Array).size())]), row["vars"])
	if int(row["by_player"]) != 0 and where != "cried":
		var more: Variant = (doc(session).get("his_hand", {}) as Dictionary).get(where, "")
		t += " " + String(more) if String(more) != "" else ""
	return t


## What whoever is met on the road says of it, or "": one matter at most and by some of them only. `told` ({event: how many have told him}, kept by
## the caller) gives each teller words of their own, and when those are spent nobody brings it up any more.
static func road_line(session: Object, sid: int, who: String, told := {}) -> String:
	var rule: Dictionary = doc(session).get("rule", {})
	if absi(who.hash()) % 100 >= int(rule.get("road_share", 60)):
		return ""
	for row: Dictionary in of(session, sid, int(rule.get("road_days", 10))):
		var n := int(told.get(int(row["event"]), 0))
		if n < ((doc(session).get("road", {}) as Dictionary).get(String(row["what"]), []) as Array).size():
			told[int(row["event"])] = n + 1
			return line(session, "road", row, n)
	return ""


static func _kind(e: Dictionary) -> String:
	var k := int(e.get("kind", 0))
	return String(_Enums.EVENT_KINDS[k]) if k >= 0 and k < _Enums.EVENT_KINDS.size() else ""


static func _ids(e: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for a: Dictionary in e.get("actors", []):
		out.append(int(a["id"]))
	return out


static func _people(e: Dictionary) -> Array:
	return (e.get("actors", []) as Array).filter(func(a: Dictionary) -> bool: return int(a["type"]) == T_PERSON)


static func _of_realm(e: Dictionary, realm: int) -> bool:
	return Array(e.get("realms", [])).has(realm)


static func _player_in(ids: Array, players: Array[int]) -> int:
	for id: int in ids:
		if id != 0 and id in players:
			return id
	return 0


static func _throne(text: String) -> Dictionary:
	for p: String in ["^CROWN\\s+(?<new>.+) succeeds (?<old>.+?) in ", "^COUP\\s+(?<new>.+) seizes the rule of .+ from (?<old>.+)$",      # theme-lint: ok (the Chronicle's own event tags)
			"^CLAIM\\s+(?<new>.+) takes the rule of .+ from (?<old>.+), raised by ", "^VOTE\\s+(?<new>.+) takes the seat of (?<old>.+?) in "]:
		var m := _cut(text, p)
		if not m.is_empty():
			return m
	return {}


static func _who(text: String, pattern: String) -> Dictionary:
	var m := _cut(text, pattern)
	var out := {}
	if m.has("a"):
		out["who"] = m["a"]
	if m.has("b"):
		out["whom"] = m["b"]
	return out


static func _cut(text: String, pattern: String) -> Dictionary:
	if not _rx.has(pattern):
		_rx[pattern] = RegEx.create_from_string(pattern)
	var m := (_rx[pattern] as RegEx).search(text.strip_edges())
	if m == null:
		return {}
	var out := {}
	for k: String in m.names:
		out[k] = m.get_string(k)
	return out
