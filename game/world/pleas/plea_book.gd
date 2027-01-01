class_name PleaBook
extends RefCounted
## Cloud MQ, what people ask of him (docs/cloud/mq/GENERATED.md): the state and the rules of the generated quests a player can
## end where he stands. A notice of the board (a Chronicle situation by QuestDirector, or a quest of the density director) of
## his own town, of a kind data/pleas/pleas.json has a scene for, is a run: who asks, who else it concerns, where they stand,
## what he has heard, how he ended it, and who has a word for him a week later.
##
##   offered(q)            can this quest be ended here at all: the board shows no other (ValleyQuestBoard.notices)
##   begin(slot, q, ctx)   the run of a quest, made once: names and places are drawn by the world's seed
##   ways(run, role, purse) what he can do before that person now, with what each costs
##   take_way(...)         one way taken: marks, or an end; the world's effects are the provider's (ValleyPleas)
##   after(run, day)       from a week after an end: who has a word, and the words
##   saw / look_back / left_word   a notice he read or took and left: others ended it, or nobody did, and somebody of the town
##                         says who and what came of it within two days, one such word a day, none on the first evening
##   causes                one kind, several stories (a strip, a well, a bed): words over the scene's own, drawn when the run is made. None
##                         comes again while another is left, and then the one he had longest ago; a later meeting knows of the first
##
## A GameSession subsystem ("pleas", PLYR, per slot). No draw but RealmRng; MULTIPLAYER_READY by slot.

const SUB_NAME := "pleas"
const SCHEMA_VERSION := 1
const DATA_PATH := "pleas/pleas.json"
## Chronicle kinds with a place of their own already: the granary takes the grain of a shortage (ValleyDeeds.deliver_grain).
const ELSEWHERE: Array[String] = ["shortage"]
const WORD_FIELDS: Array[String] = ["body", "label", "hint", "text", "locked", "why", "sum", "title", "notice", "taken", "prompt", "look", "whom"]

static var _data: Dictionary = {}
static var _data_theme := ""
static var _told: Dictionary = {}         # "scene:cause" -> the scene with that cause's words laid over its own
## Tests only: true is the town that says nothing of what he left.
static var planted_silent := false
## Tests only: true is the board as it was, with nobody anywhere to do the deed with.
static var planted_nobody := false
## Tests only: true draws a story as if he had never come across one.
static var planted_forgets := false

var loads := 0                    # how often this book was read back: what was seen of the board before is not known after (ValleyPleas.sync)
var _slots: Dictionary = {}       # slot -> {quest id -> run}
var _left: Dictionary = {}        # slot -> {first_day, told_day, seen: {quest id -> 1}, words: [{qid, day, how, text, short}]}
var _met: Dictionary = {}         # slot -> {scene -> {n: how many he has stood before, had: [the stories he has come across, the latest last]}}


# ------------------------------------------------------------------ the data

static func data() -> Dictionary:
	if _data.is_empty() or _data_theme != ThemeData.active_id():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = raw if raw is Dictionary else {}
		_told.clear()
		_data_theme = ThemeData.active_id()
		if _data_theme != ThemeData.DEFAULT_ID:
			var top: Variant = DataRoot.load_json(ThemeData.rel(DATA_PATH))
			if top is Dictionary:
				_data = over_words(_data, top, "", false)
	return _data


## `top`'s words over `base`: only words change (WORD_FIELDS, the shared words, the names), never what a way does or costs.
static func over_words(base: Variant, top: Variant, key: String, free: bool) -> Variant:
	if base is Dictionary and top is Dictionary:
		var d: Dictionary = (base as Dictionary).duplicate()
		for k: Variant in top:
			if d.has(k):
				d[k] = over_words(d[k], top[k], String(k), free or String(k) in ["words", "names", "says", "if", "left", "again"])
		return d
	if base is Array and top is Dictionary:                    # ways, by id
		return (base as Array).map(func(row: Variant) -> Variant:
			return over_words(row, top[row["id"]], key, free) if row is Dictionary and (top as Dictionary).has((row as Dictionary).get("id", "")) else row)
	if base is Array and top is Array and (free or key == "goal") and (base as Array).size() == (top as Array).size():
		return top if free else range((base as Array).size()).map(func(i: int) -> Variant: return over_words(base[i], top[i], key, false))
	if base is String and top is String and (free or key in WORD_FIELDS):
		return top
	return base


