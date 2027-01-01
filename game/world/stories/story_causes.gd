class_name StoryCauses
extends RefCounted
## Cloud PR (the lead, 30 December, "a second month"): why a story begins now. A short line of the world's own matters
## ("season" in data/stories/lines) and a great line that waits ("lead": "waits") each name causes; this finds the one that holds
## today, with the people, the realm and the place it is about, so that the asker can say it in one sentence (stories.json `causes`).
##
## A cause is an EVENT of the last days (snapshot `news`: the Chronicle's own, no secrets) or a STATE of the world that can be named:
## his own town sees one to seven events in sixty days (docs/cloud/pr/NEWS_60.md), too few to live from. An event goes before a
## state, the nearer before the farther. Pure reads of the snapshot; no draw.
##   {id, event (its id, 0 for a state), day, dist (voxels from home), who, other, realm, other_realm, place, own (row of his past), text}

const WITHIN_DAYS := 10
const OLD_AGE := 60
const NEW_RULER_DAYS := 90
const LONG_REIGN_YEARS := 20
const GROWN := 0.05                 # by so much of what it was when he came has the town grown, or shrunk
const SHORT_DAYS := 30.0            # the town's bread
const LONG_DAYS := 200.0
const FAR := 1.0e9
const NEWS_DAYS := 30

## The causes that are events: kinds of the Chronicle's (PeopleEnums.EVENT_KINDS) and how near: "town", "realm", "other" (another realm's
## matter, never his own), "any".
const EVENTS := {
	"war_ours": {"kinds": ["WarDeclared"], "near": "realm"},
	"war_theirs": {"kinds": ["WarDeclared"], "near": "other"},
	"siege": {"kinds": ["SiegeLaid", "SettlementCaptured", "Sacked"], "near": "any"},
	"battle": {"kinds": ["Battle"], "near": "any"},
	"hunger": {"kinds": ["Famine"], "near": "any"},
	"plague": {"kinds": ["PlagueDeath"], "near": "any"},
	"lost": {"kinds": ["MissingPresumedDead"], "near": "any"},
	"death": {"kinds": ["Death"], "near": "any"},
	"raid": {"kinds": ["MonsterRaid"], "near": "any"},
	"threat": {"kinds": ["ThreatEscalated"], "near": "any"},
	"load_lost": {"kinds": ["CaravanLost"], "near": "any"},
	"feud": {"kinds": ["FeudEscalated"], "near": "town"},
	"dear": {"kinds": ["PriceShock"], "near": "town"},
	"wedding": {"kinds": ["Married", "MarriagePact"], "near": "any"},
}
const STATES: Array[String] = ["our_war", "heirless", "old_ruler", "heir_waits", "claimant", "new_ruler", "their_war", "besieged", "their_hunger", "pact", "food_short", "food_long",
	"grown", "shrunk", "long_reign", "own_lost", "own_helped"]


## How a notice he ended left the people in it (data/pleas/pleas.json, kind.end): who lost by him, and who was helped.
const LEFT := {
	"debt.seized": {"lost": "a"}, "debt.paid": {"helped": "a"}, "debt.surety": {"helped": "a"},
	"feud.for_a": {"lost": "b", "helped": "a"}, "feud.for_b": {"lost": "a", "helped": "b"},
	"missing_person.home_left": {"lost": "x"}, "missing_person.lied": {"lost": "k"}, "missing_person.healed": {"helped": "x"}, "missing_person.freed": {"helped": "x"},
	"caravan_missing.skimmed": {"lost": "g"}, "caravan_missing.in": {"helped": "g"},
	"lost_item.sold": {"lost": "g"}, "lost_item.back": {"helped": "g"},
	"ambition_blocked.leant": {"lost": "b", "helped": "a"}, "ambition_blocked.bought": {"helped": "a"},
}


## The rows of one ended notice: [{key, id, name, how, sum, day}]; who has no id (an invented name) is no row.
static func past_rows(run: Dictionary) -> Array:
	var out: Array = []
	var left: Dictionary = LEFT.get("%s.%s" % [run.get("scene", ""), run.get("end", "")], {})
	for how: String in left:
		var p: Dictionary = (run.get("people", {}) as Dictionary).get(String(left[how]), {})
		var id := int(String(p.get("id", "0")))
		if id != 0 and String(run.get("sum", "")) != "":
			out.append({"key": "%s|%s" % [run["qid"], how], "id": id, "name": String(p["name"]), "how": how, "sum": String(run["sum"]), "day": int(run["end_day"])})
	return out


static var _news := {"ch": 0, "at": 0, "rows": []}


