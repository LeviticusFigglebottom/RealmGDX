class_name HamletBook
extends RefCounted
## Cloud MQ, the hamlets of the near country (docs/cloud/mq/HAMLETS.md): the state and the rules of what is going on in each. Every
## trade has one matter or more (themes/<theme>/hamlets/matters.json; `matter_for`: the world's draw); no two hamlets of a country share a trade while trades last, so each has its own.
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
const GOAL_MAX := 70                # of a step's "why", the deed the goal line names: with the place and the hour the plate holds it
const LEFT := "left"
const TRACE := "trace"
const HANDS := "hands"             # the step of work he does himself (a way's `hands`)

static var _data: Dictionary = {}
static var _data_theme := ""
## Tests only: true is the country as it was, where no village wants anything of him.
static var planted_nothing := false

var _slots: Dictionary = {}       # slot -> {hamlet id -> run}
var _posts: Dictionary = {}       # slot -> {day (of the last notice), n (how many), errands}


# ------------------------------------------------------------------ the data

static func data() -> Dictionary:
	if _data.is_empty() or _data_theme != ThemeData.active_id():
		_data_theme = ThemeData.active_id()
		var rel := ThemeData.rel(DATA_REL)
		var raw: Variant = DataRoot.load_json(rel) if FileAccess.file_exists(DataRoot.path(rel)) else {}
		_data = raw if raw is Dictionary else {}
		if _data.is_empty():
			_data = {"matters": []}             # a theme with villages of its own kind has no such matters yet
	return _data


static func rule(key: String) -> float:
	return float((data().get("rules", {}) as Dictionary).get(key, 0.0))


static func word(key: String, args: Dictionary = {}) -> String:
	return String((data().get("words", {}) as Dictionary).get(key, "")).format(args)


static func matter(id: String) -> Dictionary:
	for m: Dictionary in data()["matters"]:
		if String(m["id"]) == id:
			return m
	return {}


static var planted_first_only := false     # tests: as it was, every village of a trade in every world had the same matter


## The matter of the village `rec` in the world `sd`: of those its trade has, the one this world's draw gives it (QA AUDIT_14: two worlds, one
## story). {} when the trade has none. A run begun keeps its own (`run["matter"]`).
static func matter_for(rec: Dictionary, sd: int) -> Dictionary:
	var some: Array = (data()["matters"] as Array).filter(func(m: Dictionary) -> bool: return String(m["trade"]) == String(rec["trade"]))
	if some.is_empty():
		return {}
	return some[RealmRng.draw_int_range(sd, RealmRng.hash_string("matter:" + String(rec["hamlet_id"])) & 0x7fffffff, RealmRng.STREAM_QST_TWIST, 62, 0, 0, some.size() - 1) if not planted_first_only else 0]


## The first matter of a trade that is no village's own draw: the road's (RoadCompany.TRADE). {} when there is none.
static func matter_of_trade(trade: String) -> Dictionary:
	for m: Dictionary in data()["matters"]:
		if String(m["trade"]) == trade:
			return m
	return {}


static func def(run: Dictionary) -> Dictionary:
	return matter(String(run.get("matter", "")))


# ------------------------------------------------------------------ the subsystem

static func register(session: Object) -> HamletBook:
	var gs: Object = session.get(&"game_session") as Object if session != null else null
	if gs == null:
		return null
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	if cur is HamletBook:
		return cur as HamletBook
	var b := HamletBook.new()
	gs.call(&"register_subsystem", SUB_NAME, b)
	return b


static func of(session: Object) -> HamletBook:
	return register(session)


func runs(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {}
	return _slots[slot]


func run_of(slot: int, hid: String) -> Dictionary:
	return (_slots.get(slot, {}) as Dictionary).get(hid, {})


func run_by_quest(slot: int, qid: String) -> Dictionary:
	return run_of(slot, qid.trim_prefix(QUEST)) if qid.begins_with(QUEST) else {}


# ------------------------------------------------------------------ who it is

## Whole hours from 8 to 18 in which this resident is out of doors by their own day.
static func hours_out(r: Dictionary) -> int:
	var n := 0
	for h in range(8, 18):
		var kind := "home"
		for s: Array in r["schedule"]:
			if int(s[0]) <= h:
				kind = String(s[1])
		if kind in ["work", "centre"]:
			n += 1
	return n


## One person of `cast` by the first of `picks` that anybody there is, nobody of `used`, and nobody of `busy` where another of that
## kind is left. `houses`: the workhouses of the village's own trade, whose people come first. {} when the hamlet is empty.
static func pick(cast: Dictionary, picks: Array, used: Array, busy: Array, houses: Array, sd: int, key: int) -> Dictionary:
	var folk: Array = (cast.get("residents", []) as Array).filter(func(r: Dictionary) -> bool:
		return String(r["age_band"]) != "child" and not r.has("visitor") and not r.has("watch") and not (String(r["id"]) in used))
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
	return {}


## The houses in which the trade of the hamlet `rec` is carried on.
static func workhouses(rec: Dictionary) -> Array:
	var types: Array = []
	for t: Dictionary in SettlementPlanner.rules()["trades"]:
		if String(t["id"]) == String(rec["trade"]):
			types = t["work"]
	return (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["type"]) in types).map(func(b: Dictionary) -> String: return String(b["id"]))


## The house nearest to `bid` in the hamlet `rec`, "" when there is none.
static func next_door(rec: Dictionary, bid: String) -> String:
	var at := Vector2.INF
	for b: Dictionary in rec["buildings"]:
		if String(b["id"]) == bid:
			at = b["door"]
	var best := ""
	var best_m := INF
	for b: Dictionary in rec["buildings"]:
		if String(b["id"]) != bid and at.is_finite() and (b["door"] as Vector2).distance_to(at) < best_m:
			best_m = (b["door"] as Vector2).distance_to(at)
			best = String(b["id"])
	return best


