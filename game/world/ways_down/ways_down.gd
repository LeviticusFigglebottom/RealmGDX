class_name WaysDown
extends RefCounted
## Cloud PR: the ways down under the hills and the work that leads into them, as facts and state (node-free). A land whose
## rules make old places many (TownWorld.facts `deep`, from world.dungeon_density) has people who live by going down
## them: a widow, a seller of maps, an old delver (data/themes/<theme>/quests/ways_down.json `jobs`). ValleyWaysDown puts
## them in the walked town, on the notice board and in the talk; this file says who asks for what and how far it has come.
##
##   a job   "" (it hangs) -> heard (taken off the board: go and listen) -> taken (go down) -> found (come back) -> done with
##           an end; or refused; or lapsed (nobody took it up for stands_days)
##   been    what this player has seen below: barrow, vault, stone (read), so that work asked for afterwards is not walked twice
##   known   the ways down he has been told of, by door
##
## Saved in the journey's own record (session.journey["ways_down"], TRVL), a part for each player slot. The record is made
## when a journey begins (begin): a journey saved before this file has none, and nothing of this is met in it.
## Names are drawn from the data by the world's seed (RealmRng STREAM_QST_DIRECTOR); no other draws.

const SUB := "quests/ways_down.json"
const KEY := "ways_down"
const PREFIX := "below:"
const TICKS_PER_DAY := 1440
const OPEN_STATES: Array[String] = ["", "heard", "taken", "found"]


static func doc() -> Dictionary:
	return ThemeData.table(SUB)


static func word(key: String, args: Dictionary = {}) -> String:
	return begin_well(String((doc().get("words", {}) as Dictionary).get(key, key)), args)


## `text` filled in; a name that opens a sentence is written large, and a sentence after one that ends in the filled-in
## word's own stop has one stop.
static func begin_well(text: String, args: Dictionary) -> String:
	return StoryEngine.begin_well(text, args).format(args)


static func jobs() -> Array:
	return doc().get("jobs", [])


static func job(id: String) -> Dictionary:
	for j: Dictionary in jobs():
		if String(j["id"]) == id:
			return j
	return {}


static func door(id: String) -> Dictionary:
	return (doc().get("doors", {}) as Dictionary).get(id, {})


# ------------------------------------------------------------------ the record

## A journey that begins has the record (ValleySession, a fresh journey only).
static func begin(journey: Dictionary) -> void:
	journey[KEY] = {}


static func _all(session: Object) -> Variant:
	var j: Variant = session.get(&"journey") if session != null else null
	return (j as Dictionary).get(KEY) if j is Dictionary else null


## `slot`'s part of the record, made when missing; {} in a journey without one.
static func state(session: Object, slot: int) -> Dictionary:
	var all: Variant = _all(session)
	if not (all is Dictionary):
		return {}
	var k := str(slot)
	if not (all as Dictionary).has(k):
		(all as Dictionary)[k] = {"first_day": today(session), "jobs": {}, "been": {}, "known": [], "told_day": -1}
	return (all as Dictionary)[k]


static func today(session: Object) -> int:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	return int((ch as Object).call(&"get_tick")) / TICKS_PER_DAY if ch is Object and is_instance_valid(ch) else 0


static func run_of(session: Object, slot: int, id: String) -> Dictionary:
	return (state(session, slot).get("jobs", {}) as Dictionary).get(id, {})


static func job_state(session: Object, slot: int, id: String) -> String:
	return String(run_of(session, slot, id).get("state", ""))


static func _turn(session: Object, slot: int, id: String, to: String) -> Dictionary:
	var js: Dictionary = state(session, slot)["jobs"]
	if not js.has(id):
		js[id] = {"state": "", "day": 0, "end": ""}
	(js[id] as Dictionary)["state"] = to
	(js[id] as Dictionary)["day"] = today(session)
	return js[id]


# ------------------------------------------------------------------ who asks, and for what