## The Chronicle's events of the last NEWS_DAYS that are no secret: [{id, day, kind, place, realms, people}], read on from where it was
## read to last (a new Chronicle, a load: from the end of its log backwards).
static func news(ch: Object, today: int) -> Array:
	var n := int(ch.call(&"event_count"))
	if int(_news["ch"]) != ch.get_instance_id() or n < int(_news["at"]):
		_news = {"ch": ch.get_instance_id(), "at": n, "rows": []}
		var back := 400
		while true:                                      # as far back as the thirtieth day, or the beginning
			var old: Array = _read(ch, maxi(0, n - back))
			if n - back <= 0 or not old.is_empty() and int(old[0]["day"]) < today - NEWS_DAYS:
				_news["rows"] = old
				break
			back *= 2
	elif n > int(_news["at"]):
		(_news["rows"] as Array).append_array(_read(ch, int(_news["at"])))
		_news["at"] = n
	_news["rows"] = (_news["rows"] as Array).filter(func(r: Dictionary) -> bool: return int(r["day"]) >= today - NEWS_DAYS)
	return (_news["rows"] as Array).duplicate()


static func _read(ch: Object, from: int) -> Array:
	var out: Array = []
	for e: Dictionary in ch.call(&"events_since", from, 0.09, false):
		if bool(e.get("secret", false)) or int(e["kind"]) >= PeopleEnums.EVENT_KINDS.size():
			continue
		var people: Array = []
		for a: Dictionary in e.get("actors", []):
			if int(a["type"]) == PeopleEnums.T_PERSON:
				people.append(int(a["id"]))
		out.append({"id": int(e["id"]), "day": int(e["tick"]) / StoryEngine.TICKS_PER_DAY, "kind": String(PeopleEnums.EVENT_KINDS[int(e["kind"])]),
			"place": int(e["place"]) if int(e["place"]) != 0 else int(e.get("home", 0)), "realms": Array(e.get("realms", [])), "people": people})
	return out


static func known(id: String) -> bool:
	return EVENTS.has(id) or id in STATES


## The best of `ids` that holds today, {} when none does. `own`: the rows of his past that may come back (StoryEngine.own_rows).
static func best(snap: Dictionary, ids: Array, own: Array = [], within := WITHIN_DAYS) -> Dictionary:
	var out := {}
	for id: String in ids:
		var c := find(snap, id, own, within)
		if c.is_empty():
			continue
		if out.is_empty() or _before(c, out):
			out = c
	return out


static func _before(a: Dictionary, b: Dictionary) -> bool:
	var ea := int(a["event"]) != 0
	if ea != (int(b["event"]) != 0):
		return ea
	return float(a["dist"]) < float(b["dist"])


## The cause `id` as it stands today, {} when it does not hold or cannot be named.
static func find(snap: Dictionary, id: String, own: Array = [], within := WITHIN_DAYS) -> Dictionary:
	StoryCast.index(snap)
	return _event(snap, id, within) if EVENTS.has(id) else _state(snap, id, own)


static func _row(id: String) -> Dictionary:
	return {"id": id, "event": 0, "day": -1, "dist": 0.0, "who": 0, "other": 0, "realm": 0, "other_realm": 0, "place": 0}


static func _event(snap: Dictionary, id: String, within: int) -> Dictionary:
	var spec: Dictionary = EVENTS[id]
	var home := int(snap.get("home", 0))
	var ours := int(snap.get("realm", 0))
	var today := int(snap.get("day", 0))
	var out := {}
	for e: Dictionary in snap.get("news", []):
		if not (String(e["kind"]) in (spec["kinds"] as Array)) or today - int(e["day"]) > within or int(e["day"]) > today:
			continue
		var realms: Array = e.get("realms", [])
		var place := int(e.get("place", 0))
		match String(spec["near"]):
			"town":
				if place != home:
					continue
			"realm":
				if not realms.has(ours):
					continue
			"other":
				if realms.has(ours):
					continue
		var c := _row(id)
		c["event"] = int(e["id"])
		c["day"] = int(e["day"])
		c["place"] = place
		c["dist"] = _dist(snap, place)
		var people: Array = (e.get("people", []) as Array).filter(func(p: int) -> bool: return not StoryCast.notable(snap, p).is_empty())
		c["who"] = int(people[0]) if not people.is_empty() else 0
		c["other"] = int(people[1]) if people.size() > 1 else 0
		c["realm"] = int(realms[0]) if not realms.is_empty() else 0
		c["other_realm"] = int(realms[1]) if realms.size() > 1 else 0
		if id == "lost" and not people.is_empty():        # who is given up for lost is spoken of, and cannot come
			c["who"] = 0
		if named(snap, c) and (out.is_empty() or float(c["dist"]) < float(out["dist"]) or float(c["dist"]) == float(out["dist"]) and int(c["day"]) > int(out["day"])):
			out = c
	return out