## Where a person of a matter is to be met and when: [[from hour, to hour, place kind, place id], ...]. One with a trade stands before
## the workhouse, an innkeeper before the inn; the others before their own door in the morning and before the inn later.
static func hours_of(r: Dictionary, rec: Dictionary) -> Array:
	if String(r["role"]) == "innkeep" and String(r["work"]) != "":
		return [[7, 19, "queue", String(r["work"])]]
	if String(r["work"]) != "":
		return [[7, 18, "work", String(r["work"])]]
	# (Before a house and not on the green: "queue" is the one stand in the open that rain does not send them home from.)
	var out: Array = [[8, 12, "queue", String(r["home"])], [12, 18, "queue", String(r["home"])]]
	for b: Dictionary in rec["buildings"]:
		if String(b.get("role", "")) == "inn":      # theme-lint: ok (a role of the planner)
			out[1][3] = String(b["id"])
			break
	return out


# ------------------------------------------------------------------ a run

## `ctx`: {seed, day, rec, cast, other: {rec, cast}, place: {id, title, pos: Vector3}, head}. The same country gives the same run.
## {} when the hamlet's trade has no matter, or it has no neighbour, no place or nobody in it.
func begin(slot: int, ctx: Dictionary) -> Dictionary:
	var rec: Dictionary = ctx["rec"]
	var hid := String(ctx.get("hid", rec["hamlet_id"]))      # (the road's own matter has an id beside the village's: RoadCompany)
	var have := run_of(slot, hid)
	if not have.is_empty():
		return have
	# (the tests name one; the road's own matter goes by its trade: RoadCompany)
	var m := matter(String(ctx["matter"])) if ctx.has("matter") else (matter_of_trade(String(ctx["trade"])) if ctx.has("trade") else matter_for(rec, int(ctx.get("seed", 1))))
	var other: Dictionary = ctx.get("other", {})
	var place: Dictionary = ctx.get("place", {})
	if m.is_empty() or other.is_empty() or place.is_empty() or planted_nothing:
		return {}
	var sd := int(ctx.get("seed", 1))
	var key := RealmRng.hash_string("hamlet:" + hid) & 0x7fffffff
	var run := {"hid": hid, "id": String(rec["id"]), "matter": String(m["id"]), "state": "seen", "day": int(ctx["day"]), "marks": [], "people": {}, "money": {},
		"other": String((other["rec"] as Dictionary)["id"]), "sid": str(int(rec.get("settlement_id", 0))), "other_sid": str(int((other["rec"] as Dictionary).get("settlement_id", 0))),
		"v": {"village": String(rec["name"]), "other": String((other["rec"] as Dictionary)["name"]), "place": String(place["title"]), "head": String(ctx.get("head", "")), "dir": ""},
		"place": {"id": String(place["id"]), "cm": [roundi((place["pos"] as Vector3).x * 100.0), roundi((place["pos"] as Vector3).z * 100.0)]},
		"heard": 0, "end": "", "end_day": -1, "sum": "", "folk_day": -1, "other_day": -1, "road": []}
	var used: Array = []
	# Somebody who has a part in another village's matter already is left out of this one where there is anybody else.
	var busy: Array = []
	for o: Dictionary in runs(slot).values():
		for p: Dictionary in (o["people"] as Dictionary).values():
			busy.append(String(p["key"]))
	for role: String in (m["people"] as Dictionary):
		var pd: Dictionary = m["people"][role]
		var far := String(pd.get("in", "")) == "other"
		var from: Dictionary = other if far else ctx
		var r := pick(from["cast"], pd["pick"], used, busy, workhouses(from["rec"]), sd, key)
		if r.is_empty():
			return {}
		used.append(String(r["id"]))
		run["people"][role] = {"key": String(r["id"]), "name": String(r["name"]), "home": String(r["home"]), "far": 1 if far else 0, "hours": hours_of(r, from["rec"])}
	var by := next_door(rec, String(((run["people"].values()[0] as Dictionary)["hours"] as Array)[0][3]))
	var talk: Array = []
	for _n in 2:                       # two neighbours who have it over with each other, in sight of the workhouse
		var g := pick(ctx["cast"], ["home", "elder"], used, busy, [], sd, key + 1)
		if not g.is_empty() and by != "":
			used.append(String(g["id"]))
			talk.append({"key": String(g["id"]), "hours": [[8, 18, "queue", by]]})
	run["talkers"] = talk
	var i := 0
	for k: String in (data()["money"] as Dictionary):
		var span: Array = data()["money"][k]
		run["money"][k] = RealmRng.draw_int_range(sd, key, RealmRng.STREAM_QST_TWIST, 10 + i, 0, int(span[0]) / 5, int(span[1]) / 5) * 5
		i += 1
	var wealth := int(rec.get("wealth", 1))
	if wealth <= 0:
		mark(run, "poor")
	elif wealth >= 2:
		mark(run, "rich")
	runs(slot)[hid] = run
	return run


static func has(run: Dictionary, m: String) -> bool:
	return m in (run["marks"] as Array)


static func mark(run: Dictionary, m: String) -> void:
	if not has(run, m):
		(run["marks"] as Array).append(m)


static func fits(run: Dictionary, row: Dictionary) -> bool:
	return (row.get("if", []) as Array).all(func(m: String) -> bool: return has(run, m)) and not (row.get("not", []) as Array).any(func(m: String) -> bool: return has(run, m))


