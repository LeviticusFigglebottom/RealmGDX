class_name HamletBook
extends RefCounted
## Cloud MQ, the hamlets of the near country (docs/cloud/mq/HAMLETS.md): the state and the rules of what is going on in each. Every
## trade has one matter (themes/<theme>/hamlets/matters.json); no two hamlets of a country share a trade while trades last, so each has its own.
##
##   begin(slot, ctx)        the run of a hamlet, made once, when he first rides in: its people out of the cast, the neighbour, the place
##   says / ways / take      what a person answers, what he can say or do before them, one of those done
##   close(run, end, day)    an end by his word, or "left" when he let it be (`due_left`)
##   after(run, day)         from a week after an end: who has a word for him
##   look / other_look, folk, road   what the village, its neighbour and the travellers are like after it
##   bidden(slot, rec, day)  the hours in which the people of a matter are to be met, and who has gone away for good (SettlementCrowd.call_out)
##
## No node, no clock, no draw but RealmRng. A GameSession subsystem ("hamlets", PLYR, per slot). MULTIPLAYER_READY by slot.

const SUB_NAME := "hamlets"
const SCHEMA_VERSION := 1
const DATA_REL := "hamlets/matters.json"
const QUEST := "hamlet:"
const LEFT := "left"
const TRACE := "trace"

static var _data: Dictionary = {}
static var _data_theme := ""
## Tests only: true is the country as it was, where no village wants anything of him.
static var planted_nothing := false

var _slots: Dictionary = {}       # slot -> {hamlet id -> run}
var _posts: Dictionary = {}       # slot -> {day (of the last notice), n (how many), errands}


# ------------------------------------------------------------------ the data

static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _data.is_empty() or _data_theme != ThemeData.active_id():
		_data_theme = ThemeData.active_id()
		var rel := ThemeData.rel(DATA_REL)
		var raw: Variant = DataRoot.load_json(rel) if FileAccess.file_exists(DataRoot.path(rel)) else {}
		_data = raw if raw is Dictionary else {}
		if _data.is_empty():
			_data = {"matters": []}             # a theme with villages of its own kind has no such matters yet
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd data:41")
	return _data