## The jobs that are out for `slot` in a land `deep` deep, in the data's order: every one he has begun, and as many more as
## `out_max` leaves room for.
static func out(session: Object, slot: int, deep: int) -> Array[String]:
	var res: Array[String] = []
	var st := state(session, slot)
	if st.is_empty():
		return res
	var since := today(session) - int(st["first_day"])
	var stands := int(doc().get("stands_days", 12))
	var hanging: Array[String] = []
	var begun := 0
	for j: Dictionary in jobs():
		var id := String(j["id"])
		var s := job_state(session, slot, id)
		if s in ["heard", "taken", "found"]:
			res.append(id)
			begun += 1
		elif s == "" and deep >= int(j["deep"]) and since >= int(j.get("from_day", 0)):
			if since - int(j.get("from_day", 0)) >= stands:
				_turn(session, slot, id, "lapsed")
			else:
				hanging.append(id)
	for id: String in hanging.slice(0, maxi(0, int(doc().get("out_max", 2)) - begun)):
		res.append(id)
	return res


## The words of a job in this world: who asks, whom they lost, what is paid.
static func args_of(session: Object, id: String) -> Dictionary:
	var j := job(id)
	var seed_v := int(session.get(&"world_seed")) if session != null else 0
	var out_ := {"home": String(session.call(&"settlement_name")) if session != null and session.has_method(&"settlement_name") else "", "title": String(j.get("title", "")),
		"where": String(j.get("where", "")), "pay": int(j.get("pay", 0)), "more": int(j.get("pay", 0)), "place": String(door(String(j.get("door", ""))).get("place", "")),
		"go": String(j.get("go", ""))}
	for k: String in ["who", "lost"]:
		var l: Array = j.get(k, [])
		if not l.is_empty():
			out_[k] = String(l[RealmRng.draw_int_range(seed_v, RealmRng.hash_string("ways_down:%s:%s" % [id, k]), RealmRng.STREAM_QST_DIRECTOR, 0, 0, 0, l.size() - 1)])
	for c: Dictionary in (j.get("back", {}) as Dictionary).get("choices", []):
		if c.has("pay"):
			out_["more"] = int(c["pay"])
	return out_


static func say(session: Object, id: String, text: String) -> String:
	return begin_well(text, args_of(session, id))


# ------------------------------------------------------------------ what he does

## The notice taken off the board: go and hear it out.
static func hear(session: Object, slot: int, id: String) -> bool:
	if job(id).is_empty() or state(session, slot).is_empty() or job_state(session, slot, id) != "":
		return false
	_turn(session, slot, id, "heard")
	return true


## His answer at the first meeting. What he has seen below already counts.
static func answer(session: Object, slot: int, id: String, choice: String) -> Dictionary:
	if not (job_state(session, slot, id) in ["", "heard"]):
		return {"ok": false}
	for c: Dictionary in (job(id).get("start", {}) as Dictionary).get("choices", []):
		if String(c["id"]) == choice:
			_turn(session, slot, id, "refused" if choice == "no" else ("found" if (state(session, slot)["been"] as Dictionary).has(_seen_key(job(id))) else "taken"))
			if choice != "no":
				know(session, slot, String(job(id)["door"]))
			return {"ok": true, "text": say(session, id, String(c.get("result", ""))), "state": job_state(session, slot, id)}
	return {"ok": false}


static func _seen_key(j: Dictionary) -> String:
	match String(j.get("goal", "")):
		"stone":
			return "stone"
		"been":
			return String(j["door"])
	return "-"                      # a thing to be taken up is not seen beforehand


## He has been in `what` (barrow | vault), or read the `stone`. The jobs that turned on it are now found: their ids.
static func been(session: Object, slot: int, what: String) -> Array[String]:
	var out_: Array[String] = []
	var st := state(session, slot)
	if st.is_empty():
		return out_
	(st["been"] as Dictionary)[what] = 1
	if not door(what).is_empty():
		know(session, slot, what)
	for j: Dictionary in jobs():
		if _seen_key(j) == what and job_state(session, slot, String(j["id"])) == "taken":
			_turn(session, slot, String(j["id"]), "found")
			out_.append(String(j["id"]))
	return out_