static func open(run: Dictionary) -> bool:
	return String(run.get("state", "")) in ["seen", "asked"]


## Over, by his word or without him. (One whose notice only hangs at home, "posted", is neither open nor over.)
static func over(run: Dictionary) -> bool:
	return String(run.get("state", "")) in ["ended", "said"]


## The names, the places and the sums of a run's words. Two of one first name are called by both.
static func args(run: Dictionary) -> Dictionary:
	var out: Dictionary = (run["v"] as Dictionary).duplicate()
	var firsts := {}
	for p: Dictionary in (run["people"] as Dictionary).values():
		var f := String(p["name"]).get_slice(" ", 0)
		firsts[f] = int(firsts.get(f, 0)) + 1
	for role: String in (run["people"] as Dictionary):
		var nm := String(run["people"][role]["name"])
		out[role] = nm.get_slice(" ", 0) if int(firsts[nm.get_slice(" ", 0)]) == 1 else nm
	var m := def(run)
	out["title"] = String(m.get("title", ""))
	out["about"] = String(m.get("about", ""))
	out["pay"] = VoiceWords.money(int((run["money"] as Dictionary).get("hush", 0)))
	out["cost"] = VoiceWords.money(int((run["money"] as Dictionary).get("debt", 0)))
	return out


static func fill(run: Dictionary, text: String) -> String:
	return text.format(args(run))


## A text of the data for this run: words, or the first of its rows that fits.
static func text_of(run: Dictionary, v: Variant) -> String:
	if v is String:
		return fill(run, v)
	for row: Dictionary in (v as Array if v is Array else []):
		if fits(run, row):
			return fill(run, String(row["say"]))
	return ""


## The role a resident has in a run, "" for none.
static func role_of(run: Dictionary, key: String) -> String:
	for role: String in (run.get("people", {}) as Dictionary):
		if String(run["people"][role]["key"]) == key:
			return role
	return ""


## Whether `role` has something to say that is not what they said last.
static func has_news(run: Dictionary, role: String) -> bool:
	var rows: Array = (def(run)["says"] as Dictionary).get(role, [])
	for i in rows.size():
		if fits(run, rows[i]):
			return int((run.get("said", {}) as Dictionary).get(role, -1)) != i
	return false


## `role` is asked: what they say now. The marks of it are his from here on.
static func ask(run: Dictionary, role: String) -> String:
	var rows: Array = (def(run)["says"] as Dictionary).get(role, [])
	for i in rows.size():
		var row: Dictionary = rows[i]
		if fits(run, row):
			(run.get_or_add("said", {}) as Dictionary)[role] = i
			for m: String in row.get("marks", []):
				mark(run, m)
			mark(run, "met_" + role)
			if String(run["state"]) == "seen":
				run["state"] = "asked"
			return fill(run, String(row["say"]))
	return ""


## What anybody else of the village says when asked.
static func hint(run: Dictionary) -> String:
	var out := fill(run, String(def(run)["hint"]))
	if String((run["v"] as Dictionary)["head"]) != "" and not (run["people"] as Dictionary).values().any(func(p: Dictionary) -> bool: return String(p["name"]) == String(run["v"]["head"])):
		out += " " + word("hint_head", args(run))
	return out


## Whether what lies outside is to be found: somebody has spoken of the place.
static func trace_open(run: Dictionary) -> bool:
	if has(run, "came") or has(run, "alone") or bool(hands(run).get("walk", false)):      # nobody sits by the road any more
		return false
	return open(run) and ((def(run)["trace"] as Dictionary).get("needs", []) as Array).all(func(m: String) -> bool: return has(run, m))


## What he can say or do before `role` (or at "trace") now: [{id, label, cost, pay}].
static func ways(run: Dictionary, role: String) -> Array:
	var out: Array = []
	if not open(run) or (role != TRACE and not has(run, "met_" + role)):
		return out
	var busy := not planted_both_ends and not (run.get(HANDS, {}) as Dictionary).is_empty()      # he has given his word and the work waits: no other end beside it (QA AUDIT_14: he burnt the grain and sold it in one talk)
	for w: Dictionary in def(run)["ways"]:
		if busy and w.has("end"):
			continue
		if String(w["at"]) == role and fits(run, w) and String(w["id"]) != String((run.get(HANDS, {}) as Dictionary).get("way", "")):
			out.append({"id": String(w["id"]), "label": fill(run, String(w["label"])), "cost": int((run["money"] as Dictionary).get(String(w.get("cost", "")), 0)),
				"pay": int((run["money"] as Dictionary).get(String(w.get("pay", "")), 0)), "hours": int(w.get("hours", 0)), "end": String(w.get("end", "")), "hands": w.has(HANDS)})
	return out


# ------------------------------------------------------------------ the work he does himself (a way with `hands`)

## The work in hand: the way's `hands` with {way, role, done}, {} for none.
static func hands(run: Dictionary) -> Dictionary:
	var h: Dictionary = run.get(HANDS, {})
	if h.is_empty() or not open(run):
		return {}
	for w: Dictionary in def(run)["ways"]:
		if String(w["id"]) == String(h["way"]) and w.has(HANDS):
			return (w[HANDS] as Dictionary).merged({"way": h["way"], "role": h["role"], "done": int(h["done"]), "hours": int(w.get("hours", 0))})
	return {}


## He says he will do it: what they answer, and the work waits. "" when the way is not open or asks for no work.
static func set_to(run: Dictionary, role: String, id: String) -> String:
	for w: Dictionary in ways(run, role):
		if String(w["id"]) == id and bool(w[HANDS]):
			run[HANDS] = {"way": id, "role": role, "done": 0}
			if String(run["state"]) == "seen":
				run["state"] = "asked"
			return text_of(run, hands(run)["begin"])
	return ""