static func rule(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float((data().get("rules", {}) as Dictionary).get(key, 0.0))


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String((data().get("words", {}) as Dictionary).get(key, "")).format(args)


static func matter(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for m: Dictionary in data()["matters"]:
		if String(m["id"]) == id:
			return m
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd matter:56")
	return {}


static func matter_of_trade(trade: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for m: Dictionary in data()["matters"]:
		if String(m["trade"]) == trade:
			return m
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd matter_of_trade:63")
	return {}


static func def(run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return matter(String(run.get("matter", "")))


# ------------------------------------------------------------------ the subsystem

static func register(session: Object) -> HamletBook:
	var zzt := Time.get_ticks_usec()
	var gs: Object = session.get(&"game_session") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd register:74")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd register:76")
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd register:77")
	if cur is HamletBook:
		return cur as HamletBook
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd register:79")
	var b := HamletBook.new()
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd register:80")
	gs.call(&"register_subsystem", SUB_NAME, b)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd register:81")
	return b


static func of(session: Object) -> HamletBook:
	var zzt := Time.get_ticks_usec()
	return register(session)


func runs(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		_slots[slot] = {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd runs:91")
	return _slots[slot]


func run_of(slot: int, hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_slots.get(slot, {}) as Dictionary).get(hid, {})


func run_by_quest(slot: int, qid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return run_of(slot, qid.trim_prefix(QUEST)) if qid.begins_with(QUEST) else {}


# ------------------------------------------------------------------ who it is

## Whole hours from 8 to 18 in which this resident is out of doors by their own day.
static func hours_out(r: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd hours_out:107")
	for h in range(8, 18):
		var kind := "home"
		for s: Array in r["schedule"]:
			if int(s[0]) <= h:
				kind = String(s[1])
		if kind in ["work", "centre"]:
			n += 1
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd hours_out:114")
	return n


## One person of `cast` by the first of `picks` that anybody there is, nobody of `used`, and nobody of `busy` where another of that
## kind is left. `houses`: the workhouses of the village's own trade, whose people come first. {} when the hamlet is empty.
static func pick(cast: Dictionary, picks: Array, used: Array, busy: Array, houses: Array, sd: int, key: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var folk: Array = (cast.get("residents", []) as Array).filter(func(r: Dictionary) -> bool:
		return String(r["age_band"]) != "child" and not r.has("visitor") and not r.has("watch") and not (String(r["id"]) in used))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd pick:122")
	for kind: String in picks + ["anybody"]:
		var some: Array = folk.filter(func(r: Dictionary) -> bool:
			var works := String(r["work"]) != ""
			match kind:
				"work": return works and String(r["role"]) != "innkeep"
				"inn": return works and String(r["role"]) == "innkeep"      # theme-lint: ok (a role of the planner, not a word shown)
				"elder": return String(r["age_band"]) == "elder"
				"home": return not works and String(r["age_band"]) == "adult" and String(r["role"]) != "innkeep"
			return true)
		var free: Array = some.filter(func(r: Dictionary) -> bool: return not (String(r["id"]) in busy))
		some = free if not free.is_empty() else some
		if some.is_empty():
			continue
		if kind == "work":
			var own: Array = some.filter(func(r: Dictionary) -> bool: return String(r["work"]) in houses)
			var grown: Array = own.filter(func(r: Dictionary) -> bool: return String(r["age_band"]) == "adult")
			return grown[0] if not grown.is_empty() else (own[0] if not own.is_empty() else some[0])
		return some[RealmRng.draw_int_range(sd, key, RealmRng.STREAM_QST_TWIST, 40 + used.size(), 0, 0, some.size() - 1)]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd pick:140")
	return {}


## The houses in which the trade of the hamlet `rec` is carried on.
static func workhouses(rec: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var types: Array = []
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd workhouses:146")
	for t: Dictionary in SettlementPlanner.rules()["trades"]:
		if String(t["id"]) == String(rec["trade"]):
			types = t["work"]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd workhouses:149")
	return (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["type"]) in types).map(func(b: Dictionary) -> String: return String(b["id"]))


## The house nearest to `bid` in the hamlet `rec`, "" when there is none.
static func next_door(rec: Dictionary, bid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var at := Vector2.INF
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd next_door:155")
	for b: Dictionary in rec["buildings"]:
		if String(b["id"]) == bid:
			at = b["door"]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd next_door:158")
	var best := ""
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd next_door:159")
	var best_m := INF
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd next_door:160")
	for b: Dictionary in rec["buildings"]:
		if String(b["id"]) != bid and at.is_finite() and (b["door"] as Vector2).distance_to(at) < best_m:
			best_m = (b["door"] as Vector2).distance_to(at)
			best = String(b["id"])
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd next_door:164")
	return best


## Where a person of a matter is to be met and when: [[from hour, to hour, place kind, place id], ...]. One with a trade stands before
## the workhouse, an innkeeper before the inn; the others before their own door in the morning and before the inn later.
static func hours_of(r: Dictionary, rec: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	if String(r["role"]) == "innkeep" and String(r["work"]) != "":
		return [[7, 19, "queue", String(r["work"])]]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd hours_of:172")
	if String(r["work"]) != "":
		return [[7, 18, "work", String(r["work"])]]
	# (Before a house and not on the green: "queue" is the one stand in the open that rain does not send them home from.)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd hours_of:175")
	var out: Array = [[8, 12, "queue", String(r["home"])], [12, 18, "queue", String(r["home"])]]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd hours_of:176")
	for b: Dictionary in rec["buildings"]:
		if String(b.get("role", "")) == "inn":      # theme-lint: ok (a role of the planner)
			out[1][3] = String(b["id"])
			break
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd hours_of:180")
	return out


# ------------------------------------------------------------------ a run

## `ctx`: {seed, day, rec, cast, other: {rec, cast}, place: {id, title, pos: Vector3}, head}. The same country gives the same run.
## {} when the hamlet's trade has no matter, or it has no neighbour, no place or nobody in it.
func begin(slot: int, ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = ctx["rec"]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:189")
	var hid := String(rec["hamlet_id"])
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:190")
	var have := run_of(slot, hid)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:191")
	if not have.is_empty():
		return have
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:193")
	var m := matter_of_trade(String(rec["trade"]))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:194")
	var other: Dictionary = ctx.get("other", {})
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:195")
	var place: Dictionary = ctx.get("place", {})
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:196")
	if m.is_empty() or other.is_empty() or place.is_empty() or planted_nothing:
		return {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:198")
	var sd := int(ctx.get("seed", 1))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:199")
	var key := RealmRng.hash_string("hamlet:" + hid) & 0x7fffffff
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:200")
	var run := {"hid": hid, "id": String(rec["id"]), "matter": String(m["id"]), "state": "seen", "day": int(ctx["day"]), "marks": [], "people": {}, "money": {},
		"other": String((other["rec"] as Dictionary)["id"]), "sid": str(int(rec.get("settlement_id", 0))), "other_sid": str(int((other["rec"] as Dictionary).get("settlement_id", 0))),
		"v": {"village": String(rec["name"]), "other": String((other["rec"] as Dictionary)["name"]), "place": String(place["title"]), "head": String(ctx.get("head", "")), "dir": ""},
		"place": {"id": String(place["id"]), "cm": [roundi((place["pos"] as Vector3).x * 100.0), roundi((place["pos"] as Vector3).z * 100.0)]},
		"heard": 0, "end": "", "end_day": -1, "sum": "", "folk_day": -1, "other_day": -1, "road": []}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:205")
	var used: Array = []
	# Somebody who has a part in another village's matter already is left out of this one where there is anybody else.
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:207")
	var busy: Array = []
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:208")
	for o: Dictionary in runs(slot).values():
		for p: Dictionary in (o["people"] as Dictionary).values():
			busy.append(String(p["key"]))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:211")
	for role: String in (m["people"] as Dictionary):
		var pd: Dictionary = m["people"][role]
		var far := String(pd.get("in", "")) == "other"
		var from: Dictionary = other if far else ctx
		var r := pick(from["cast"], pd["pick"], used, busy, workhouses(from["rec"]), sd, key)
		if r.is_empty():
			return {}
		used.append(String(r["id"]))
		run["people"][role] = {"key": String(r["id"]), "name": String(r["name"]), "home": String(r["home"]), "far": 1 if far else 0, "hours": hours_of(r, from["rec"])}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:220")
	var by := next_door(rec, String(((run["people"].values()[0] as Dictionary)["hours"] as Array)[0][3]))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:221")
	var talk: Array = []
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:222")
	for _n in 2:                       # two neighbours who have it over with each other, in sight of the workhouse
		var g := pick(ctx["cast"], ["home", "elder"], used, busy, [], sd, key + 1)
		if not g.is_empty() and by != "":
			used.append(String(g["id"]))
			talk.append({"key": String(g["id"]), "hours": [[8, 18, "queue", by]]})
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:227")
	run["talkers"] = talk
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:228")
	var i := 0
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:229")
	for k: String in (data()["money"] as Dictionary):
		var span: Array = data()["money"][k]
		run["money"][k] = RealmRng.draw_int_range(sd, key, RealmRng.STREAM_QST_TWIST, 10 + i, 0, int(span[0]) / 5, int(span[1]) / 5) * 5
		i += 1
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:233")
	var wealth := int(rec.get("wealth", 1))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:234")
	if wealth <= 0:
		mark(run, "poor")
	elif wealth >= 2:
		mark(run, "rich")
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:238")
	runs(slot)[hid] = run
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin:239")
	return run


static func has(run: Dictionary, m: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return m in (run["marks"] as Array)


static func mark(run: Dictionary, m: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not has(run, m):
		(run["marks"] as Array).append(m)


static func fits(run: Dictionary, row: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return (row.get("if", []) as Array).all(func(m: String) -> bool: return has(run, m)) and not (row.get("not", []) as Array).any(func(m: String) -> bool: return has(run, m))


static func open(run: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(run.get("state", "")) in ["seen", "asked"]


## Over, by his word or without him. (One whose notice only hangs at home, "posted", is neither open nor over.)
static func over(run: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(run.get("state", "")) in ["ended", "said"]


## The names, the places and the sums of a run's words. Two of one first name are called by both.
static func args(run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = (run["v"] as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd args:267")
	var firsts := {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd args:268")
	for p: Dictionary in (run["people"] as Dictionary).values():
		var f := String(p["name"]).get_slice(" ", 0)
		firsts[f] = int(firsts.get(f, 0)) + 1
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd args:271")
	for role: String in (run["people"] as Dictionary):
		var nm := String(run["people"][role]["name"])
		out[role] = nm.get_slice(" ", 0) if int(firsts[nm.get_slice(" ", 0)]) == 1 else nm
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd args:274")
	var m := def(run)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd args:275")
	out["title"] = String(m.get("title", ""))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd args:276")
	out["about"] = String(m.get("about", ""))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd args:277")
	out["pay"] = VoiceWords.money(int((run["money"] as Dictionary).get("hush", 0)))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd args:278")
	out["cost"] = VoiceWords.money(int((run["money"] as Dictionary).get("debt", 0)))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd args:279")
	return out


static func fill(run: Dictionary, text: String) -> String:
	var zzt := Time.get_ticks_usec()
	return text.format(args(run))


## A text of the data for this run: words, or the first of its rows that fits.
static func text_of(run: Dictionary, v: Variant) -> String:
	var zzt := Time.get_ticks_usec()
	if v is String:
		return fill(run, v)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd text_of:290")
	for row: Dictionary in (v as Array if v is Array else []):
		if fits(run, row):
			return fill(run, String(row["say"]))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd text_of:293")
	return ""


## The role a resident has in a run, "" for none.
static func role_of(run: Dictionary, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	for role: String in (run.get("people", {}) as Dictionary):
		if String(run["people"][role]["key"]) == key:
			return role
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd role_of:301")
	return ""


## `role` is asked: what they say now. The marks of it are his from here on.
static func ask(run: Dictionary, role: String) -> String:
	var zzt := Time.get_ticks_usec()
	for row: Dictionary in (def(run)["says"] as Dictionary).get(role, []):
		if fits(run, row):
			for m: String in row.get("marks", []):
				mark(run, m)
			mark(run, "met_" + role)
			if String(run["state"]) == "seen":
				run["state"] = "asked"
			return fill(run, String(row["say"]))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd ask:314")
	return ""


## What anybody else of the village says when asked.
static func hint(run: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var out := fill(run, String(def(run)["hint"]))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd hint:320")
	if String((run["v"] as Dictionary)["head"]) != "" and not (run["people"] as Dictionary).values().any(func(p: Dictionary) -> bool: return String(p["name"]) == String(run["v"]["head"])):
		out += " " + word("hint_head", args(run))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd hint:322")
	return out


## Whether what lies outside is to be found: somebody has spoken of the place.
static func trace_open(run: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return open(run) and ((def(run)["trace"] as Dictionary).get("needs", []) as Array).all(func(m: String) -> bool: return has(run, m))


## What he can say or do before `role` (or at "trace") now: [{id, label, cost, pay}].
static func ways(run: Dictionary, role: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd ways:333")
	if not open(run) or (role != TRACE and not has(run, "met_" + role)):
		return out
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd ways:335")
	for w: Dictionary in def(run)["ways"]:
		if String(w["at"]) == role and fits(run, w):
			out.append({"id": String(w["id"]), "label": fill(run, String(w["label"])), "cost": int((run["money"] as Dictionary).get(String(w.get("cost", "")), 0)),
				"pay": int((run["money"] as Dictionary).get(String(w.get("pay", "")), 0)), "hours": int(w.get("hours", 0)), "end": String(w.get("end", ""))})
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd ways:339")
	return out


## One way done (the purse and the clock are the provider's): its words, its marks, its end. "" when it is not open.
static func take(run: Dictionary, role: String, id: String, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	for w: Dictionary in def(run)["ways"]:
		if String(w["id"]) != id or String(w["at"]) != role or not open(run) or not fits(run, w):
			continue
		var said := fill(run, String(w["say"]))
		for m: String in w.get("marks", []):
			mark(run, m)
		if String(run["state"]) == "seen":
			run["state"] = "asked"
		if w.has("end"):
			close(run, String(w["end"]), day)
		return said
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd take:355")
	return ""


static func close(run: Dictionary, end: String, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	run["end"] = end
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd close:360")
	run["end_day"] = day
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd close:361")
	run["state"] = "ended"
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd close:362")
	run["sum"] = text_of(run, end_of(run).get("sum", ""))


static func end_of(run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (def(run).get("ends", {}) as Dictionary).get(String(run.get("end", "")), {})


## Whether it has waited for him long enough: longer when he has asked.
static func due_left(run: Dictionary, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return open(run) and day - int(run["day"]) >= int(rule("left_days" if String(run["state"]) == "seen" else "asked_days"))


## The next step: {who: role or "trace", why}. {} when it is over.
static func goal(run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not open(run):
		return {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd goal:378")
	for g: Dictionary in def(run)["goal"]:
		if fits(run, g) and (String(g["who"]) != TRACE or trace_open(run)):
			return {"who": String(g["who"]), "why": fill(run, String(g["why"]))}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd goal:381")
	return {}


static func objective(run: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var g := goal(run)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd objective:386")
	if g.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd objective:388")
	var a := args(run)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd objective:389")
	a["why"] = g["why"]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd objective:390")
	if String(g["who"]) == TRACE:
		return word("objective_trace", a)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd objective:392")
	var p: Dictionary = run["people"][String(g["who"])]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd objective:393")
	a["who"] = a[String(g["who"])]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd objective:394")
	a["where"] = a["other"] if int(p["far"]) == 1 else a["village"]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd objective:395")
	return word("objective", a)


# ------------------------------------------------------------------ what hangs on the board at home

## The small errands of the slot, the newest last: [{id, kind, hid, rec, key, name, hours, pay, state (posted, taken, done, lapsed), day, v}].
func errands(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return _posts.get_or_add(slot, {"day": -1, "n": 0, "errands": []})["errands"]


func posts(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	errands(slot)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd posts:407")
	return _posts[slot]


static func errand_def(kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for e: Dictionary in data().get("errands", []):
		if String(e["id"]) == kind:
			return e
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd errand_def:414")
	return {}


## One notice of today from the country, once a day: a village's own matter while there are any he has not been to, else a small
## errand to somebody there. `near`: the villages' contexts (as `begin` wants them), the nearest first; `dirs`: hamlet id -> the
## way there in a word. {kind: "matter" | "errand", hid} of what was posted, {} for none.
func post(slot: int, near: Array, dirs: Dictionary, day: int, sd: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := posts(slot)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:422")
	var rule_n: Dictionary = data().get("notices", {})
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:423")
	if near.is_empty() or rule_n.is_empty() or int(p["day"]) >= day or planted_nothing:
		return {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:425")
	var first := int(p["day"]) < 0
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:426")
	p["day"] = day
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:427")
	for e: Dictionary in errands(slot):
		if String(e["state"]) == "posted" and day - int(e["day"]) >= int(rule_n["stays_days"]):
			e["state"] = "lapsed"
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:430")
	p["errands"] = errands(slot).filter(func(e: Dictionary) -> bool: return String(e["state"]) in ["posted", "taken"] or day - int(e["day"]) < 30)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:431")
	var n := int(p["n"])
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:432")
	p["n"] = n + 1
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:433")
	var plan: Array = rule_n["first"]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:434")
	var want := String(plan[n]) if n < plan.size() else ("errand" if n % 2 == 0 else "matter")
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:435")
	if want == "matter" or first:
		for ctx: Dictionary in near:
			if not run_of(slot, String(ctx["rec"]["hamlet_id"])).is_empty():
				continue
			var run := begin(slot, ctx)
			if not run.is_empty():
				run["state"] = "posted"
				run["v"]["dir"] = dirs[run["hid"]]
				return {"kind": "matter", "hid": run["hid"]}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd post:444")
	return _post_errand(slot, near, dirs, day, sd, n)


func _post_errand(slot: int, near: Array, dirs: Dictionary, day: int, sd: int, n: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var kinds: Array = data().get("errands", [])
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:449")
	var ctx: Dictionary = near[n % near.size()]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:450")
	var rec: Dictionary = ctx["rec"]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:451")
	var key := RealmRng.hash_string("hamlet_errand:%d" % n) & 0x7fffffff
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:452")
	var busy: Array = errands(slot).map(func(e: Dictionary) -> String: return String(e["key"]))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:453")
	for r: Dictionary in runs(slot).values():
		busy.append_array((r["people"] as Dictionary).values().map(func(x: Dictionary) -> String: return String(x["key"])))
		busy.append_array((r["talkers"] as Array).map(func(x: Dictionary) -> String: return String(x["key"])))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:456")
	if kinds.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:458")
	var start := RealmRng.draw_int_range(sd, 7, RealmRng.STREAM_QST_TWIST, 60, 0, 0, kinds.size() - 1)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:459")
	var d: Dictionary = kinds[(start + n) % kinds.size()]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:460")
	var who := pick(ctx["cast"], d["pick"], [], busy, workhouses(rec), sd, key)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:461")
	if who.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:463")
	var span: Array = data()["money"]["errand"]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:464")
	var e := {"id": "e%d" % n, "kind": String(d["id"]), "hid": String(rec["hamlet_id"]), "rec": String(rec["id"]), "sid": str(int(rec.get("settlement_id", 0))), "key": String(who["id"]),
		"name": String(who["name"]), "hours": hours_of(who, rec), "pay": RealmRng.draw_int_range(sd, key, RealmRng.STREAM_QST_TWIST, 61, 0, int(span[0]), int(span[1])), "state": "posted", "day": day,
		"v": {"village": String(rec["name"]), "dir": dirs[rec["hamlet_id"]]}}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:467")
	errands(slot).append(e)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _post_errand:468")
	return {"kind": "errand", "hid": e["hid"]}


static func errand_text(e: Dictionary, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var a: Dictionary = (e["v"] as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd errand_text:473")
	a["who"] = String(e["name"]).get_slice(" ", 0)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd errand_text:474")
	a["pay"] = VoiceWords.money(int(e["pay"]))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd errand_text:475")
	a["Dir"] = String(a["dir"]).left(1).to_upper() + String(a["dir"]).substr(1)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd errand_text:476")
	var t := String(errand_def(String(e["kind"])).get(key, "")).format(a)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd errand_text:477")
	return t.left(1).to_upper() + t.substr(1) if key == "offer" else t


static func errand_objective(e: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return word("errand_objective", {"who": e["name"], "village": e["v"]["village"], "why": errand_text(e, "why")})


func errand_by_quest(slot: int, qid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for e: Dictionary in errands(slot):
		if qid == QUEST + String(e["id"]):
			return e
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd errand_by_quest:488")
	return {}


## The rows of the notice board (ValleyQuestBoard.notices): a village's matter until he rides there, an errand for its few days.
func board_rows(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd board_rows:494")
	for run: Dictionary in runs(slot).values():
		if String(run["state"]) == "posted" or (String(run["state"]) == "asked" and has(run, "notice")):
			var n: Dictionary = def(run)["notice"]
			out.append({"quest_id": QUEST + String(run["hid"]), "title": fill(run, String(n["title"])), "offer": fill(run, String(n["offer"])), "objective": objective(run) if open(run) else "",
				"settlement_id": String(run["sid"]).to_int(), "settlement_name": run["v"]["village"], "accepted": open(run)})
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd board_rows:499")
	for e: Dictionary in errands(slot):
		if String(e["state"]) in ["posted", "taken"]:
			out.append({"quest_id": QUEST + String(e["id"]), "title": errand_text(e, "title"), "offer": errand_text(e, "offer"), "objective": errand_objective(e),
				"settlement_id": String(e["sid"]).to_int(), "settlement_name": e["v"]["village"], "accepted": String(e["state"]) == "taken"})
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd board_rows:503")
	out.reverse()                                   # the newest first
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd board_rows:504")
	return out


# ------------------------------------------------------------------ what is left of it

## Who has a word for him from a week after the end: {role, say, give}; {} before, long after, and once it is said.
static func after(run: Dictionary, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var since := day - int(run.get("end_day", -1))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd after:512")
	if String(run.get("state", "")) != "ended" or since < int(rule("after_days")) or since > int(rule("after_days") + rule("after_for")):
		return {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd after:514")
	var w: Dictionary = end_of(run).get("week", {})
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd after:515")
	return {"role": String(w["who"]), "say": text_of(run, w["say"]), "give": int(w.get("give", 0))} if not w.is_empty() else {}


## The props before the workhouse of the hamlet `rec_id`, as the data has them.
static func look(run: Dictionary, rec_id: String) -> Array:
	var zzt := Time.get_ticks_usec()
	if String(run["id"]) == rec_id:
		return end_of(run).get("look", []) if over(run) else def(run)["sight"]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd look:522")
	return end_of(run).get("other_look", []) if String(run["other"]) == rec_id and over(run) else []


## What anybody of the hamlet `rec_id` says of it when it is over, "" when it is no business of theirs.
static func folk(run: Dictionary, rec_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not over(run):
		return ""
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd folk:529")
	var e := end_of(run)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd folk:530")
	return text_of(run, e.get("folk", "")) if String(run["id"]) == rec_id else (text_of(run, e.get("other", "")) if String(run["other"]) == rec_id else "")


## What its businesses ask more or less for now, in basis points.
static func price_bp(run: Dictionary, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(end_of(run).get("price_bp", 0)) if over(run) and day - int(run["end_day"]) <= int(rule("after_days") + rule("after_for")) else 0


## The hours of a day for those a matter concerns: {resident id: [[from, to, kind, place id], ...]}, at home day and night (`away`)
## for one who has gone away.
func bidden(slot: int, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd bidden:542")
	for run: Dictionary in runs(slot).values():
		var gone: Array = end_of(run).get("gone", []) if over(run) and day > int(run["end_day"]) else []
		var has_word := String(after(run, day).get("role", ""))
		if not over(run) or day - int(run["end_day"]) <= int(rule("after_days") + rule("after_for")):
			for t: Dictionary in run["talkers"]:
				out.get_or_add(String(t["key"]), t["hours"])
		for role: String in (run["people"] as Dictionary):
			var p: Dictionary = run["people"][role]
			if role in gone:
				out[String(p["key"])] = [[0, 24, "home", String(p["home"])]]
			elif (not over(run) or role == has_word) and not (out.has(String(p["key"])) and away(out[String(p["key"])])):
				out[String(p["key"])] = p["hours"]
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd bidden:554")
	return out


## (A person of a small errand keeps hours for it too.)
func bidden_errands(slot: int, out: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for e: Dictionary in errands(slot):
		if String(e["state"]) in ["posted", "taken"]:
			out.get_or_add(String(e["key"]), e["hours"])
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd bidden_errands:562")
	return out


## Hours that say: gone away.
static func away(hours: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	return hours.size() == 1 and int(hours[0][0]) == 0 and int(hours[0][1]) == 24


# ------------------------------------------------------------------ the data's faults

static func validate(d: Dictionary, props: Array = []) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var errs: Array[String] = []
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd validate:574")
	var trades := {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd validate:575")
	for m: Dictionary in d.get("matters", []):
		var id := String(m.get("id", "?"))
		if trades.has(String(m["trade"])):
			errs.append("%s: %s has a matter already" % [id, m["trade"]])
		trades[String(m["trade"])] = true
		var people: Dictionary = m["people"]
		var ends: Dictionary = m["ends"]
		if not people.values().any(func(p: Dictionary) -> bool: return String(p.get("in", "")) == "other"):
			errs.append("%s: nobody of the neighbour village is in it" % id)
		if not ends.has(LEFT):
			errs.append("%s: doing nothing is no end" % id)
		var given := {"poor": 1, "rich": 1}
		for role: String in people:
			if not (m["says"] as Dictionary).has(role):
				errs.append("%s: %s says nothing" % [id, role])
			else:
				var last: Dictionary = (m["says"][role] as Array).back()
				if last.has("if") and not (m["says"][role] as Array).any(func(r: Dictionary) -> bool: return not r.has("if")):
					errs.append("%s: %s may have nothing to say" % [id, role])
			for r: Dictionary in (m["says"] as Dictionary).get(role, []):
				for k: String in r.get("marks", []):
					given[k] = 1
		for k: String in (m["trace"] as Dictionary)["marks"]:
			given[k] = 1
		var by_word := {}
		for w: Dictionary in m["ways"]:
			for k: String in w.get("marks", []):
				given[k] = 1
			if String(w["at"]) != TRACE and not people.has(String(w["at"])):
				errs.append("%s: way %s is before nobody" % [id, w["id"]])
			if w.has("end"):
				by_word[String(w["end"])] = true
				if not ends.has(String(w["end"])):
					errs.append("%s: way %s ends nowhere" % [id, w["id"]])
			for k: String in ["pay", "cost"]:
				if w.has(k) and not (d["money"] as Dictionary).has(String(w[k])):
					errs.append("%s: way %s has no sum" % [id, w["id"]])
				if w.has(k) != String(w["label"]).contains("{%s}" % k):
					errs.append("%s: way %s does not say its price" % [id, w["id"]])
		if by_word.size() < 2:
			errs.append("%s: no real choice" % id)
		var rows: Array = (m["ways"] as Array) + (m["goal"] as Array) + [{"if": (m["trace"] as Dictionary)["needs"]}]
		for role: String in m["says"]:
			rows.append_array(m["says"][role])
		for r: Dictionary in rows:
			for k: String in (r.get("if", []) as Array) + (r.get("not", []) as Array):
				if not given.has(k):
					errs.append("%s: nobody ever gives the mark %s" % [id, k])
		var g: Dictionary = (m["goal"] as Array).back()
		if g.has("if"):
			errs.append("%s: the first step has no goal" % id)
		if not (m["goal"] as Array).any(func(r: Dictionary) -> bool: return String((people.get(String(r["who"]), {}) as Dictionary).get("in", "")) == "other"):
			errs.append("%s: no step leads into the neighbour village" % id)
		var looks := {}
		for e: String in ends:
			var ed: Dictionary = ends[e]
			if e != LEFT and not by_word.has(e):
				errs.append("%s: no way leads to %s" % [id, e])
			for k: String in ["sum", "look", "bark", "folk", "other", "road", "week"]:
				if not ed.has(k):
					errs.append("%s/%s: no %s" % [id, e, k])
			var sig := JSON.stringify(ed.get("look", []))
			if looks.has(sig) or sig == JSON.stringify(m["sight"]):
				errs.append("%s/%s: the village looks as it did" % [id, e])
			looks[sig] = true
			if String((ed.get("week", {}) as Dictionary).get("who", "")) in (ed.get("gone", []) as Array):
				errs.append("%s/%s: whoever has a word a week later has gone away" % [id, e])
			for p: Array in (ed.get("look", []) as Array) + (ed.get("other_look", []) as Array):
				if not props.is_empty() and not props.has(String(p[0])):
					errs.append("%s/%s: no prop %s" % [id, e, p[0]])
		for p: Array in (m["sight"] as Array) + ((m["trace"] as Dictionary)["prop"] as Array):
			if not props.is_empty() and not props.has(String(p[0])):
				errs.append("%s: no prop %s" % [id, p[0]])
		for pair: Array in (m["overheard"] as Array) + ends.values().map(func(e: Dictionary) -> Array: return e["bark"]):
			for l: String in pair:
				if l.length() > 30:
					errs.append("%s: too long to be called: %s" % [id, l])
		for k: String in ["title", "offer"]:
			if String((m.get("notice", {}) as Dictionary).get(k, "")) == "":
				errs.append("%s: no notice of it" % id)
		if not String((m.get("notice", {}) as Dictionary).get("offer", "")).contains("{village}") or not String((m.get("notice", {}) as Dictionary).get("offer", "")).contains("{dir}"):
			errs.append("%s: its notice does not say where" % id)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd validate:657")
	for e: Dictionary in d.get("errands", []):
		for k: String in ["pick", "title", "offer", "why", "label", "say"]:
			if not e.has(k):
				errs.append("errand %s: no %s" % [e.get("id", "?"), k])
		if not String(e.get("offer", "")).containsn("{dir}") or not String(e.get("offer", "")).contains("{pay}"):
			errs.append("errand %s: it does not say where or what for" % e.get("id", "?"))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd validate:663")
	return errs


# ------------------------------------------------------------------ save (PLYR, per slot; docs/SAVES.md)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "PLYR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(s: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slots.erase(s)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd on_leave_slot:682")
	_posts.erase(s)


## Before a load (ValleySession.load_valley): a save from before this must not keep the journey being left.
static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var b := HamletBook.of(session)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd begin_load:688")
	if b != null:
		b._slots.clear()
		b._posts.clear()


func to_dict(s: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if s < 0 or ((_slots.get(s, {}) as Dictionary).is_empty() and not _posts.has(s)):
		return {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd to_dict:696")
	return {"schema_version": SCHEMA_VERSION, "runs": runs(s).duplicate(true), "posts": posts(s).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s is int):
		return {"ok": false, "error": "PLYR.hamlets needs a slot"}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:702")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].hamlets is not a Dictionary" % int(s)}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:704")
	_slots.erase(int(s))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:705")
	_posts.erase(int(s))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:706")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:707")
	if dd.is_empty():
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:709")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("runs") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].hamlets: bad schema" % int(s)}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:711")
	var rs := {}
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:712")
	for h: Variant in (dd["runs"] as Dictionary):
		var r: Variant = PleaBook._whole(dd["runs"][h])      # JSON brings whole numbers back as floats
		if r is Dictionary and _sound(r):                     # a matter this version no longer has is let go
			rs[String(h)] = r
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:716")
	_slots[int(s)] = rs
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:717")
	var ps: Variant = PleaBook._whole(dd.get("posts", {}))
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:718")
	if ps is Dictionary and (ps as Dictionary).get("errands") is Array and (ps as Dictionary).has_all(["day", "n"]):
		ps["errands"] = (ps["errands"] as Array).filter(func(e: Variant) -> bool: return e is Dictionary and not errand_def(String((e as Dictionary).get("kind", ""))).is_empty() and (e as Dictionary).has_all(["id", "hid", "rec", "sid", "key", "name", "hours", "pay", "state", "day", "v"]))
		_posts[int(s)] = ps
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd from_dict:721")
	return {"ok": true, "error": ""}


static func _sound(r: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var m := def(r)
	zzt = LoadTrace.zz(zzt, "hamlet_book.gd _sound:726")
	return not m.is_empty() and r.has_all(["hid", "id", "state", "day", "marks", "people", "money", "other", "sid", "other_sid", "v", "place", "heard", "talkers", "end", "end_day", "sum", "folk_day", "other_day", "road"]) \
		and r["people"] is Dictionary and (m["people"] as Dictionary).keys().all(func(k: String) -> bool: return (r["people"] as Dictionary).has(k)) \
		and (String(r["end"]) == "" or (m["ends"] as Dictionary).has(String(r["end"])))
