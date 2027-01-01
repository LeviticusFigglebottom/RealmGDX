class_name WishPleas
extends RefCounted
## Cloud MQ, spec G047: the wishes of the town's own people that a living person stops (the people lane's PeopleAmbitions, its
## situation `ambition_blocked`) as pleas of the same book (PleaBook, ValleyPleas). What is different from the board's other
## notices: both sides are residents, so nobody stands in for them. They go about their day, he finds them there, and it is
## asked, argued and ended in their own talk (or from the card of the stall they keep).
##
##   quests(session)       each open one as a quest record: the board shows it, "I'll see what I can do" writes it in the journal
##   decorate / choose     the rows in the talk of either side: what it is about, the ways with their price, the word a week later
##   tend(session)         one that closed by itself (the other came round, or it was given up) closes the journal with words
##   finish(...)           an end of his making: the deed, PeopleAmbitions.settle once, what the two think of him
##
## The scenes are data/pleas/pleas.json "wish_<template>". No state of its own: the situation is the people's (saved with
## them), the run is the book's. The guild seat has its own play (ValleyMatters) and is never here.

const QID := "wish_"
const ROW := "wish:"
const TPD := 1440
const KIND := &"ambition_blocked"
const E := preload("res://people/people_enums.gd")

## Tests only: the town as it was, where a stopped wish is only talked about.
static var planted_none := false


static func is_wish(qid: String) -> bool:
	return qid.begins_with(QID)


static func scene_of(template: String) -> String:
	return QID + template


static func _store(s: Object) -> Object:
	var d: Variant = s.get(&"deeds") if s != null else null
	return (d as ValleyDeeds).store if d is ValleyDeeds else null


static func qid_of(sit: Dictionary) -> String:
	return "%s%d_%d" % [QID, int(sit["id"]), int(sit["due"]) / TPD]


static func _key(st: Object, id: int) -> String:
	return String((st.extra.get(id, {}) as Dictionary).get("key", ""))


static func _alive(st: Object, id: int) -> bool:
	return st.persons.has(id) and int(st.persons[id]["flags"]) & E.P_ALIVE != 0


# ------------------------------------------------------------------ the situation as a quest

## Every wish that is stopped now and can be spoken for: the board's notices of the source "wish".
static func quests(s: Object) -> Array:
	var out: Array = []
	var st := _store(s)
	if st == null or planted_none:
		return out
	for sit: Dictionary in st.open_situations():
		if int(sit["kind"]) == E.situation_kind(KIND):
			var q := _quest(s, st, sit)
			if String(q.get("state", "")) == "active":
				out.append(q)
	return out


static func quest(s: Object, qid: String) -> Dictionary:
	var st := _store(s)
	if st == null or not is_wish(qid):
		return {}
	var id := int(qid.trim_prefix(QID).get_slice("_", 0))
	var sit: Dictionary = st.situations.get(id, {})
	return _quest(s, st, sit) if not sit.is_empty() and int(sit["kind"]) == E.situation_kind(KIND) and qid_of(sit) == qid else {}


static func _quest(s: Object, st: Object, sit: Dictionary) -> Dictionary:
	var template := String(st.token(int(sit["subkind"])))
	var def := PleaBook.kind_def(scene_of(template))
	var a := int(sit["wanting"][0])
	var b := int(sit["subjects"][0])
	if def.is_empty() or not st.persons.has(a) or not st.persons.has(b):
		return {}
	var c := int(sit["subjects"][1]) if (sit["subjects"] as Array).size() > 1 else 0
	var args := {"a": st.first_name(a), "b": st.first_name(b), "c": st.first_name(c) if c != 0 else ""}
	var how := _became(st, sit, a, b, template)
	var closes := PleaBook.word("wish_" + how, args) if how != "" else ""
	var days := maxi((int(sit["due"]) - int(st.tick)) / TPD, 0)
	return {"quest_id": qid_of(sit), "wish": template, "scene": scene_of(template), "state": {"": "active", "lost": "failed"}.get(how, "moot"),
		"state_token": "open" if how == "" else "closed", "quest_kind": "wish", "situation_kind": String(KIND), "situation_id": int(sit["id"]),
		"settlement_id": AwayTown.home_of(s), "settlement_name": String(s.call(&"settlement_name", AwayTown.home_of(s))), "template_id": template,
		"giver_id": a, "giver_name": st.display_name(a), "people": {"a": a, "b": b}, "third": args["c"], "moot_cause": closes,
		"surfaces": {"title": String(def["title"]).format(args), "notice": String(def["notice"]).format(args), "objective": "", "giver_moot": closes,
			"journal_full": String(def["notice"]).format(args)},
		"clock": {"days_remaining": days, "stage": "simmer" if days > 7 else ("boil" if days > 2 else "crisis"), "urgency": 0.0, "clock_kind": "standard"}}