## The thing below is taken up ("" -> its words).
static func take_up(session: Object, slot: int, id: String) -> String:
	if job_state(session, slot, id) != "taken" or String(job(id).get("goal", "")) != "lamp":
		return ""
	_turn(session, slot, id, "found")
	return say(session, id, String((job(id)["below"] as Dictionary)["text"]))


## The end of it, told to the one who asked: {ok, text, pay, standing, end, told}.
static func settle(session: Object, slot: int, id: String, choice: String) -> Dictionary:
	if job_state(session, slot, id) != "found":
		return {"ok": false}
	var j := job(id)
	for c: Dictionary in (j.get("back", {}) as Dictionary).get("choices", []):
		if String(c["id"]) == choice:
			var r := _turn(session, slot, id, "done")
			r["end"] = String(c["end"])
			return {"ok": true, "text": say(session, id, String(c.get("result", ""))), "pay": int(c.get("pay", j.get("pay", 0))), "standing": float(c.get("standing", 0.0)),
				"end": String(c["end"]), "told": word("proclaim", {"home": args_of(session, id)["home"], "told": String(((j["ends"] as Dictionary)[String(c["end"])] as Dictionary)["told"])})}
	return {"ok": false}


# ------------------------------------------------------------------ what is told

static func know(session: Object, slot: int, door_id: String) -> void:
	var st := state(session, slot)
	if not st.is_empty() and not (st["known"] as Array).has(door_id):
		(st["known"] as Array).append(door_id)


## What the town says of what he brought up, one line a day while it is news ("" = nothing).
static func town_line(session: Object, slot: int, npc: int) -> String:
	var st := state(session, slot)
	var day := today(session)
	if st.is_empty() or int(st.get("told_day", -1)) == day:
		return ""
	var newest := ""
	for id: String in (st["jobs"] as Dictionary):
		var r: Dictionary = (st["jobs"] as Dictionary)[id]
		if String(r["state"]) == "done" and day - int(r["day"]) <= int(doc().get("told_days", 14)) and (newest == "" or int(r["day"]) > int(((st["jobs"] as Dictionary)[newest] as Dictionary)["day"])):
			newest = id
	if newest == "":
		return ""
	st["told_day"] = day
	var pool: Array = ((job(newest)["ends"] as Dictionary)[String(run_of(session, slot, newest)["end"])] as Dictionary)["town"]
	return say(session, newest, String(pool[posmod(npc + day, pool.size())]))


# ------------------------------------------------------------------ the board and the journal

static func quest_id(id: String) -> String:
	return PREFIX + id


## The notices of the board (ValleyQuestBoard.notices' own rows).
static func notices(session: Object, slot: int) -> Array:
	var rows: Array = []
	if state(session, slot).is_empty():
		return rows
	var sid := int(session.get(&"active_settlement_id"))
	for id: String in out(session, slot, TownWorld.deep_of(session)):
		var n: Dictionary = job(id)["notice"]
		var s := job_state(session, slot, id)
		rows.append({"quest_id": quest_id(id), "source": "below", "title": say(session, id, String(n["title"])), "offer": say(session, id, String(n["text"])),
			"objective": say(session, id, String(n["objective"])), "clock": word("clock" if s == "" else "clock_taken"), "days_remaining": 1, "stage": "simmer",
			"settlement_id": sid, "settlement_name": String(session.call(&"settlement_name", sid)), "local": true, "accepted": s != ""})
	return rows


## What the journal says he should do next about it.
static func objective(session: Object, slot: int, id: String) -> String:
	var a := args_of(session, id)
	match job_state(session, slot, id):
		"heard":
			return word("objective_hear", a)
		"taken":
			return word("objective_go", a)
		"found":
			return word("objective_back", a)
	return ""