## One piece of the work done: its words; with the last of them the way itself is done. {say, over: what came of it, "" before the last, hours}.
static func lend_a_hand(run: Dictionary, day: int) -> Dictionary:
	var h := hands(run)
	if h.is_empty():
		return {}
	var n := int(h["done"])
	(run[HANDS] as Dictionary)["done"] = n + 1
	var out := {"say": fill(run, String((h["steps"] as Array)[n])), "over": "", "hours": h["hours"], "way": h["way"]}
	if n + 1 >= int(h["n"]):
		run.erase(HANDS)
		out["over"] = take(run, String(h["role"]), String(h["way"]), day)
	return out


## One way done (the purse and the clock are the provider's): its words, its marks, its end. "" when it is not open.
static func take(run: Dictionary, role: String, id: String, day: int) -> String:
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
	return ""


static func close(run: Dictionary, end: String, day: int) -> void:
	run["end"] = end
	run["end_day"] = day
	run["state"] = "ended"
	run.erase(HANDS)
	run["sum"] = text_of(run, end_of(run).get("sum", ""))


static func end_of(run: Dictionary) -> Dictionary:
	return (def(run).get("ends", {}) as Dictionary).get(String(run.get("end", "")), {})


## Whether it has waited for him long enough: longer when he has asked.
static func due_left(run: Dictionary, day: int) -> bool:
	return open(run) and day - int(run["day"]) >= int(rule("left_days" if String(run["state"]) == "seen" else "asked_days"))


## The next step: {who: role or "trace", why}. {} when it is over.
static func goal(run: Dictionary) -> Dictionary:
	if not open(run):
		return {}
	var h := hands(run)
	if not h.is_empty():
		return {"who": HANDS, "why": fill(run, String(h["why"]))}
	for g: Dictionary in def(run)["goal"]:
		if fits(run, g) and (String(g["who"]) != TRACE or trace_open(run)):
			return {"who": String(g["who"]), "why": fill(run, String(g["why"]))}
	return {}


## The one of its village with whom it begins: the last row of the goal, which holds when he knows nothing yet.
static func first_of(run: Dictionary) -> String:
	for i in range((def(run)["goal"] as Array).size() - 1, -1, -1):
		var who := String(def(run)["goal"][i]["who"])
		if (run["people"] as Dictionary).has(who):
			return who
	return ""


## What he is to do, where, and by when: "Halafell, north-west of here: ask Klaaven who cuts the nets, before six in the evening."
## `dir`: the way there from where he stands, "" when he is there. `hour`: the clock's, below 0 when nobody has asked it.
static func objective(run: Dictionary, dir := "", hour := -1.0) -> String:
	var g := goal(run)
	if g.is_empty():
		return ""
	var a := args(run)
	a["why"] = g["why"]
	a["way"] = word("goal_way", {"dir": dir}) if dir != "" else ""
	if String(g["who"]) == TRACE:
		return word("objective_trace", a)
	if String(g["who"]) == HANDS:
		var h := hands(run)
		if bool(h.get("walk", false)):
			return word("objective_walk", a)
		var by := {"here": a["village"], "other": a["other"], "trace": a["place"]}
		a.merge({"place": by[h["at"]], "done": h["done"], "all": int(h["n"])}, true)
		return word("objective_hands", a)
	var p: Dictionary = run["people"][String(g["who"])]
	a["where"] = a["other"] if int(p["far"]) == 1 else a["village"]
	a["when"] = when_out(p["hours"], hour)
	return word("objective", a)


## The hours in which somebody is out of doors, told from now: ", before six in the evening", and once they have gone in
## ", after seven in the morning".
static func when_out(hours: Array, hour := -1.0) -> String:
	var from := int(hours[0][0])
	var to := int(hours.back()[1])
	if hour < 0.0 or word("clock_%d" % from) == "" or word("clock_%d" % to) == "":
		return word("goal_by_day")
	return word("goal_till", {"to": word("clock_%d" % to)}) if hour >= from and hour < to else word("goal_from", {"from": word("clock_%d" % from)})


# ------------------------------------------------------------------ what hangs on the board at home

## The small errands of the slot, the newest last: [{id, kind, hid, rec, key, name, hours, pay, state (posted, taken, done, lapsed), day, v}].
func errands(slot: int) -> Array:
	return _posts.get_or_add(slot, {"day": -1, "n": 0, "errands": []})["errands"]


func posts(slot: int) -> Dictionary:
	errands(slot)
	return _posts[slot]


static func errand_def(kind: String) -> Dictionary:
	for e: Dictionary in data().get("errands", []):
		if String(e["id"]) == kind:
			return e
	return {}


## One notice of today from the country, once a day: a village's own matter while there are any he has not been to, else a small
## errand to somebody there. `near`: the villages' contexts (as `begin` wants them), the nearest first; `dirs`: hamlet id -> the
## way there in a word. {kind: "matter" | "errand", hid} of what was posted, {} for none.
func post(slot: int, near: Array, dirs: Dictionary, day: int, sd: int) -> Dictionary:
	var p := posts(slot)
	var rule_n: Dictionary = data().get("notices", {})
	if near.is_empty() or rule_n.is_empty() or int(p["day"]) >= day or planted_nothing:
		return {}
	var first := int(p["day"]) < 0
	p["day"] = day
	for e: Dictionary in errands(slot):
		if String(e["state"]) == "posted" and day - int(e["day"]) >= int(rule_n["stays_days"]):
			e["state"] = "lapsed"
	p["errands"] = errands(slot).filter(func(e: Dictionary) -> bool: return String(e["state"]) in ["posted", "taken"] or day - int(e["day"]) < 30)
	var n := int(p["n"])
	p["n"] = n + 1
	var plan: Array = rule_n["first"]
	var want := String(plan[n]) if n < plan.size() else ("errand" if n % 2 == 0 else "matter")
	if want == "matter" or first:
		for ctx: Dictionary in near:
			if not run_of(slot, String(ctx["rec"]["hamlet_id"])).is_empty():
				continue
			var run := begin(slot, ctx)
			if not run.is_empty():
				run["state"] = "posted"
				run["v"]["dir"] = dirs[run["hid"]]
				return {"kind": "matter", "hid": run["hid"]}
	return _post_errand(slot, near, dirs, day, sd, n)