## How a closed one went without him: "lost" (given up), "won" (it is theirs), "gone" (one of the two is no more), "free" (nobody
## stands in the way now, the rest is time), "" while it is open.
static func _became(st: Object, sit: Dictionary, a: int, b: int, template: String) -> String:
	if not _alive(st, a) or not _alive(st, b):
		return "gone"
	if int(sit["state"]) == E.S_OPEN:
		return ""
	var last := {}
	for e: int in st.events:
		var ev: Dictionary = st.events[e]
		if E.EVENT_KINDS[int(ev["kind"])] in [&"AmbitionFulfilled", &"AmbitionThwarted"] and String(st.token(int(ev["subkind"]))) == template \
				and int(ev["actors"][0][0]) == a and e > maxi(int(sit["event"]), int(last.get("id", 0))):       # since it was opened
			last = ev
	if last.is_empty():
		return "free"
	return "won" if E.EVENT_KINDS[int(last["kind"])] == &"AmbitionFulfilled" else "lost"


## PleaBook.begin's `ctx` for one of them.
static func ctx(s: Object, q: Dictionary, day: int) -> Dictionary:
	var st := _store(s)
	var a := int(q["people"]["a"])
	var b := int(q["people"]["b"])
	return {"seed": int(s.get(&"world_seed")), "day": day, "names": {"a": st.display_name(a), "b": st.display_name(b)}, "firsts": {"a": st.first_name(a), "b": st.first_name(b)},
		"ids": {"a": a, "b": b}, "keys": {"a": _key(st, a), "b": _key(st, b)}, "variant": _key(st, b), "wish": q["wish"], "third": q["third"], "urgency": 0.0}


## The journal of whoever took one that closed without him closes too, and says how; while it is open the days are counted.
static func tend(s: Object) -> void:
	var ql: Object = s.get(&"quest_log")
	if ql == null or _store(s) == null:
		return
	for slot: int in ql.call(&"slot_ids"):
		for e: Dictionary in ql.call(&"get_entries", slot, "active"):
			var qid := String(e.get("quest_id", ""))
			var q := quest(s, qid) if is_wish(qid) else {}
			if q.is_empty():
				continue
			if String(q["state"]) == "active":
				ql.call(&"update_active_quest_snapshot", slot, q)
			else:
				ql.call(&"record_transition_for_subscribers", qid, String(q["state"]), int(s.get(&"chronicle").call(&"get_tick")), String(q["moot_cause"]), String(q["moot_cause"]), [], false)


## Does resident `npc` want something somebody else stops, and is it here to be taken up? (ValleyTalk: then it is this one's own
## asking, not the board's in another's mouth.)
static func wishes(s: Object, npc: int) -> bool:
	return quests(s).any(func(q: Dictionary) -> bool: return int(q["people"]["a"]) == npc)


## The title of the wish somebody has given his word on and that needs `key` alive, "" for none: the two it is between, and whose
## hand it is about (TownDead.needs). One nobody has taken up protects nobody: it ends with whoever dies, in words.
static func needs(s: Object, key: String) -> String:
	var st := _store(s)
	var b := PleaBook.of(s)
	if st == null or b == null or key == "":
		return ""
	var id := int(st.person_by_key(StringName(key)))
	for slot: int in s.get(&"quest_log").call(&"slot_ids"):
		for run: Dictionary in b.runs(slot).values():
			if run.has("wish") and String(run["state"]) == "asked" and (_is_of(st, run, id) or String(run["v"].get("c", "")) == st.first_name(id)):
				return String(run["title"])
	return ""