## The journal follows the record: the entry is made, reworded, closed. True when something moved.
static func write_journal(session: Object, slot: int) -> bool:
	var ql: Variant = session.get(&"quest_log") if session != null else null
	var st := state(session, slot)
	if not (ql is Object) or ql == null or st.is_empty():
		return false
	var tick := int(session.get(&"chronicle").call(&"get_tick"))
	var accepted: Dictionary = ((ql as Object).call(&"ensure_slot", slot) as Dictionary).get("accepted", {})
	var moved := false
	for id: String in (st["jobs"] as Dictionary):
		var s := job_state(session, slot, id)
		var qid := quest_id(id)
		var has := accepted.has(qid) and String((accepted[qid] as Dictionary).get("status", "")) == "active"
		if s in ["heard", "taken", "found"]:
			var o := objective(session, slot, id)
			if not accepted.has(qid):
				moved = true
				(ql as Object).call(&"accept_quest", slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "below", "settlement_id": int(session.get(&"active_settlement_id")),
					"giver_name": String(args_of(session, id)["who"]), "player_linked": true, "surfaces": {"title": String(job(id)["title"]), "objective": o,
					"journal_full": say(session, id, String((job(id)["notice"] as Dictionary)["text"]))}, "clock": {"days_remaining": 30, "stage": "simmer"}}, tick)
				(ql as Object).call(&"pin_quest", slot, qid)
			elif has and String((accepted[qid] as Dictionary).get("objective", "")) != o:
				moved = true
				(accepted[qid] as Dictionary)["objective"] = o
				(ql as Object).call(&"pin_quest", slot, qid)
		elif has:
			moved = true
			if s == "done":
				(ql as Object).call(&"complete_quest", slot, qid, tick, say(session, id, _cap(String(((job(id)["ends"] as Dictionary)[String(run_of(session, slot, id)["end"])] as Dictionary)["told"]))))
			else:
				(ql as Object).call(&"mark_moot", slot, qid, tick, "left", word("lapsed", args_of(session, id)))
	return moved


static func _cap(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


# ------------------------------------------------------------------ what is wrong with the data

## Every problem of the file, in words ([] = sound).
static func validate() -> Array[String]:
	var errs: Array[String] = []
	var known := ["home", "title", "where", "pay", "more", "place", "go", "who", "lost"]
	for d: String in (doc().get("doors", {}) as Dictionary):
		if (door(d).get("said", []) as Array).size() < 4 or String(door(d).get("way", "")) == "" or String(door(d).get("place", "")) == "":
			errs.append("door %s: a place, a way and four lines said of it" % d)
	for j: Dictionary in jobs():
		var id := String(j.get("id", ""))
		if door(String(j.get("door", ""))).is_empty() or not (String(j.get("goal", "")) in ["lamp", "stone", "been"]) or int(j.get("deep", 0)) < 1:
			errs.append("%s: no such door or goal, or asked for in a land without old places" % id)
		if String(j.get("goal", "")) == "lamp" and not (j.get("below", {}) as Dictionary).has("prompt"):
			errs.append("%s: nothing to take up" % id)
		var starts: Array = ((j.get("start", {}) as Dictionary).get("choices", []) as Array).map(func(c: Dictionary) -> String: return String(c["id"]))
		if not ("take" in starts and "no" in starts):
			errs.append("%s: it must be possible to say yes and no" % id)
		var ends := {}
		for c: Dictionary in (j.get("back", {}) as Dictionary).get("choices", []):
			ends[String(c.get("end", ""))] = true
		for e: String in (j.get("ends", {}) as Dictionary):
			if not ends.has(e) or (((j["ends"] as Dictionary)[e] as Dictionary).get("town", []) as Array).size() < 3:
				errs.append("%s: end %s is never come to, or the town has fewer than three things to say of it" % [id, e])
			ends.erase(e)
		if not ends.is_empty() or (j.get("ends", {}) as Dictionary).size() < 2:
			errs.append("%s: two ends at least, each told" % id)
		var rx := RegEx.create_from_string("\\{(\\w+)\\}")
		for m: RegExMatch in rx.search_all(JSON.stringify(j)):
			if not (m.get_string(1) in known):
				errs.append("%s: {%s} is no word of a job" % [id, m.get_string(1)])
	return errs