func _post_errand(slot: int, near: Array, dirs: Dictionary, day: int, sd: int, n: int) -> Dictionary:
	var kinds: Array = data().get("errands", [])
	var ctx: Dictionary = near[n % near.size()]
	var rec: Dictionary = ctx["rec"]
	var key := RealmRng.hash_string("hamlet_errand:%d" % n) & 0x7fffffff
	var busy: Array = errands(slot).map(func(e: Dictionary) -> String: return String(e["key"]))
	for r: Dictionary in runs(slot).values():
		busy.append_array((r["people"] as Dictionary).values().map(func(x: Dictionary) -> String: return String(x["key"])))
		busy.append_array((r["talkers"] as Array).map(func(x: Dictionary) -> String: return String(x["key"])))
	if kinds.is_empty():
		return {}
	var start := RealmRng.draw_int_range(sd, 7, RealmRng.STREAM_QST_TWIST, 60, 0, 0, kinds.size() - 1)
	var d: Dictionary = kinds[(start + n) % kinds.size()]
	var who := pick(ctx["cast"], d["pick"], [], busy, workhouses(rec), sd, key)
	if who.is_empty():
		return {}
	var span: Array = data()["money"]["errand"]
	var e := {"id": "e%d" % n, "kind": String(d["id"]), "hid": String(rec["hamlet_id"]), "rec": String(rec["id"]), "sid": str(int(rec.get("settlement_id", 0))), "key": String(who["id"]),
		"name": String(who["name"]), "hours": hours_of(who, rec), "pay": RealmRng.draw_int_range(sd, key, RealmRng.STREAM_QST_TWIST, 61, 0, int(span[0]), int(span[1])), "state": "posted", "day": day,
		"v": {"village": String(rec["name"]), "dir": dirs[rec["hamlet_id"]]}}
	errands(slot).append(e)
	return {"kind": "errand", "hid": e["hid"]}


static func errand_text(e: Dictionary, key: String) -> String:
	var a: Dictionary = (e["v"] as Dictionary).duplicate()
	a["who"] = String(e["name"]).get_slice(" ", 0)
	a["pay"] = VoiceWords.money(int(e["pay"]))
	a["Dir"] = String(a["dir"]).left(1).to_upper() + String(a["dir"]).substr(1)
	var t := String(errand_def(String(e["kind"])).get(key, "")).format(a)
	return t.left(1).to_upper() + t.substr(1) if key == "offer" else t


static func errand_objective(e: Dictionary, dir := "", hour := -1.0) -> String:
	return word("errand_objective", {"village": e["v"]["village"], "way": word("goal_way", {"dir": dir}) if dir != "" else "", "why": errand_text(e, "why"),
		"when": when_out(e["hours"], hour)})


func errand_by_quest(slot: int, qid: String) -> Dictionary:
	for e: Dictionary in errands(slot):
		if qid == QUEST + String(e["id"]):
			return e
	return {}


## The rows of the notice board (ValleyQuestBoard.notices): a village's matter until he rides there, an errand for its few days.
func board_rows(slot: int) -> Array:
	var out: Array = []
	for run: Dictionary in runs(slot).values():
		if String(run["state"]) == "posted" or (String(run["state"]) == "asked" and has(run, "notice")):
			var n: Dictionary = def(run)["notice"]
			out.append({"quest_id": QUEST + String(run["hid"]), "title": fill(run, String(n["title"])), "offer": fill(run, String(n["offer"])), "objective": objective(run) if open(run) else "",
				"settlement_id": String(run["sid"]).to_int(), "settlement_name": run["v"]["village"], "accepted": open(run)})
	for e: Dictionary in errands(slot):
		if String(e["state"]) in ["posted", "taken"]:
			out.append({"quest_id": QUEST + String(e["id"]), "title": errand_text(e, "title"), "offer": errand_text(e, "offer"), "objective": errand_objective(e),
				"settlement_id": String(e["sid"]).to_int(), "settlement_name": e["v"]["village"], "accepted": String(e["state"]) == "taken"})
	out.reverse()                                   # the newest first
	return out


# ------------------------------------------------------------------ what is left of it

## Who has a word for him from a week after the end: {role, say, give}; {} before, long after, and once it is said.
static func after(run: Dictionary, day: int) -> Dictionary:
	var since := day - int(run.get("end_day", -1))
	if String(run.get("state", "")) != "ended" or since < int(rule("after_days")) or since > int(rule("after_days") + rule("after_for")):
		return {}
	var w: Dictionary = end_of(run).get("week", {})
	var g: Dictionary = w.get("gift", {})         # a thing instead of the coin (TownSavedFor.give), with its own words
	return {"role": String(w["who"]), "say": text_of(run, w["say"]), "give": int(w.get("give", 0)), "gift": {} if g.is_empty() else {"id": String(g["id"]),
		"sid": String(run["other_sid" if String(g.get("in", "here")) == "other" else "sid"]).to_int(), "by": String(args(run).get(String(g.get("by", "")), "")), "say": text_of(run, g["say"])}} if not w.is_empty() else {}