static func _is_of(st: Object, run: Dictionary, id: int) -> bool:
	return id != 0 and (run["people"] as Dictionary).values().any(func(p: Dictionary) -> bool: return String(p["id"]).to_int() == id and _alive(st, id))


# ------------------------------------------------------------------ where they are

static func _agent(lv: Node, key: String) -> ValleyResidents.Agent:
	var res := ValleyPleas._residents(lv)
	return res.agent(key) if res != null else null


static func about(a: ValleyResidents.Agent) -> bool:
	return a != null and not a.summoned and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]


## Notes with the run where each of the two is now, for the words of the journal, the board and the map.
static func whereabouts(lv: Node, run: Dictionary) -> void:
	for role: String in (run["people"] as Dictionary):
		var p: Dictionary = run["people"][role]
		var a := _agent(lv, String(p["key"]))
		if a != null:
			p["zone"] = a.zone.get_slice(":", 0)
			p["out"] = about(a) and not (String(p["zone"]) in (PleaBook.data()["rules"]["within"] as Array))      # within doors nobody is met in the street


static func pos_of(lv: Node, p: Dictionary) -> Vector3:
	var a := _agent(lv, String(p["key"]))
	return a.pos if a != null else Vector3.INF


# ------------------------------------------------------------------ in their own talk

## The run `key` is one of the two of, with something to say or hear: [{run, role, after}].
static func _business(lv: Node, key: String) -> Array:
	var out: Array = []
	var s := ValleyPleas._session(lv)
	var b := ValleyPleas.book(lv)
	if b == null or key == "" or AwayTown.is_away(s) or planted_none:
		return out
	var st := _store(s)
	var me := int(st.person_by_key(StringName(key))) if st != null else 0
	for run: Dictionary in b.runs(ValleyPleas._slot(lv)).values():
		if not run.has("wish") or not _is_of(st, run, me):      # (whoever has the post of the dead now was no part of it)
			continue
		for role: String in PleaBook.present(run):
			if String(run["people"][role]["key"]) == key and String(quest(s, String(run["qid"])).get("state", "")) == "active":
				out.append({"run": run, "role": role, "after": {}})
		var a := PleaBook.after(run, ValleyPleas._tick(s) / TPD)
		if not a.is_empty() and String(run["people"][String(a["who"])]["key"]) == key:
			out.append({"run": run, "role": a["who"], "after": a})
	return out


## The one of the two his goal or a pin names now takes the key before the shop door they pass (as in the villages, GOAL_FIRST_DEG).
const GOAL_FIRST_DEG := 90.0
static var planted_door_first := false


static func first_deg(lv: Node, key: String) -> float:
	if planted_door_first:
		return 0.0
	for h: Dictionary in _business(lv, key):
		if not (h["after"] as Dictionary).is_empty() or (String(h["run"]["state"]) == "asked" and String(PleaBook.goal(h["run"]).get("who", "")) == String(h["role"])):
			return GOAL_FIRST_DEG
	return 0.0


## A keeper at the stall has something of this to talk about (the stall's card has a row for it then).
static func at_stall(lv: Node, key: String) -> bool:
	return not _business(lv, key).is_empty()


## The word a week later, on greeting: his pin said so and so has one for him, so it is said before anything the day brings. True when
## it was. (ValleyTalk._decorate; whatever else speaks on a greeting keeps still after it, OneVoice.spoken.)
static func first_word(lv: Node, out: Dictionary, npc: int, key: String) -> bool:
	var vl := ValleyLife.of(lv) if lv != null else null
	var vp := vl.provider(ValleyPleas.NAME) as ValleyPleas if vl != null else null
	if vp == null:
		return false
	for h: Dictionary in _business(lv, key):
		if (h["after"] as Dictionary).is_empty():
			continue
		(out.get_or_add("lines", []) as Array).append({"who": npc, "text": String(h["after"]["body"]), "kind": "pleas", "wish": true, "owed": true})
		vp._heard_out(lv, h["run"])
		return true
	return false