static func rule(key: String) -> float:
	return float((data().get("rules", {}) as Dictionary).get(key, 0.0))


static func word(key: String, args: Dictionary = {}) -> String:
	return String((data().get("words", {}) as Dictionary).get(key, "")).format(args)


static func kind_def(kind: String) -> Dictionary:
	return (data().get("kinds", {}) as Dictionary).get(kind, {})


## The scene of a run, in the words of its cause. (A save's run with none, or with one this version no longer has, has the scene's own.)
static func run_def(run: Dictionary) -> Dictionary:
	return told_def(String(run.get("scene", "")), String(run.get("cause", "")))


static func told_def(scene: String, cause: String) -> Dictionary:
	var def := kind_def(scene)
	var c: Variant = (def.get("causes", {}) as Dictionary).get(cause)
	if not c is Dictionary:
		return def
	var key := scene + ":" + cause
	if not _told.has(key):
		_told[key] = over_words(def, c, "", false)
	return _told[key]


## The stories a scene can be, its own first: [] for one that has no other.
static func causes(scene: String) -> Array[String]:
	var out: Array[String] = []
	var def := kind_def(scene)
	if def.has("causes"):
		out.append(String(def["cause"]))
		for c: String in (def["causes"] as Dictionary):
			out.append(c)
	return out


## The scene of a quest: its situation kind; wolves are no band; a townsman's stopped wish has the wish's own (WishPleas).
static func scene_of(q: Dictionary, subkind := 0) -> String:
	if q.has("scene"):
		return String(q["scene"])
	var k := String(q.get("situation_kind", ""))
	return "threat_wolves" if k == "threat" and subkind == 1 else k


## The situation kinds the density director may think up in the walked town: those that are between a few people and can be ended
## there. A siege, a famine or an empty throne is the Chronicle's to say, never a notice's.
static func thought_up() -> Array[String]:
	return ["feud", "debt", "missing_person", "lost_item", "ambition_blocked", "caravan_missing"]


static func offered(q: Dictionary, here: int) -> bool:
	if planted_nobody:
		return true
	var k := String(q.get("situation_kind", ""))
	if k in ELSEWHERE:
		return true
	return not kind_def(scene_of(q)).is_empty() and int(q.get("settlement_id", 0)) == here


# ------------------------------------------------------------------ the subsystem

static func register(session: Object) -> PleaBook:
	var gs: Object = session.get(&"game_session") as Object if session != null else null
	if gs == null:
		return null
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	if cur is PleaBook:
		return cur as PleaBook
	var b := PleaBook.new()
	gs.call(&"register_subsystem", SUB_NAME, b)
	return b


static func of(session: Object) -> PleaBook:
	return register(session)