## Whoever never comes round again after the end (`ever`: one who lies on, one he has made an enemy of): what `role` says to him on `day`,
## the next of their lines each day they meet, the last of them for good. "" for anybody else, and while a word of the week is due.
static func ever(run: Dictionary, role: String, day: int) -> String:
	var ev: Dictionary = end_of(run).get("ever", {}) if over(run) else {}
	if role == "" or String(ev.get("who", "")) != role:
		return ""
	var at: Array = run.get("ever", [-1, -1])             # [which line, on what day]
	if int(at[1]) != day:
		at = [mini(int(at[0]) + 1, (ev["say"] as Array).size() - 1), day]
		run["ever"] = at
	return fill(run, String((ev["say"] as Array)[int(at[0])]))


## The one whose door and talk stay shut to him after the end: {key, name, far}, {} for none.
static func shut(run: Dictionary) -> Dictionary:
	var ev: Dictionary = end_of(run).get("ever", {}) if over(run) else {}
	return (run["people"] as Dictionary).get(String(ev.get("who", "")), {}) if bool(ev.get("shut", false)) else {}


## The props before the workhouse of the hamlet `rec_id`, as the data has them.
static func look(run: Dictionary, rec_id: String) -> Array:
	if String(run["id"]) == rec_id:
		return end_of(run).get("look", []) if over(run) else def(run)["sight"]
	return end_of(run).get("other_look", []) if String(run["other"]) == rec_id and over(run) else []


## What anybody of the hamlet `rec_id` says of it when it is over, "" when it is no business of theirs.
static func folk(run: Dictionary, rec_id: String) -> String:
	if not over(run):
		return ""
	var e := end_of(run)
	return text_of(run, e.get("folk", "")) if String(run["id"]) == rec_id else (text_of(run, e.get("other", "")) if String(run["other"]) == rec_id else "")


## Whether people speak of the end at the Chronicle's minute `tick`: from an hour after it on.
static func known(run: Dictionary, tick: int) -> bool:
	return over(run) and tick >= int(run.get("end_tick", int(run["end_day"]) * 1440 + 1380)) + 60


## What the village says of it at `tick`: on the evening of the day itself what it is like now, from the next day on what came of it.
static func says_of_it(run: Dictionary, rec_id: String, tick: int) -> String:
	if not known(run, tick):
		return ""
	if tick / 1440 > int(run["end_day"]):
		return folk(run, rec_id)
	return text_of(run, end_of(run).get("eve", "")) if String(run["id"]) == rec_id else ""


## Whether `text` speaks of the resident `key` as of somebody else.
static func names_them(run: Dictionary, key: String, text: String) -> bool:
	var role := role_of(run, key)
	return role != "" and text.contains(String(args(run)[role]))


## What stays there of it to be looked at: {name, say}, {} for none.
static func keep(run: Dictionary) -> Dictionary:
	var k: Dictionary = end_of(run).get("keep", {}) if over(run) else {}
	return {"name": fill(run, String(k["name"])), "say": fill(run, String(k["say"]))} if not k.is_empty() else {}


## What its businesses ask more or less for now, in basis points.
static func price_bp(run: Dictionary, day: int) -> int:
	return int(end_of(run).get("price_bp", 0)) if over(run) and day - int(run["end_day"]) <= int(rule("after_days") + rule("after_for")) else 0


## The hours of a day for those a matter concerns: {resident id: [[from, to, kind, place id], ...]}, at home day and night (`away`)
## for one who has gone away.
func bidden(slot: int, day: int) -> Dictionary:
	var out := {}
	for run: Dictionary in runs(slot).values():
		var gone: Array = end_of(run).get("gone", []) if over(run) and day > int(run["end_day"]) else []
		var has_word := String(after(run, day).get("role", ""))
		if not over(run) or day - int(run["end_day"]) <= int(rule("after_days") + rule("after_for")):
			for t: Dictionary in run["talkers"]:
				out.get_or_add(String(t["key"]), t["hours"])
		for role: String in (run["people"] as Dictionary):
			var p: Dictionary = run["people"][role]
			if role in gone or (role == "carrier" and open(run)):      # (out on the road: nobody meets them at home meanwhile)
				out[String(p["key"])] = [[0, 24, "home", String(p["home"])]]
			elif (not over(run) or role == has_word) and not (out.has(String(p["key"])) and away(out[String(p["key"])])):
				out[String(p["key"])] = p["hours"]
	return out


## (A person of a small errand keeps hours for it too.)
func bidden_errands(slot: int, out: Dictionary) -> Dictionary:
	for e: Dictionary in errands(slot):
		if String(e["state"]) in ["posted", "taken"]:
			out.get_or_add(String(e["key"]), e["hours"])
	return out


## Hours that say: gone away.
static func away(hours: Array) -> bool:
	return hours.size() == 1 and int(hours[0][0]) == 0 and int(hours[0][1]) == 24


static var planted_both_ends := false     # tests: as it was, the other ends stood open while his own work waited
static var planted_says_nothing := false  # tests: as it was, the journal learnt nothing
static var planted_all_know := false      # tests: as it was, a stranger's first talk in the village had a question about it


## Does he know that there is a matter at all? He took its notice, or one of those it concerns has spoken to him, or he found the thing. Before
## that nobody else is asked about it (U, 31 December: twelve people, three of them children, were to be asked about a saw he had never heard of).
static func heard_of(run: Dictionary) -> bool:
	return planted_all_know or String(run.get("state", "")) == "asked" or not (run.get("marks", []) as Array).is_empty()