## ValleyPleas.talk_decorate: the rows (the word a week later was said: first_word).
static func decorate(lv: Node, vp: ValleyPleas, out: Dictionary, npc: int, key: String, opening: bool) -> Dictionary:
	var here := _business(lv, key)
	if opening:
		if here.any(func(h: Dictionary) -> bool: return String(h["run"]["state"]) == "asked" and String(h["role"]) == "a"):      # he has given his word: it is not asked again
			out["lines"] = (out.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) != "hook")
	if not (out.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r.get("id", "")).begins_with(ROW)):
		out["menu"] = _topics(here) + (out.get("menu", []) as Array)
	return out


## "What is it between you and Wendel?"
static func _topics(here: Array) -> Array:
	var rows: Array = []
	for h: Dictionary in here:
		if (h["after"] as Dictionary).is_empty():
			var run: Dictionary = h["run"]
			var other := String(run["people"]["b" if String(h["role"]) == "a" else "a"]["first"])
			rows.append({"id": "%shear:%s" % [ROW, run["qid"]], "label": PleaBook.word("wish_row", {"other": other})})
	return rows


## The ways this one can be offered, each with its price; or, before he has given his word, whether he will.
static func _rows(lv: Node, run: Dictionary, role: String) -> Array:
	var rows: Array = []
	var qid := String(run["qid"])
	if String(run["state"]) == "open":
		return [{"id": "%stake:%s" % [ROW, qid], "label": PleaBook.word("take")}, {"id": "%sno:%s" % [ROW, qid], "label": PleaBook.word("later")}]
	if String(run["state"]) == "asked":
		for w: Dictionary in PleaBook.ways(run, role, ValleyPleas.purse(lv)):
			if not PleaBook.has_all(run, PleaBook.way(run, String(w["id"])).get("if", [])):
				continue                           # not yet: the other side has not been heard, and the journal says so
			var price := PleaBook.fill(run, String(PleaBook.way(run, String(w["id"]))["hint"])) + ("" if bool(w["enabled"]) else "; " + PleaBook.word("wish_short"))
			rows.append({"id": "%sway:%s:%s" % [ROW, qid, w["id"]], "label": PleaBook.word("wish_way", {"label": w["label"], "hint": price})})
	return rows


## ValleyTalk._scene_choice.
static func choose(talk: Object, choice: String) -> Dictionary:
	var lv := talk.get(&"host") as Node
	var vp := ValleyLife.of(lv).provider(ValleyPleas.NAME) as ValleyPleas if lv != null else null
	var svc: Object = talk.call(&"_service")
	var npc := int(talk.get(&"talking"))
	if vp == null or svc == null or npc == 0:
		return {}
	var what := choice.trim_prefix(ROW).get_slice(":", 0)
	var qid := choice.trim_prefix(ROW).get_slice(":", 1)
	var key := String(talk.get(&"talking_key"))
	var text := PleaBook.word("wish_over")
	var rows: Array = []
	for h: Dictionary in _business(lv, key):
		var run: Dictionary = h["run"]
		var role := String(h["role"])
		if String(run["qid"]) != qid or not (h["after"] as Dictionary).is_empty():
			continue
		match what:
			"hear":
				run["met"] = 1
				ValleyPleas.book(lv).saw(ValleyPleas._slot(lv), qid)
				PleaBook.mark(run, "met_" + role)
				text = PleaBook.says(run, role)
				rows = _rows(lv, run, role)
			"take":
				vp.take_word(lv, run)
				text = PleaBook.fill(run, String(PleaBook.run_def(run)["taken"])) if String(run["state"]) == "asked" else text
				rows = _rows(lv, run, role)
			"no":
				text = PleaBook.word("wish_no")
			"way":
				var id := choice.trim_prefix(ROW).get_slice(":", 2)
				var got := vp.take_way(lv, run, role, id)
				text = String(got["text"]) if bool(got["ok"]) else PleaBook.word("wish_poor" if String(got["why"]) == "shut" else "wish_over")
		vp.sync(lv)
		break
	var pid := int(talk.call(&"_player_person"))
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": [{"who": npc, "text": text, "kind": "pleas"}],
		"menu": rows + (svc.call(&"_menu", pid, npc, c, sess) as Array), "closed": false, "outcome": "pleas"}