static func _state(snap: Dictionary, id: String, own: Array) -> Dictionary:
	var c := _row(id)
	var home := int(snap.get("home", 0))
	var town := StoryCast.settlement(snap, home)
	var ours := int(snap.get("realm", 0))
	var rr := StoryCast.realm_row(snap, ours)
	var ruler := StoryCast.notable(snap, int(rr.get("leader", 0)))
	var heir := StoryCast.notable(snap, int(rr.get("heir", 0)))
	var today := int(snap.get("day", 0))
	var holds := false
	match id:
		"our_war":
			var foes: Array = rr.get("at_war_with", [])
			holds = not foes.is_empty()
			if holds:
				c.merge({"realm": ours, "other_realm": int(foes[0]), "who": int(rr.get("leader", 0))}, true)
		"heirless":
			holds = not ruler.is_empty() and heir.is_empty()
			c.merge({"who": int(rr.get("leader", 0)), "realm": ours}, true)
		"old_ruler":
			holds = not ruler.is_empty() and not heir.is_empty() and int(ruler.get("age", 0)) >= OLD_AGE
			c.merge({"who": int(rr.get("leader", 0)), "other": int(rr.get("heir", 0)), "realm": ours}, true)
		"heir_waits":                   # nothing is wrong at court: only that somebody will have it one day, and it isn't today
			holds = not ruler.is_empty() and not heir.is_empty() and int(ruler.get("age", 0)) < OLD_AGE and int(heir.get("age", 0)) >= 16
			c.merge({"who": int(rr.get("heir", 0)), "other": int(rr.get("leader", 0)), "realm": ours}, true)
		"claimant":
			holds = not StoryCast.notable(snap, int(rr.get("crisis_claimant", 0))).is_empty() and not ruler.is_empty()
			c.merge({"who": int(rr.get("crisis_claimant", 0)), "other": int(rr.get("leader", 0)), "realm": ours}, true)
		"new_ruler":
			var since := int(rr.get("last_succession_tick", -1))
			holds = not ruler.is_empty() and since >= 0 and today - since / StoryEngine.TICKS_PER_DAY <= NEW_RULER_DAYS
			c.merge({"who": int(rr.get("leader", 0)), "realm": ours}, true)
		"long_reign":
			var from := int(rr.get("last_succession_tick", -1))
			holds = not ruler.is_empty() and from >= 0 and today - from / StoryEngine.TICKS_PER_DAY >= LONG_REIGN_YEARS * 360
			c.merge({"who": int(rr.get("leader", 0)), "realm": ours}, true)
		"their_war":
			var a := _nearest_realm(snap, func(r: Dictionary) -> bool: return not Array(r.get("at_war_with", [])).is_empty() and not Array(r.get("at_war_with", [])).has(ours))
			holds = not a.is_empty()
			if holds:
				c.merge({"realm": int(a["id"]), "other_realm": int((a["at_war_with"] as Array)[0]), "place": int(a.get("capital", 0)), "who": int(a.get("leader", 0)), "dist": _dist(snap, int(a.get("capital", 0)))}, true)
		"besieged", "their_hunger":
			var at := _nearest_town(snap, func(s: Dictionary) -> bool: return bool(s.get("besieged" if id == "besieged" else "famine", false)))
			holds = at != 0
			c.merge({"place": at, "realm": int(StoryCast.settlement(snap, at).get("owner", 0)), "dist": _dist(snap, at)}, true)
		"pact":
			for p: Variant in rr.get("pacts", []):
				if not holds and not StoryCast.realm_row(snap, int(p)).is_empty():
					holds = true
					c.merge({"realm": int(p), "who": int(StoryCast.realm_row(snap, int(p)).get("leader", 0)), "place": int(StoryCast.realm_row(snap, int(p)).get("capital", 0))}, true)
			c["dist"] = _dist(snap, int(c["place"]))
		"food_short":
			holds = town.has("food_days") and float(town["food_days"]) < SHORT_DAYS
			c["place"] = home
		"food_long":
			holds = float(town.get("food_days", 0.0)) > LONG_DAYS
			c["place"] = home
		"grown", "shrunk":
			var was := int(snap.get("people_then", 0))
			var now := int(town.get("population", 0))
			holds = was > 0 and (now >= was * (1.0 + GROWN) if id == "grown" else now <= was * (1.0 - GROWN))
			c["place"] = home
		"own_lost", "own_helped":
			for o: Dictionary in own:
				if not holds and String(o["how"]) == id.trim_prefix("own_") and not StoryCast.notable(snap, int(o["id"])).is_empty():
					holds = true
					c.merge({"who": int(o["id"]), "own": o, "place": home}, true)
	return c if holds and named(snap, c) else {}