## What the journal keeps of it: what was said of the village, then each thing he has learnt there, in the order he learnt it (QA AUDIT_14: the
## page said "Something is wrong" from the first step to the last).
static func learnt(run: Dictionary) -> Array[String]:
	var m := def(run)
	var out: Array[String] = [word("seen_road", args(run)) if RoadCompany.is_road(run) else String(m["breath"]).left(1).to_upper() + String(m["breath"]).substr(1) + "."]
	if planted_says_nothing:
		return out
	for k: String in run["marks"]:
		if (m["learnt"] as Dictionary).has(k):
			out.append(fill(run, String(m["learnt"][k])))
	return out


## Who spoke to him of it first, by their whole name; before anybody has, the one with whom it begins.
static func asker(run: Dictionary) -> String:
	for k: String in run["marks"]:
		if k.begins_with("met_") and (run["people"] as Dictionary).has(k.trim_prefix("met_")):
			return String(run["people"][k.trim_prefix("met_")]["name"])
	return String((run["people"].get(first_of(run), {}) as Dictionary).get("name", ""))


## Every text of a matter that gives the mark `k`: [[who says it ("trace": the thing outside), the words]].
static func _telling(m: Dictionary, k: String) -> Array:
	var out: Array = []
	for role: String in m["says"]:
		for r: Dictionary in m["says"][role]:
			if k in r.get("marks", []):
				out.append([role, r["say"]])
	if k in (m["trace"] as Dictionary)["marks"]:
		out.append([TRACE, m["trace"]["say"]])
	for w: Dictionary in m["ways"]:
		if k in w.get("marks", []):
			out.append([w["at"], w.get("say", "")])
	return out


# ------------------------------------------------------------------ the data's faults

static func validate(d: Dictionary, props: Array = []) -> Array[String]:
	var errs: Array[String] = []
	var trades := {}                      # the matters' names
	var works := {}                       # no two villages ask for the same work
	for m: Dictionary in d.get("matters", []):
		var id := String(m.get("id", "?"))
		if trades.has(id):
			errs.append("%s: there twice" % id)
		trades[id] = true
		var people: Dictionary = m["people"]
		var ends: Dictionary = m["ends"]
		if not people.values().any(func(p: Dictionary) -> bool: return String(p.get("in", "")) == "other"):
			errs.append("%s: nobody of the neighbour village is in it" % id)
		if not ends.has(LEFT):
			errs.append("%s: doing nothing is no end" % id)
		if not String(m.get("arrive", "")).contains("{%s}" % String((m["goal"] as Array).back()["who"])) and not bool(m.get("road", false)):
			errs.append("%s: nobody by name meets him as he arrives" % id)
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
		var worked := 0
		for w: Dictionary in m["ways"]:
			for k: String in w.get("marks", []):
				given[k] = 1
			if String(w["at"]) != TRACE and not people.has(String(w["at"])):
				errs.append("%s: way %s is before nobody" % [id, w["id"]])
			if w.has(HANDS):
				var h: Dictionary = w[HANDS]
				worked += 1
				if (h.get("steps", []) as Array).size() != int(h.get("n", 0)) or not h.has_all(["begin", "prompt", "why", "model"]) or not (String(h.get("at", "")) in ["here", "other", TRACE] or bool(h.get("walk", false))) or w.has("cost") or w.has("pay"):
					errs.append("%s: the work of way %s is not whole" % [id, w["id"]])
				if not props.is_empty() and not props.has(String(h.get("model", ""))):
					errs.append("%s: no prop %s" % [id, h.get("model", "")])
				if works.has(String(h.get("prompt", ""))):
					errs.append("%s: the same work as elsewhere" % id)
				works[String(h.get("prompt", ""))] = true
			if w.has("end"):
				by_word[String(w["end"])] = true
				if not ends.has(String(w["end"])):
					errs.append("%s: way %s ends nowhere" % [id, w["id"]])
			for k: String in ["pay", "cost"]:
				if w.has(k) and not (d["money"] as Dictionary).has(String(w[k])):
					errs.append("%s: way %s has no sum" % [id, w["id"]])
				if w.has(k) != String(w["label"]).contains("{%s}" % k):
					errs.append("%s: way %s does not say its price" % [id, w["id"]])
		if worked == 0:
			errs.append("%s: nothing in it is done by his own hands" % id)
		if by_word.size() < 2:
			errs.append("%s: no real choice" % id)
		var rows: Array = (m["ways"] as Array) + (m["goal"] as Array) + [{"if": (m["trace"] as Dictionary)["needs"]}]
		for role: String in m["says"]:
			rows.append_array(m["says"][role])
		for k: String in given:
			if not (k in ["poor", "rich"]) and String((m.get("learnt", {}) as Dictionary).get(k, "")) == "":
				errs.append("%s: the journal does not say what he has learnt with %s" % [id, k])
		for k: String in m.get("learnt", {}):
			if not given.has(k):
				errs.append("%s: the journal knows a mark nobody gives: %s" % [id, k])
		for r: Dictionary in rows:
			for k: String in (r.get("if", []) as Array) + (r.get("not", []) as Array):
				if not given.has(k):
					errs.append("%s: nobody ever gives the mark %s" % [id, k])
		var g: Dictionary = (m["goal"] as Array).back()
		if g.has("if"):
			errs.append("%s: the first step has no goal" % id)
		for step: Dictionary in m["goal"]:
			if String(step["why"]).length() > GOAL_MAX:
				errs.append("%s: too long for the goal line: %s" % [id, step["why"]])
			if String(step["who"]) != TRACE and not String(step["why"]).contains("{%s}" % String(step["who"])):
				errs.append("%s: the goal line does not say whom to speak with: %s" % [id, step["why"]])
			var last := String((step.get("if", [""]) as Array).back())
			for t: Array in _telling(m, last) if last != "" else []:      # whoever or whatever leads there names whom he goes to next, or the place
				var next := "{place}" if String(step["who"]) == TRACE else "{%s}" % String(step["who"])
				if String(t[0]) != String(step["who"]) and not String(t[1]).contains(next):
					errs.append("%s: nobody sends him to %s after '%s': %s" % [id, step["who"], last, String(t[1]).left(60)])
		# (The road's own begins with somebody of the neighbour village: he need not go there for them.)
		if not bool(m.get("road", false)) and not (m["goal"] as Array).any(func(r: Dictionary) -> bool: return String((people.get(String(r["who"]), {}) as Dictionary).get("in", "")) == "other"):
			errs.append("%s: no step leads into the neighbour village" % id)
		var looks := {}
		for e: String in ends:
			var ed: Dictionary = ends[e]
			var gift: Dictionary = (ed.get("week", {}) as Dictionary).get("gift", {})
			if not gift.is_empty() and (SavedFor.thing(String(gift.get("id", ""))).is_empty() or not gift.has("say") or not people.has(String(gift.get("by", ed["week"]["who"]))) or int(ed["week"].get("give", 0)) <= 0):
				errs.append("%s/%s: the thing it is thanked with is none, has no words, or no sum in its place" % [id, e])
			if e != LEFT and not by_word.has(e):
				errs.append("%s: no way leads to %s" % [id, e])
			if e != LEFT:
				for k: String in ["eve", "regard", "keep"]:
					if not ed.has(k):
						errs.append("%s/%s: no %s" % [id, e, k])
			for k: String in ["sum", "look", "greet", "bark", "folk", "other", "road", "week"]:
				if not ed.has(k):
					errs.append("%s/%s: no %s" % [id, e, k])
			if ed.has("ever"):
				var ev: Dictionary = ed["ever"]
				if not people.has(String(ev.get("who", ""))) or String(ev["who"]) in (ed.get("gone", []) as Array) or (ev.get("say", []) as Array).size() < 3:
					errs.append("%s/%s: who never comes round is nobody there, or has fewer than three lines" % [id, e])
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
			for l: String in pair + ends.values().map(func(e: Dictionary) -> String: return String(e.get("greet", ""))):
				if l.length() > 30:
					errs.append("%s: too long to be called: %s" % [id, l])
		for k: String in ["title", "offer"]:
			if String((m.get("notice", {}) as Dictionary).get(k, "")) == "":
				errs.append("%s: no notice of it" % id)
		if not String((m.get("notice", {}) as Dictionary).get("offer", "")).contains("{village}") or not String((m.get("notice", {}) as Dictionary).get("offer", "")).contains("{dir}"):
			errs.append("%s: its notice does not say where" % id)
	for e: Dictionary in d.get("errands", []):
		for k: String in ["pick", "title", "offer", "why", "label", "say"]:
			if not e.has(k):
				errs.append("errand %s: no %s" % [e.get("id", "?"), k])
		if not String(e.get("offer", "")).containsn("{dir}") or not String(e.get("offer", "")).contains("{pay}"):
			errs.append("errand %s: it does not say where or what for" % e.get("id", "?"))
	return errs