func runs(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {}
	return _slots[slot]


func run_of(slot: int, qid: String) -> Dictionary:
	return (_slots.get(slot, {}) as Dictionary).get(qid, {})


## The words an ended quest is proclaimed with, "" when no slot ended it by a way of ours.
func outcome_words(qid: String) -> String:
	for s: Variant in _slots:
		var r: Dictionary = (_slots[s] as Dictionary).get(qid, {})
		if String(r.get("state", "")) == "ended":
			return String(r.get("sum", ""))
	return ""


## "Ask Hobb, the green.": the one a notice's reader must see, "" for a quest that is nobody's here.
func whom_to_see(slot: int, qid: String) -> String:
	var run := run_of(slot, qid)
	if run.is_empty() or not (String(run["state"]) in ["open", "asked"]):
		return ""
	var p: Dictionary = run["people"][String((run_def(run)["first"] as Array)[0])]
	return word("see", {"who": p["name"], "where": where_of(p)})


## What the board says of a run and the journal keeps of it: who wants what, and why, in the words of its own story, as the one who asks says
## it; "" when the scene has none, or the matter is over. The Chronicle's own notice speaks of an inn and a door that are not here, or says
## nothing at all (the feud). A wish hangs on no board.
func notice_of(slot: int, qid: String) -> String:
	var run := run_of(slot, qid)
	if run.is_empty() or planted_old_notice or run.has("wish") or not (String(run["state"]) in ["open", "asked"]):
		return ""
	return fill(run, String(run_def(run).get("notice", "")))


static var planted_old_notice := false      # tests: the Chronicle's own notice, as it was


## Where one of a run's people is to be met, in words, with its little word ("at the mill"): a place of the town; a resident, wherever the
## day has taken them.
static func where_of(p: Dictionary) -> String:
	if p.has("key"):
		return String((data()["words"]["zones"] as Dictionary).get(String(p["zone"]), data()["words"]["zones"]["town"]))
	return StoryEngine.word("anchors.%s.spot" % String(p["at"]))


# ------------------------------------------------------------------ a run

## `ctx`: {seed, day, subkind, names: {giver, s0, s1}, ids: {giver, s0, s1}, origin, goal, good, item, place, urgency}. Made once; the same quest gives the same people.
func begin(slot: int, q: Dictionary, ctx: Dictionary) -> Dictionary:
	var qid := String(q.get("quest_id", ""))
	var have := run_of(slot, qid)
	if not have.is_empty():
		return have
	var scene := scene_of(q, int(ctx.get("subkind", 0)))
	var def := kind_def(scene)
	if qid == "" or def.is_empty():
		return {}
	var sd := int(ctx.get("seed", 1))
	var key := RealmRng.hash_string(qid) & 0x7fffffff
	var vars: Array = def.get("variants", [""])
	var out := String(ctx.get("origin", "")) == String(ctx.get("place", ""))      # a cart of the town's own, on its way out
	if ctx.has("variant"):                                    # whoever stands in the way has words of their own, or the common ones
		vars = [String(ctx["variant"]) if String(ctx["variant"]) in vars else String(vars.back())]
	var haul := word("bound" if out else "from", {"town": ctx.get("goal", "") if out else ctx.get("origin", "")})
	var run := {"qid": qid, "scene": scene, "title": String((q.get("surfaces", {}) as Dictionary).get("title", "")), "place": int(q.get("settlement_id", 0)), "state": "open",
		"variant": String(vars[RealmRng.draw_int_range(sd, key, RealmRng.STREAM_QST_TWIST, 1, 0, 0, vars.size() - 1)]), "marks": [], "day": int(ctx.get("day", 0)), "people": {}, "money": {},
		"v": {"haul": haul, "good": String(ctx.get("good", "")), "item": String(ctx.get("item", "")), "place": String(ctx.get("place", ""))},
		"end": "", "end_day": -1, "sum": "", "after": ""}
	if def.has("causes"):
		run["cause"] = _draw_cause(slot, scene, sd, key)
	if ctx.has("wish"):
		run["wish"] = String(ctx["wish"])
		run["v"]["c"] = String(ctx.get("third", ""))
		if runs(slot).values().any(func(r: Dictionary) -> bool: return String(r["scene"]) == scene):
			mark(run, "again")
	var u := clampf(float(ctx.get("urgency", 0.4)), 0.0, 1.0)
	for m: String in (def.get("money", {}) as Dictionary):
		var r: Array = def["money"][m]
		run["money"][m] = int(r[0]) + roundi(float(r[1]) * u)
	var used: Array = []
	for role: String in (def["people"] as Dictionary):
		var p: Dictionary = def["people"][role]
		if p.has("variant") and String(p["variant"]) != String(run["variant"]):
			continue
		var from := String(p["name"])
		if bool(p.get("resident", false)):                    # one of the town's own: their own body, wherever their day takes them
			run["people"][role] = {"name": String(ctx["names"][from]), "first": String(ctx["firsts"][from]), "id": str(ctx["ids"][from]), "key": String(ctx["keys"][from]), "at": "", "zone": "town", "out": true}
			continue
		var nm := String((ctx.get("names", {}) as Dictionary).get(from, ""))
		if nm == "":
			var pool: Array = (data().get("names", {}) as Dictionary).get(from, ["somebody"])
			nm = String(pool[RealmRng.draw_int_range(sd, key, RealmRng.STREAM_QST_TWIST, 2 + used.size(), 1, 0, pool.size() - 1)])
		var at := ""
		if p.has("near"):
			at = String((run["people"][String(p["near"])] as Dictionary)["at"])
		else:
			var ats: Array = (p["at"] as Array).filter(func(a: String) -> bool: return not (a in used))
			at = String(ats[RealmRng.draw_int_range(sd, key, RealmRng.STREAM_QST_TWIST, 20 + used.size(), 2, 0, ats.size() - 1)])
		used.append(at)
		run["people"][role] = {"name": nm, "id": str((ctx.get("ids", {}) as Dictionary).get(from, 0)), "at": at}
	runs(slot)[qid] = run
	_trim(slot)
	return run


## One of the scene's stories that does not hang there already: by the seed, one he has not come across; when he has had them all, the
## one he had longest ago.
func _draw_cause(slot: int, scene: String, sd: int, key: int) -> String:
	var all := causes(scene)
	var hang: Array = runs(slot).values().filter(func(r: Dictionary) -> bool: return String(r["scene"]) == scene and String(r["state"]) in ["open", "asked"]) \
		.map(func(r: Dictionary) -> String: return String(r.get("cause", all[0])))
	var had: Array = [] if planted_forgets else (met_of(slot, scene)["had"] as Array)
	var fresh := all.filter(func(c: String) -> bool: return not (c in had) and not (c in hang))
	if not fresh.is_empty():
		return fresh[RealmRng.draw_int_range(sd, key, RealmRng.STREAM_QST_TWIST, 40, 3, 0, fresh.size() - 1)]
	for c: String in had:
		if not (c in hang):
			return c
	return String((had + all)[0])


func met_of(slot: int, scene: String) -> Dictionary:
	if not _met.has(slot):
		_met[slot] = {}
	if not (_met[slot] as Dictionary).has(scene):
		_met[slot][scene] = {"n": 0, "had": []}
	return _met[slot][scene]


## He has read a run's notice or stood before the one who asks: its story is not new to him now.
func _came_across(slot: int, run: Dictionary) -> void:
	var all := causes(String(run["scene"]))
	if all.is_empty():
		return
	var had: Array = met_of(slot, String(run["scene"]))["had"]
	var c := String(run.get("cause", all[0]))
	had.erase(c)
	had.append(c)


## He stands before the one who asks. True the first time; from the second of the kind on, the run knows which (`nth`).
func meets(slot: int, run: Dictionary) -> bool:
	if bool(run.get("met", 0)):
		return false
	run["met"] = 1
	if not causes(String(run["scene"])).is_empty():
		_came_across(slot, run)
		var m := met_of(slot, String(run["scene"]))
		m["n"] = int(m["n"]) + 1
		run["nth"] = int(m["n"])
	return true


## What whoever asks says to somebody who has met the kind before, "" at the first: a line of its own each time, by turns.
static func again_line(run: Dictionary) -> String:
	var lines: Array = run_def(run).get("again", [])
	var n := int(run.get("nth", 0))
	return fill(run, String(lines[(n - 2) % lines.size()])) if n >= 2 and not lines.is_empty() else ""


## Past endings are kept until their word is said; the oldest go first.
func _trim(slot: int) -> void:
	var rs := runs(slot)
	var stands := WishPleas.standing(rs.values()).map(func(r: Dictionary) -> String: return String(r["qid"]))      # what one of these left in the town is there for good
	var done: Array = rs.keys().filter(func(k: String) -> bool: return String(rs[k]["state"]) in ["said", "lapsed"] and not (k in stands))
	done.sort_custom(func(a: String, b: String) -> bool: return int(rs[a]["day"]) < int(rs[b]["day"]) or (int(rs[a]["day"]) == int(rs[b]["day"]) and a < b))
	while rs.size() - stands.size() > int(rule("kept")) and not done.is_empty():
		rs.erase(done.pop_front())


static func has_all(run: Dictionary, marks: Array) -> bool:
	return marks.all(func(m: String) -> bool: return m in (run["marks"] as Array))


static func mark(run: Dictionary, m: String) -> void:
	if not (m in (run["marks"] as Array)):
		(run["marks"] as Array).append(m)


## Who stands where now: the roles this run shows. Before he has given his word only the first of them.
static func present(run: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var def := run_def(run)
	if String(run["state"]) != "open" and String(run["state"]) != "asked":
		return out
	for role: String in (run["people"] as Dictionary):
		var p: Dictionary = def["people"][role]
		if String(run["state"]) == "open" and role != String((def["first"] as Array)[0]):
			continue
		if has_all(run, p.get("show", [])):
			out.append(role)
	return out


## The person his business is with next, and why: {who, why}.
static func goal(run: Dictionary) -> Dictionary:
	for g: Dictionary in run_def(run).get("goal", []):
		if has_all(run, g.get("if", [])) and (run["people"] as Dictionary).has(String(g["who"])):
			return g
	return {}


## Every {name}, {sum} and {where_x} of a run's words.
static func args(run: Dictionary) -> Dictionary:
	var out: Dictionary = (run["v"] as Dictionary).duplicate()
	out["Item"] = String(out.get("item", "")).left(1).to_upper() + String(out.get("item", "")).substr(1)
	for role: String in (run["people"] as Dictionary):
		var p: Dictionary = run["people"][role]
		out[role] = String(p.get("first", String(p["name"]).get_slice(" of ", 0)))       # "Ivo of Quenendor" is Ivo to whoever speaks of him
		out["where_" + role] = where_of(p)
	for m: String in (run["money"] as Dictionary):
		out[m] = VoiceWords.money(int(run["money"][m]))
	return out


static func fill(run: Dictionary, text: String) -> String:
	return text.format(args(run))


static func says(run: Dictionary, role: String) -> String:
	var s: Dictionary = (run_def(run).get("says", {}) as Dictionary).get(role, {})
	for m: String in (s.get("if", {}) as Dictionary):
		if m in (run["marks"] as Array):
			return fill(run, String(s["if"][m]))
	return fill(run, String((s.get("variant", {}) as Dictionary).get(String(run["variant"]), s.get("body", ""))))


## What he can do before `role` now: [{id, label, hint, enabled, why}].
static func ways(run: Dictionary, role: String, purse: int) -> Array:
	var out: Array = []
	for w: Dictionary in run_def(run).get("ways", []):
		if String(w["at"]) != role or (w.has("variant") and String(w["variant"]) != String(run["variant"])):
			continue
		if (w.get("not", []) as Array).any(func(m: String) -> bool: return m in (run["marks"] as Array)):
			continue
		if w.has("marks") and has_all(run, w["marks"]):
			continue
		var ok := has_all(run, w.get("if", []))
		if not ok and not w.has("locked"):
			continue
		var hint := fill(run, String(w["hint"] if ok else w["locked"]))
		var cost := int((run["money"] as Dictionary).get(String(w.get("cost", "")), 0))
		if ok and cost > purse:
			ok = false
			hint += " " + word("why_cost")
		out.append({"id": String(w["id"]), "label": fill(run, String(w["label"])), "hint": hint, "enabled": ok})
	return out


static func way(run: Dictionary, id: String) -> Dictionary:
	for w: Dictionary in run_def(run).get("ways", []):
		if String(w["id"]) == id:
			return w
	return {}


## The run ends by `end` on `day`; the word a week later is drawn now, by the seed.
static func close(run: Dictionary, end: String, day: int, sd: int) -> Dictionary:
	var e: Dictionary = (run_def(run).get("ends", {}) as Dictionary).get(end, {})
	run["state"] = "ended"
	run["end"] = end
	run["end_day"] = day
	run["sum"] = fill(run, String(e.get("sum", "")))
	if (e.get("after", {}) as Dictionary).has("p"):
		run["after"] = "yes" if RealmRng.draw_f01(sd, RealmRng.hash_string(String(run["qid"])) & 0x7fffffff, RealmRng.STREAM_QST_CALLBACK, 7) < float(e["after"]["p"]) else "no"
	return e


## From a week after the end: {who, at, body, give, ways}, {} before, after his weeks, or when it is said.
static func after(run: Dictionary, day: int) -> Dictionary:
	if String(run["state"]) != "ended" or day < int(run["end_day"]) + int(rule("after_days")) or day > int(run["end_day"]) + int(rule("after_days") + rule("after_for")):
		return {}
	var a: Dictionary = ((run_def(run).get("ends", {}) as Dictionary).get(String(run["end"]), {}) as Dictionary).get("after", {})
	if String(run["after"]) != "":
		a = a[String(run["after"])]
	if a.is_empty() or not (run["people"] as Dictionary).has(String(a["who"])):
		return {}
	var body := String(a.get("body", ""))
	for m: String in (a.get("if", {}) as Dictionary):
		if m in (run["marks"] as Array):
			body = String(a["if"][m])
	body = body.replace("{give}", VoiceWords.money(int(a.get("give", 0))))
	return {"who": String(a["who"]), "at": String(a.get("at", "flagon")), "body": fill(run, body), "give": int(a.get("give", 0)), "ways": a.get("ways", [])}


# ------------------------------------------------------------------ what he left to others

func left_of(slot: int) -> Dictionary:
	if not _left.has(slot):
		_left[slot] = {"first_day": -1, "told_day": -1, "seen": {}, "words": [], "n": 0}
	return _left[slot]


## He has read notice `qid`, or been told of it, or taken it.
func saw(slot: int, qid: String) -> void:
	if qid != "":
		(left_of(slot)["seen"] as Dictionary)[qid] = 1
		if not (String(run_of(slot, qid).get("state", "")) in ["", "ended", "said", "lapsed"]):
			_came_across(slot, run_of(slot, qid))


## One quest he had seen, as it is now: when others ended it, or its time ran out, the town has a word about it. `how` is read off
## the quest: a solver the director names, the Chronicle's own ending, or nobody.
func look_back(slot: int, q: Dictionary, day: int) -> void:
	var l := left_of(slot)
	var qid := String(q.get("quest_id", ""))
	var st := String(q.get("state", "active"))
	if st == "active" or not (l["seen"] as Dictionary).has(qid):
		return
	(l["seen"] as Dictionary).erase(qid)
	var run := run_of(slot, qid)
	if String(run.get("state", "")) in ["ended", "said"] or bool(q.get("player_linked", false)) or not (st in ["moot", "failed", "resolved"]):
		return
	var kind := String(run.get("scene", String(q.get("situation_kind", ""))))
	var why := String(q.get("moot_cause", ""))
	var by := why.get_slice(" resolved the trouble", 0) if not q.has("subject_ids") and st == "moot" and why.contains(" resolved the trouble") else ""
	var how := "failed" if st == "failed" else ("moot" if by != "" else "own")
	var pair: Array = ((data().get("left", {}) as Dictionary).get("wish" if run.has("wish") else kind, {}) as Dictionary).get(how, [])
	var story: Dictionary = (kind_def(kind).get("causes", {}) as Dictionary).get(String(run.get("cause", "")), {})
	if not story.is_empty():
		pair = story["left"][how]
	if pair.size() < 2:
		return
	var a := args(run) if not run.is_empty() else {"place": String(q.get("settlement_name", ""))}
	a["by"] = by.left(1).to_lower() + by.substr(1)
	a["By"] = by.left(1).to_upper() + by.substr(1)
	var says: Array = [pair[0]] + pair.slice(2)              # [what is said, the short of it, other ways to say it...]
	l["n"] = int(l.get("n", 0)) + 1
	var row := {"qid": qid, "day": day, "how": how, "text": String(says[(int(l["n"]) - 1) % says.size()]).format(a), "short": String(pair[1]).format(a)}
	if not (String(row["text"]) + String(row["short"])).contains("{"):      # nobody known to name: nothing to tell
		(l["words"] as Array).append(row)


## The word somebody of the town has for him today, {} for none: the oldest, one a day, none on his first evening, and none that
## has gone stale. `call`: it would be called to him in the street, which waits until the day after.
func left_word(slot: int, day: int, call := false) -> Dictionary:
	var l := left_of(slot)
	if planted_silent or day <= int(l["first_day"]) or day <= int(l["told_day"]):
		return {}
	while not (l["words"] as Array).is_empty() and day > int(l["words"][0]["day"]) + int(rule("left_days")):
		(l["words"] as Array).pop_front()
	if (l["words"] as Array).is_empty() or (call and day <= int(l["words"][0]["day"])):
		return {}
	return l["words"][0]


func left_told(slot: int, day: int) -> void:
	var l := left_of(slot)
	l["told_day"] = day
	(l["words"] as Array).pop_front()


# ------------------------------------------------------------------ the data's faults

static func validate(d: Dictionary, anchors: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	for k: String in (d.get("kinds", {}) as Dictionary):
		var def: Dictionary = d["kinds"][k]
		var vs: Array = def.get("variants", [""])
		var people: Dictionary = def.get("people", {})
		for role: String in people:
			for a: String in (people[role] as Dictionary).get("at", []):
				if not anchors.has(a):
					errs.append("%s: nobody knows the place %s" % [k, a])
			if not (def.get("says", {}) as Dictionary).has(role):
				errs.append("%s: %s says nothing" % [k, role])
		var ends := {}
		for v: String in vs:
			var here := {}
			for w: Dictionary in def.get("ways", []):
				if String(w.get("variant", v)) != v:
					continue
				if not people.has(String(w["at"])):
					errs.append("%s: way %s is before nobody" % [k, w["id"]])
				if String(w.get("hint", "")) == "":
					errs.append("%s: way %s does not say what it costs" % [k, w["id"]])
				for m: String in ["cost", "pay"]:
					if w.has(m) and not (def.get("money", {}) as Dictionary).has(String(w[m])):
						errs.append("%s: way %s has no sum %s" % [k, w["id"], w[m]])
				var e := String((w.get("fight", {}) as Dictionary).get("won", w.get("end", "")))
				if e != "":
					here[e] = true
					ends[e] = true
			if here.size() < 2:
				errs.append("%s/%s: no real choice (%s)" % [k, v, here.keys()])
		for e: String in ends:
			var ed: Dictionary = (def.get("ends", {}) as Dictionary).get(e, {})
			var a: Dictionary = ed.get("after", {})
			for one: Dictionary in ([a["yes"], a["no"]] if a.has("p") else [a]):
				if not people.has(String(one.get("who", ""))) or (String(one.get("body", "")) == "" and not one.has("if")):
					errs.append("%s: nobody speaks of %s a week later" % [k, e])
			if def.has("mark_at") and not (ed.get("mark", {}) as Dictionary).has_all(["prop", "prompt", "title", "look"]):
				errs.append("%s: end %s leaves nothing to see" % [k, e])
			if String(ed.get("sum", "")) == "" or (not ed.has("chron") and not ed.has("dk") and not ed.has("won")):
				errs.append("%s: end %s leaves no mark" % [k, e])
		for told: Dictionary in [def] + (def.get("causes", {}) as Dictionary).values():      # the goal line is something to do ("ask why ..."), never a state of things (S32)
			for g: Dictionary in told.get("goal", []):
				var why := String(g.get("why", ""))
				if why != "" and (why[0] != why[0].to_lower() or why[0] == "{"):
					errs.append("%s: '%s' tells him nothing to do" % [k, why])
		if def.has("causes"):
			if String(def.get("cause", "")) == "" or (def["causes"] as Dictionary).has(String(def["cause"])) or (def.get("again", []) as Array).is_empty() or String(def.get("notice", "")) == "":
				errs.append("%s: its own story has no name, no notice, or nothing to say to one who has met it" % k)
			for c: String in def["causes"]:
				var cd: Dictionary = def["causes"][c]
				if not cd.has_all(["notice", "says", "goal", "ways", "ends", "left", "whom"]):
					errs.append("%s/%s: a story without its notice, its people's words, its ways, its ends or whom it is about" % [k, c])
				for how: String in ["moot", "own", "failed"]:
					if ((cd.get("left", {}) as Dictionary).get(how, []) as Array).size() < 2:
						errs.append("%s/%s: nobody says what became of it (%s)" % [k, c, how])
				for lost: String in _homeless(def, cd, ""):
					if not lost.begins_with("/left/"):
						errs.append("%s/%s: words with no place in the scene: %s" % [k, c, lost])
	return errs


## The words of `top` that over_words would drop: nothing of `base` stands there.
static func _homeless(base: Variant, top: Variant, at: String) -> Array[String]:
	var out: Array[String] = []
	if top is Dictionary:
		for k: Variant in top:
			var under: Variant = null
			if base is Dictionary:
				under = (base as Dictionary).get(k)
			elif base is Array:
				for row: Variant in base:
					if row is Dictionary and String((row as Dictionary).get("id", "")) == String(k):
						under = row
			out.append_array(_homeless(under, top[k], at + "/" + String(k)))
	elif top is Array and base is Array and (top as Array).size() == (base as Array).size():
		for i in (top as Array).size():
			out.append_array(_homeless(base[i], top[i], "%s/%d" % [at, i]))
	elif base == null or typeof(base) != typeof(top) or base is Array:
		out.append(at)
	return out


# ------------------------------------------------------------------ save (PLYR, per slot; docs/SAVES.md)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)
	_left.erase(s)
	_met.erase(s)


## Before a load (ValleySession.load_valley): a save from before this must not keep the journey being left.
static func begin_load(session: Object) -> void:
	var b := PleaBook.of(session)
	if b != null:
		b._slots.clear()
		b._left.clear()
		b._met.clear()
		b.loads += 1


func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not (_slots.has(s) or _left.has(s)):
		return {}
	var rs: Dictionary = runs(s).duplicate(true)
	for q: String in rs:
		rs[q]["place"] = str(rs[q]["place"])                   # a 64-bit id, which JSON's numbers would round
	return {"schema_version": SCHEMA_VERSION, "runs": rs, "left": left_of(s).duplicate(true), "met": (_met.get(s, {}) as Dictionary).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.pleas needs a slot"}
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].pleas is not a Dictionary" % int(s)}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(int(s))
		_left.erase(int(s))
		_met.erase(int(s))
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("runs") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].pleas: bad schema" % int(s)}
	var rs := {}
	for q: Variant in (dd["runs"] as Dictionary):
		var r: Variant = _whole(dd["runs"][q])
		if r is Dictionary and _sound(r):                     # a scene this version no longer has is let go
			r["place"] = String(r["place"]).to_int()
			rs[String(q)] = r
	_slots[int(s)] = rs
	loads += 1
	_left.erase(int(s))
	var l: Variant = _whole(dd.get("left", {}))
	var mine := left_of(int(s))
	if l is Dictionary and (l as Dictionary).get("seen") is Dictionary and (l as Dictionary).get("words") is Array:
		mine["first_day"] = int(l.get("first_day", -1))
		mine["told_day"] = int(l.get("told_day", -1))
		mine["n"] = int(l.get("n", 0))
		mine["seen"] = l["seen"]
		mine["words"] = (l["words"] as Array).filter(func(w: Variant) -> bool: return w is Dictionary and (w as Dictionary).has_all(["qid", "day", "how", "text", "short"]))
	_met[int(s)] = _met_from(_whole(dd.get("met")), rs)
	return {"ok": true, "error": ""}


## What he has come across, out of a save. One from before the stories had causes: every scene he was asked had its own words.
static func _met_from(m: Variant, rs: Dictionary) -> Dictionary:
	var out := {}
	if m is Dictionary:
		for scene: String in m:
			var row: Variant = m[scene]
			var all := causes(scene)
			if not all.is_empty() and row is Dictionary and (row as Dictionary).get("had") is Array:
				out[scene] = {"n": maxi(int((row as Dictionary).get("n", 0)), 0), "had": (row["had"] as Array).filter(func(c: Variant) -> bool: return c is String and c in all)}
		return out
	for q: String in rs:
		var scene := String(rs[q]["scene"])
		if not bool(rs[q].get("met", 0)) or causes(scene).is_empty():
			continue
		if not out.has(scene):
			out[scene] = {"n": 0, "had": [causes(scene)[0]]}
		out[scene]["n"] = int(out[scene]["n"]) + 1
	return out


static func _sound(r: Dictionary) -> bool:
	var def := run_def(r)
	return not def.is_empty() and r.get("people") is Dictionary and r.get("marks") is Array and r.get("money") is Dictionary and r.get("v") is Dictionary \
		and r.has_all(["qid", "state", "variant", "place", "day", "end", "end_day", "sum", "after", "title"]) \
		and (r["people"] as Dictionary).keys().all(func(k: String) -> bool: return (def["people"] as Dictionary).has(k)) \
		and (String(r["end"]) == "" or (def["ends"] as Dictionary).has(String(r["end"])))


## JSON brings whole numbers back as floats.
static func _whole(v: Variant) -> Variant:
	if v is float:
		return int(roundf(v))
	if v is Array:
		return (v as Array).map(_whole)
	if v is Dictionary:
		var out := {}
		for k: Variant in (v as Dictionary):
			out[String(k)] = _whole(v[k])
		return out
	return v