## Can it be said in its own sentence, with no name missing?
static func named(snap: Dictionary, c: Dictionary) -> bool:
	return said(snap, c) != ""


## The one sentence that says why ("" when a name in it is not known).
static func said(snap: Dictionary, c: Dictionary) -> String:
	if c.is_empty():
		return ""
	if c.has("own"):
		return String((c["own"] as Dictionary).get("sum", ""))
	var a := args(snap, c)
	var raw := StoryEngine.word("causes." + String(c["id"]))
	var t := StoryEngine.begin_well(raw, a).format(a)
	return t if raw != "causes." + String(c["id"]) and not t.contains("{") else ""


static func args(snap: Dictionary, c: Dictionary) -> Dictionary:
	var out := {"home": String(snap.get("home_name", ""))}
	for k: String in ["who", "other"]:
		var n := StoryCast.notable(snap, int(c.get(k, 0)))
		if not n.is_empty():
			out[k] = String(n.get("name", ""))
	for k: String in ["realm", "other_realm"]:
		var r := StoryCast.realm_row(snap, int(c.get(k, 0)))
		if not r.is_empty():
			out[k] = String(r.get("name", ""))
	var s := StoryCast.settlement(snap, int(c.get("place", 0)))
	if not s.is_empty():
		out["place"] = String(snap.get("home_name", "")) if int(c["place"]) == int(snap.get("home", 0)) else String(s.get("name", ""))
	return out


## The cast entry of a role whose rule is "cause:<what>" ({} when the cause has none, or the person is taken).
static func cast(snap: Dictionary, c: Dictionary, what: String, taken: Dictionary) -> Dictionary:
	var ref := int(c.get(what, 0))
	var rule := "cause:" + what
	match what:
		"who", "other":
			var n := StoryCast.notable(snap, ref)
			return StoryCast._person_entry(n, rule) if not n.is_empty() and not taken.has(ref) else {}
		"realm", "other_realm":
			var r := StoryCast.realm_row(snap, ref)
			return {"kind": "realm", "ref": ref, "name": String(r.get("name", "")), "rule": rule} if not r.is_empty() else {}
		"place":
			var s := StoryCast.settlement(snap, ref)
			return {"kind": "town", "ref": ref, "name": String(args(snap, c).get("place", "")), "rule": rule} if not s.is_empty() else {}
	return {}


static func _dist(snap: Dictionary, sid: int) -> float:
	if sid != 0 and sid == int(snap.get("home", 0)):
		return 0.0
	var s := StoryCast.settlement(snap, sid)
	return StoryCast.home_xz(snap).distance_to(Vector2(float(s.get("x", 0)), float(s.get("z", 0)))) if not s.is_empty() else FAR


static func _nearest_realm(snap: Dictionary, holds: Callable) -> Dictionary:
	var out := {}
	var best_d := INF
	for r: Dictionary in snap.get("realms", []):
		if int(r.get("id", 0)) == int(snap.get("realm", 0)) or not bool(r.get("alive", true)) or int(r.get("settlements", 1)) <= 0 or not holds.call(r):
			continue
		var d := _dist(snap, int(r.get("capital", 0)))
		if d < best_d:
			best_d = d
			out = r
	return out


## The word {far}: where the others of the matter come from. The cause's own place, unless that is his town; else the nearest town of
## another realm, else the nearest town there is; "" in a world of one town.
static func far_name(snap: Dictionary, c: Dictionary) -> String:
	var home := int(snap.get("home", 0))
	var sid := int(c.get("place", 0))
	if sid == home or StoryCast.settlement(snap, sid).is_empty():
		sid = _nearest_town(snap, func(s: Dictionary) -> bool: return int(s.get("owner", 0)) != int(snap.get("realm", 0)))
	if sid == 0:
		sid = _nearest_town(snap, func(_s: Dictionary) -> bool: return true)
	return String(StoryCast.settlement(snap, sid).get("name", ""))


## The nearest town but his own for which `holds`, 0 for none.
static func _nearest_town(snap: Dictionary, holds: Callable) -> int:
	var out := 0
	var best_d := INF
	for sid: int in (snap.get("settlements", {}) as Dictionary):
		var s: Dictionary = snap["settlements"][sid]
		if sid == int(snap.get("home", 0)) or int(s.get("ruined", 0)) != 0 or not holds.call(s):
			continue
		var d := _dist(snap, sid)
		if d < best_d or d == best_d and sid < out:
			best_d = d
			out = sid
	return out