# ------------------------------------------------------------------ save (PLYR, per slot; docs/SAVES.md)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)
	_posts.erase(s)


## Before a load (ValleySession.load_valley): a save from before this must not keep the journey being left.
static func begin_load(session: Object) -> void:
	var b := HamletBook.of(session)
	if b != null:
		b._slots.clear()
		b._posts.clear()


func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or ((_slots.get(s, {}) as Dictionary).is_empty() and not _posts.has(s)):
		return {}
	return {"schema_version": SCHEMA_VERSION, "runs": runs(s).duplicate(true), "posts": posts(s).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.hamlets needs a slot"}
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].hamlets is not a Dictionary" % int(s)}
	_slots.erase(int(s))
	_posts.erase(int(s))
	var dd: Dictionary = d
	if dd.is_empty():
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("runs") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].hamlets: bad schema" % int(s)}
	var rs := {}
	for h: Variant in (dd["runs"] as Dictionary):
		var r: Variant = PleaBook._whole(dd["runs"][h])      # JSON brings whole numbers back as floats
		if r is Dictionary and _sound(r):                     # a matter this version no longer has is let go
			rs[String(h)] = r
	_slots[int(s)] = rs
	var ps: Variant = PleaBook._whole(dd.get("posts", {}))
	if ps is Dictionary and (ps as Dictionary).get("errands") is Array and (ps as Dictionary).has_all(["day", "n"]):
		ps["errands"] = (ps["errands"] as Array).filter(func(e: Variant) -> bool: return e is Dictionary and not errand_def(String((e as Dictionary).get("kind", ""))).is_empty() and (e as Dictionary).has_all(["id", "hid", "rec", "sid", "key", "name", "hours", "pay", "state", "day", "v"]))
		_posts[int(s)] = ps
	return {"ok": true, "error": ""}


static func _sound(r: Dictionary) -> bool:
	var m := def(r)
	return not m.is_empty() and r.has_all(["hid", "id", "state", "day", "marks", "people", "money", "other", "sid", "other_sid", "v", "place", "heard", "talkers", "end", "end_day", "sum", "folk_day", "other_day", "road"]) \
		and r["people"] is Dictionary and (m["people"] as Dictionary).keys().all(func(k: String) -> bool: return (r["people"] as Dictionary).has(k)) \
		and (String(r["end"]) == "" or (m["ends"] as Dictionary).has(String(r["end"])))