# ------------------------------------------------------------------ what is there to see afterwards

## Of `runs`, the last ended one of each wish: what it left stands in the town for good (PleaBook keeps these).
static func standing(runs: Array) -> Array:
	var last := {}
	for r: Dictionary in runs:
		if r.has("wish") and String(r["end"]) != "" and int(r["end_day"]) >= int((last.get(r["wish"], {}) as Dictionary).get("end_day", -1)):
			last[r["wish"]] = r
	return last.values()


## What the townspeople's wishes have come to, for anybody to see: rows as StoryEngine.marks_left gives them (ValleyStories draws
## them, names them and reads them). By his hand: the end's own `mark`. Of themselves: `own_marks`, the thing they saved for.
static func marks_left(lv: Node) -> Array:
	var out: Array = []
	var s := ValleyPleas._session(lv)
	var st := _store(s)
	var b := PleaBook.of(s)
	if st == null or b == null or planted_none:
		return out
	var runs: Array = []
	var whose := {}
	for slot: int in s.quest_log.slot_ids():
		for r: Dictionary in b.runs(slot).values():
			runs.append(r)
			whose[r["qid"]] = slot
	for r: Dictionary in standing(runs):
		var def := PleaBook.run_def(r)
		var a := PleaBook.args(r)
		a["you"] = st.first_name(s.deeds.person_of(int(whose[r["qid"]])))
		out.append(_mark("%s%s" % [QID, r["wish"]], String(r["end"]), def["mark_at"], def["ends"][String(r["end"])]["mark"], a, String(r["title"])))
	var own: Dictionary = PleaBook.data().get("own_marks", {})
	for id: int in _sorted_ids(st):
		for t: String in own:
			if PeopleAmbitions.has_got(st, id, t):
				out.append(_mark("%sown_%s" % [QID, t], "own", own[t], own[t], {"a": st.first_name(id)}, st.first_name(id)))
				own = own.duplicate()
				own.erase(t)
				break
	return out


static func _sorted_ids(st: Object) -> Array:
	var ids: Array = (st.persons as Dictionary).keys()
	ids.sort()
	return ids


static func _mark(line: String, ending: String, at: Dictionary, m: Dictionary, args: Dictionary, of: String) -> Dictionary:
	return {"line": line, "ending": ending, "at": String(at["at"]), "off": at["off"], "prop": String(m["prop"]), "of": of,
		"prompt": String(m["prompt"]).format(args), "title": String(m["title"]).format(args), "look": String(m["look"]).format(args)}


# ------------------------------------------------------------------ the end

## He ended it by `e`: the deed as the town knows it, the wish settled (once: the situation is closed by it), and what the two
## think of him for it. The people's own event, mood and opinions are settle's.
static func finish(lv: Node, vp: ValleyPleas, s: ValleySession, run: Dictionary, e: Dictionary) -> void:
	var deed: Dictionary = e["deed"]
	var rec := vp._town_sees(lv, s, run, String(deed["kind"]), {"victim_key": String(run["people"][String(deed["to"])]["key"])}, ValleyPleas._whom(run, e))
	var a := String(run["people"]["a"]["id"]).to_int()
	run["settled"] = PeopleAmbitions.settle(s.deeds.store, a, String(run["wish"]), bool(e["won"]), int(rec.get("event", 0)))
	for role: String in (e.get("regard", {}) as Dictionary):
		ValleyMatters.regard(lv, ValleyPleas._slot(lv), String(run["people"][role]["key"]), int(e["regard"][role]))
