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
##
## A GameSession subsystem ("pleas", PLYR, per slot). No draw but RealmRng; MULTIPLAYER_READY by slot.

const SUB_NAME := "pleas"
const SCHEMA_VERSION := 1
const DATA_PATH := "pleas/pleas.json"
## Chronicle kinds with a place of their own already: the granary takes the grain of a shortage (ValleyDeeds.deliver_grain).
const ELSEWHERE: Array[String] = ["shortage"]
const WORD_FIELDS: Array[String] = ["body", "label", "hint", "text", "locked", "why", "sum"]

static var _data: Dictionary = {}
static var _data_theme := ""
## Tests only: true is the town that says nothing of what he left.
static var planted_silent := false
## Tests only: true is the board as it was, with nobody anywhere to do the deed with.
static var planted_nobody := false

var _slots: Dictionary = {}       # slot -> {quest id -> run}
var _left: Dictionary = {}        # slot -> {first_day, told_day, seen: {quest id -> 1}, words: [{qid, day, how, text, short}]}


# ------------------------------------------------------------------ the data

static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _data.is_empty() or _data_theme != ThemeData.active_id():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = raw if raw is Dictionary else {}
		_data_theme = ThemeData.active_id()
		if _data_theme != ThemeData.DEFAULT_ID:
			var top: Variant = DataRoot.load_json(ThemeData.rel(DATA_PATH))
			if top is Dictionary:
				_data = over_words(_data, top, "", false)
	zzt = LoadTrace.zz(zzt, "plea_book.gd data:47")
	return _data


## `top`'s words over `base`: only words change (WORD_FIELDS, the shared words, the names), never what a way does or costs.
static func over_words(base: Variant, top: Variant, key: String, free: bool) -> Variant:
	var zzt := Time.get_ticks_usec()
	if base is Dictionary and top is Dictionary:
		var d: Dictionary = (base as Dictionary).duplicate()
		for k: Variant in top:
			if d.has(k):
				d[k] = over_words(d[k], top[k], String(k), free or String(k) in ["words", "names", "says", "if", "left"])
		return d
	zzt = LoadTrace.zz(zzt, "plea_book.gd over_words:58")
	if base is Array and top is Dictionary:                    # ways, by id
		return (base as Array).map(func(row: Variant) -> Variant:
			return over_words(row, top[row["id"]], key, free) if row is Dictionary and (top as Dictionary).has((row as Dictionary).get("id", "")) else row)
	zzt = LoadTrace.zz(zzt, "plea_book.gd over_words:61")
	if base is Array and top is Array and (free or key == "goal") and (base as Array).size() == (top as Array).size():
		return top if free else range((base as Array).size()).map(func(i: int) -> Variant: return over_words(base[i], top[i], key, false))
	zzt = LoadTrace.zz(zzt, "plea_book.gd over_words:63")
	if base is String and top is String and (free or key in WORD_FIELDS):
		return top
	zzt = LoadTrace.zz(zzt, "plea_book.gd over_words:65")
	return base


static func rule(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float((data().get("rules", {}) as Dictionary).get(key, 0.0))


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String((data().get("words", {}) as Dictionary).get(key, "")).format(args)


static func kind_def(kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (data().get("kinds", {}) as Dictionary).get(kind, {})


static func run_def(run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return kind_def(String(run.get("scene", "")))


## The scene of a quest: its situation kind; wolves are no band.
static func scene_of(q: Dictionary, subkind := 0) -> String:
	var zzt := Time.get_ticks_usec()
	var k := String(q.get("situation_kind", ""))
	zzt = LoadTrace.zz(zzt, "plea_book.gd scene_of:87")
	return "threat_wolves" if k == "threat" and subkind == 1 else k


## The situation kinds the density director may think up in the walked town: those that are between a few people and can be ended
## there. A siege, a famine or an empty throne is the Chronicle's to say, never a notice's.
static func thought_up() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	return ["feud", "debt", "missing_person", "lost_item", "ambition_blocked", "caravan_missing"]


static func offered(q: Dictionary, here: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if planted_nobody:
		return true
	zzt = LoadTrace.zz(zzt, "plea_book.gd offered:99")
	var k := String(q.get("situation_kind", ""))
	zzt = LoadTrace.zz(zzt, "plea_book.gd offered:100")
	if k in ELSEWHERE:
		return true
	zzt = LoadTrace.zz(zzt, "plea_book.gd offered:102")
	return not kind_def(k).is_empty() and int(q.get("settlement_id", 0)) == here


# ------------------------------------------------------------------ the subsystem

static func register(session: Object) -> PleaBook:
	var zzt := Time.get_ticks_usec()
	var gs: Object = session.get(&"game_session") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "plea_book.gd register:109")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "plea_book.gd register:111")
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	zzt = LoadTrace.zz(zzt, "plea_book.gd register:112")
	if cur is PleaBook:
		return cur as PleaBook
	zzt = LoadTrace.zz(zzt, "plea_book.gd register:114")
	var b := PleaBook.new()
	zzt = LoadTrace.zz(zzt, "plea_book.gd register:115")
	gs.call(&"register_subsystem", SUB_NAME, b)
	zzt = LoadTrace.zz(zzt, "plea_book.gd register:116")
	return b


static func of(session: Object) -> PleaBook:
	var zzt := Time.get_ticks_usec()
	return register(session)


func runs(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		_slots[slot] = {}
	zzt = LoadTrace.zz(zzt, "plea_book.gd runs:126")
	return _slots[slot]


func run_of(slot: int, qid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_slots.get(slot, {}) as Dictionary).get(qid, {})


## The words an ended quest is proclaimed with, "" when no slot ended it by a way of ours.
func outcome_words(qid: String) -> String:
	var zzt := Time.get_ticks_usec()
	for s: Variant in _slots:
		var r: Dictionary = (_slots[s] as Dictionary).get(qid, {})
		if String(r.get("state", "")) == "ended":
			return String(r.get("sum", ""))
	zzt = LoadTrace.zz(zzt, "plea_book.gd outcome_words:139")
	return ""


## "Ask Hobb, the green.": the one a notice's reader must see, "" for a quest that is nobody's here.
func whom_to_see(slot: int, qid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var run := run_of(slot, qid)
	zzt = LoadTrace.zz(zzt, "plea_book.gd whom_to_see:145")
	if run.is_empty() or not (String(run["state"]) in ["open", "asked"]):
		return ""
	zzt = LoadTrace.zz(zzt, "plea_book.gd whom_to_see:147")
	var p: Dictionary = run["people"][String((run_def(run)["first"] as Array)[0])]
	zzt = LoadTrace.zz(zzt, "plea_book.gd whom_to_see:148")
	return word("see", {"who": p["name"], "where": StoryEngine.word("anchors.%s.name" % String(p["at"]))})


# ------------------------------------------------------------------ a run

## `ctx`: {seed, day, subkind, names: {giver, s0, s1}, ids: {giver, s0, s1}, origin, goal, good, item, place, urgency}. Made once; the same quest gives the same people.
func begin(slot: int, q: Dictionary, ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var qid := String(q.get("quest_id", ""))
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:156")
	var have := run_of(slot, qid)
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:157")
	if not have.is_empty():
		return have
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:159")
	var scene := scene_of(q, int(ctx.get("subkind", 0)))
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:160")
	var def := kind_def(scene)
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:161")
	if qid == "" or def.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:163")
	var sd := int(ctx.get("seed", 1))
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:164")
	var key := RealmRng.hash_string(qid) & 0x7fffffff
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:165")
	var vars: Array = def.get("variants", [""])
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:166")
	var out := String(ctx.get("origin", "")) == String(ctx.get("place", ""))      # a cart of the town's own, on its way out
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:167")
	var haul := word("bound" if out else "from", {"town": ctx.get("goal", "") if out else ctx.get("origin", "")})
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:168")
	var run := {"qid": qid, "scene": scene, "title": String((q.get("surfaces", {}) as Dictionary).get("title", "")), "place": int(q.get("settlement_id", 0)), "state": "open",
		"variant": String(vars[RealmRng.draw_int_range(sd, key, RealmRng.STREAM_QST_TWIST, 1, 0, 0, vars.size() - 1)]), "marks": [], "day": int(ctx.get("day", 0)), "people": {}, "money": {},
		"v": {"haul": haul, "good": String(ctx.get("good", "")), "item": String(ctx.get("item", "")), "place": String(ctx.get("place", ""))},
		"end": "", "end_day": -1, "sum": "", "after": ""}
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:172")
	var u := clampf(float(ctx.get("urgency", 0.4)), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:173")
	for m: String in (def.get("money", {}) as Dictionary):
		var r: Array = def["money"][m]
		run["money"][m] = int(r[0]) + roundi(float(r[1]) * u)
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:176")
	var used: Array = []
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:177")
	for role: String in (def["people"] as Dictionary):
		var p: Dictionary = def["people"][role]
		if p.has("variant") and String(p["variant"]) != String(run["variant"]):
			continue
		var from := String(p["name"])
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
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:194")
	runs(slot)[qid] = run
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:195")
	_trim(slot)
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin:196")
	return run


## Past endings are kept until their word is said; the oldest go first.
func _trim(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var rs := runs(slot)
	zzt = LoadTrace.zz(zzt, "plea_book.gd _trim:202")
	var done: Array = rs.keys().filter(func(k: String) -> bool: return String(rs[k]["state"]) in ["said", "lapsed"])
	zzt = LoadTrace.zz(zzt, "plea_book.gd _trim:203")
	done.sort_custom(func(a: String, b: String) -> bool: return int(rs[a]["day"]) < int(rs[b]["day"]) or (int(rs[a]["day"]) == int(rs[b]["day"]) and a < b))
	zzt = LoadTrace.zz(zzt, "plea_book.gd _trim:204")
	while rs.size() > int(rule("kept")) and not done.is_empty():
		rs.erase(done.pop_front())


static func has_all(run: Dictionary, marks: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	return marks.all(func(m: String) -> bool: return m in (run["marks"] as Array))


static func mark(run: Dictionary, m: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not (m in (run["marks"] as Array)):
		(run["marks"] as Array).append(m)


## Who stands where now: the roles this run shows. Before he has given his word only the first of them.
static func present(run: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "plea_book.gd present:220")
	var def := run_def(run)
	zzt = LoadTrace.zz(zzt, "plea_book.gd present:221")
	if String(run["state"]) != "open" and String(run["state"]) != "asked":
		return out
	zzt = LoadTrace.zz(zzt, "plea_book.gd present:223")
	for role: String in (run["people"] as Dictionary):
		var p: Dictionary = def["people"][role]
		if String(run["state"]) == "open" and role != String((def["first"] as Array)[0]):
			continue
		if has_all(run, p.get("show", [])):
			out.append(role)
	zzt = LoadTrace.zz(zzt, "plea_book.gd present:229")
	return out


## The person his business is with next, and why: {who, why}.
static func goal(run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for g: Dictionary in run_def(run).get("goal", []):
		if has_all(run, g.get("if", [])) and (run["people"] as Dictionary).has(String(g["who"])):
			return g
	zzt = LoadTrace.zz(zzt, "plea_book.gd goal:237")
	return {}


## Every {name}, {sum} and {where_x} of a run's words.
static func args(run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = (run["v"] as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "plea_book.gd args:243")
	out["Item"] = String(out.get("item", "")).left(1).to_upper() + String(out.get("item", "")).substr(1)
	zzt = LoadTrace.zz(zzt, "plea_book.gd args:244")
	for role: String in (run["people"] as Dictionary):
		out[role] = String(run["people"][role]["name"]).get_slice(" of ", 0)       # "Ivo of Quenendor" is Ivo to whoever speaks of him
		out["where_" + role] = StoryEngine.word("anchors.%s.name" % String(run["people"][role]["at"]))
	zzt = LoadTrace.zz(zzt, "plea_book.gd args:247")
	for m: String in (run["money"] as Dictionary):
		out[m] = VoiceWords.money(int(run["money"][m]))
	zzt = LoadTrace.zz(zzt, "plea_book.gd args:249")
	return out


static func fill(run: Dictionary, text: String) -> String:
	var zzt := Time.get_ticks_usec()
	return text.format(args(run))


static func says(run: Dictionary, role: String) -> String:
	var zzt := Time.get_ticks_usec()
	var s: Dictionary = (run_def(run).get("says", {}) as Dictionary).get(role, {})
	zzt = LoadTrace.zz(zzt, "plea_book.gd says:258")
	for m: String in (s.get("if", {}) as Dictionary):
		if m in (run["marks"] as Array):
			return fill(run, String(s["if"][m]))
	zzt = LoadTrace.zz(zzt, "plea_book.gd says:261")
	return fill(run, String((s.get("variant", {}) as Dictionary).get(String(run["variant"]), s.get("body", ""))))


## What he can do before `role` now: [{id, label, hint, enabled, why}].
static func ways(run: Dictionary, role: String, purse: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "plea_book.gd ways:267")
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
	zzt = LoadTrace.zz(zzt, "plea_book.gd ways:283")
	return out


static func way(run: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for w: Dictionary in run_def(run).get("ways", []):
		if String(w["id"]) == id:
			return w
	zzt = LoadTrace.zz(zzt, "plea_book.gd way:290")
	return {}


## The run ends by `end` on `day`; the word a week later is drawn now, by the seed.
static func close(run: Dictionary, end: String, day: int, sd: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e: Dictionary = (run_def(run).get("ends", {}) as Dictionary).get(end, {})
	zzt = LoadTrace.zz(zzt, "plea_book.gd close:296")
	run["state"] = "ended"
	zzt = LoadTrace.zz(zzt, "plea_book.gd close:297")
	run["end"] = end
	zzt = LoadTrace.zz(zzt, "plea_book.gd close:298")
	run["end_day"] = day
	zzt = LoadTrace.zz(zzt, "plea_book.gd close:299")
	run["sum"] = fill(run, String(e.get("sum", "")))
	zzt = LoadTrace.zz(zzt, "plea_book.gd close:300")
	if (e.get("after", {}) as Dictionary).has("p"):
		run["after"] = "yes" if RealmRng.draw_f01(sd, RealmRng.hash_string(String(run["qid"])) & 0x7fffffff, RealmRng.STREAM_QST_CALLBACK, 7) < float(e["after"]["p"]) else "no"
	zzt = LoadTrace.zz(zzt, "plea_book.gd close:302")
	return e


## From a week after the end: {who, at, body, give, ways}, {} before, after his weeks, or when it is said.
static func after(run: Dictionary, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if String(run["state"]) != "ended" or day < int(run["end_day"]) + int(rule("after_days")) or day > int(run["end_day"]) + int(rule("after_days") + rule("after_for")):
		return {}
	zzt = LoadTrace.zz(zzt, "plea_book.gd after:309")
	var a: Dictionary = ((run_def(run).get("ends", {}) as Dictionary).get(String(run["end"]), {}) as Dictionary).get("after", {})
	zzt = LoadTrace.zz(zzt, "plea_book.gd after:310")
	if String(run["after"]) != "":
		a = a[String(run["after"])]
	zzt = LoadTrace.zz(zzt, "plea_book.gd after:312")
	if a.is_empty() or not (run["people"] as Dictionary).has(String(a["who"])):
		return {}
	zzt = LoadTrace.zz(zzt, "plea_book.gd after:314")
	var body := String(a.get("body", ""))
	zzt = LoadTrace.zz(zzt, "plea_book.gd after:315")
	for m: String in (a.get("if", {}) as Dictionary):
		if m in (run["marks"] as Array):
			body = String(a["if"][m])
	zzt = LoadTrace.zz(zzt, "plea_book.gd after:318")
	body = body.replace("{give}", VoiceWords.money(int(a.get("give", 0))))
	zzt = LoadTrace.zz(zzt, "plea_book.gd after:319")
	return {"who": String(a["who"]), "at": String(a.get("at", "flagon")), "body": fill(run, body), "give": int(a.get("give", 0)), "ways": a.get("ways", [])}


# ------------------------------------------------------------------ what he left to others

func left_of(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _left.has(slot):
		_left[slot] = {"first_day": -1, "told_day": -1, "seen": {}, "words": [], "n": 0}
	zzt = LoadTrace.zz(zzt, "plea_book.gd left_of:327")
	return _left[slot]


## He has read notice `qid`, or been told of it, or taken it.
func saw(slot: int, qid: String) -> void:
	var zzt := Time.get_ticks_usec()
	if qid != "":
		(left_of(slot)["seen"] as Dictionary)[qid] = 1


## One quest he had seen, as it is now: when others ended it, or its time ran out, the town has a word about it. `how` is read off
## the quest: a solver the director names, the Chronicle's own ending, or nobody.
func look_back(slot: int, q: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var l := left_of(slot)
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:340")
	var qid := String(q.get("quest_id", ""))
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:341")
	var st := String(q.get("state", "active"))
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:342")
	if st == "active" or not (l["seen"] as Dictionary).has(qid):
		return
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:344")
	(l["seen"] as Dictionary).erase(qid)
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:345")
	var run := run_of(slot, qid)
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:346")
	if String(run.get("state", "")) in ["ended", "said"] or bool(q.get("player_linked", false)) or not (st in ["moot", "failed", "resolved"]):
		return
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:348")
	var kind := String(run.get("scene", String(q.get("situation_kind", ""))))
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:349")
	var why := String(q.get("moot_cause", ""))
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:350")
	var by := why.get_slice(" resolved the trouble", 0) if not q.has("subject_ids") and st == "moot" and why.contains(" resolved the trouble") else ""
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:351")
	var how := "failed" if st == "failed" else ("moot" if by != "" else "own")
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:352")
	var pair: Array = ((data().get("left", {}) as Dictionary).get(kind, {}) as Dictionary).get(how, [])
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:353")
	if pair.size() < 2:
		return
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:355")
	var a := args(run) if not run.is_empty() else {"place": String(q.get("settlement_name", ""))}
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:356")
	a["by"] = by.left(1).to_lower() + by.substr(1)
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:357")
	a["By"] = by.left(1).to_upper() + by.substr(1)
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:358")
	var says: Array = [pair[0]] + pair.slice(2)              # [what is said, the short of it, other ways to say it...]
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:359")
	l["n"] = int(l.get("n", 0)) + 1
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:360")
	var row := {"qid": qid, "day": day, "how": how, "text": String(says[(int(l["n"]) - 1) % says.size()]).format(a), "short": String(pair[1]).format(a)}
	zzt = LoadTrace.zz(zzt, "plea_book.gd look_back:361")
	if not (String(row["text"]) + String(row["short"])).contains("{"):      # nobody known to name: nothing to tell
		(l["words"] as Array).append(row)


## The word somebody of the town has for him today, {} for none: the oldest, one a day, none on his first evening, and none that
## has gone stale. `call`: it would be called to him in the street, which waits until the day after.
func left_word(slot: int, day: int, call := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var l := left_of(slot)
	zzt = LoadTrace.zz(zzt, "plea_book.gd left_word:369")
	if planted_silent or day <= int(l["first_day"]) or day <= int(l["told_day"]):
		return {}
	zzt = LoadTrace.zz(zzt, "plea_book.gd left_word:371")
	while not (l["words"] as Array).is_empty() and day > int(l["words"][0]["day"]) + int(rule("left_days")):
		(l["words"] as Array).pop_front()
	zzt = LoadTrace.zz(zzt, "plea_book.gd left_word:373")
	if (l["words"] as Array).is_empty() or (call and day <= int(l["words"][0]["day"])):
		return {}
	zzt = LoadTrace.zz(zzt, "plea_book.gd left_word:375")
	return l["words"][0]


func left_told(slot: int, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var l := left_of(slot)
	zzt = LoadTrace.zz(zzt, "plea_book.gd left_told:380")
	l["told_day"] = day
	zzt = LoadTrace.zz(zzt, "plea_book.gd left_told:381")
	(l["words"] as Array).pop_front()


# ------------------------------------------------------------------ the data's faults

static func validate(d: Dictionary, anchors: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var errs: Array[String] = []
	zzt = LoadTrace.zz(zzt, "plea_book.gd validate:388")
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
			if String(ed.get("sum", "")) == "" or (not ed.has("chron") and not ed.has("dk")):
				errs.append("%s: end %s leaves no mark" % [k, e])
	zzt = LoadTrace.zz(zzt, "plea_book.gd validate:425")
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
	zzt = LoadTrace.zz(zzt, "plea_book.gd on_leave_slot:444")
	_left.erase(s)


## Before a load (ValleySession.load_valley): a save from before this must not keep the journey being left.
static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var b := PleaBook.of(session)
	zzt = LoadTrace.zz(zzt, "plea_book.gd begin_load:450")
	if b != null:
		b._slots.clear()
		b._left.clear()


func to_dict(s: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if s < 0 or not (_slots.has(s) or _left.has(s)):
		return {}
	zzt = LoadTrace.zz(zzt, "plea_book.gd to_dict:458")
	var rs: Dictionary = runs(s).duplicate(true)
	zzt = LoadTrace.zz(zzt, "plea_book.gd to_dict:459")
	for q: String in rs:
		rs[q]["place"] = str(rs[q]["place"])                   # a 64-bit id, which JSON's numbers would round
	zzt = LoadTrace.zz(zzt, "plea_book.gd to_dict:461")
	return {"schema_version": SCHEMA_VERSION, "runs": rs, "left": left_of(s).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s is int):
		return {"ok": false, "error": "PLYR.pleas needs a slot"}
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:467")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].pleas is not a Dictionary" % int(s)}
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:469")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:470")
	if dd.is_empty():
		_slots.erase(int(s))
		_left.erase(int(s))
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:474")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("runs") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].pleas: bad schema" % int(s)}
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:476")
	var rs := {}
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:477")
	for q: Variant in (dd["runs"] as Dictionary):
		var r: Variant = _whole(dd["runs"][q])
		if r is Dictionary and _sound(r):                     # a scene this version no longer has is let go
			r["place"] = String(r["place"]).to_int()
			rs[String(q)] = r
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:482")
	_slots[int(s)] = rs
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:483")
	_left.erase(int(s))
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:484")
	var l: Variant = _whole(dd.get("left", {}))
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:485")
	var mine := left_of(int(s))
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:486")
	if l is Dictionary and (l as Dictionary).get("seen") is Dictionary and (l as Dictionary).get("words") is Array:
		mine["first_day"] = int(l.get("first_day", -1))
		mine["told_day"] = int(l.get("told_day", -1))
		mine["n"] = int(l.get("n", 0))
		mine["seen"] = l["seen"]
		mine["words"] = (l["words"] as Array).filter(func(w: Variant) -> bool: return w is Dictionary and (w as Dictionary).has_all(["qid", "day", "how", "text", "short"]))
	zzt = LoadTrace.zz(zzt, "plea_book.gd from_dict:492")
	return {"ok": true, "error": ""}


static func _sound(r: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var def := run_def(r)
	zzt = LoadTrace.zz(zzt, "plea_book.gd _sound:497")
	return not def.is_empty() and r.get("people") is Dictionary and r.get("marks") is Array and r.get("money") is Dictionary and r.get("v") is Dictionary \
		and r.has_all(["qid", "state", "variant", "place", "day", "end", "end_day", "sum", "after", "title"]) \
		and (r["people"] as Dictionary).keys().all(func(k: String) -> bool: return (def["people"] as Dictionary).has(k)) \
		and (String(r["end"]) == "" or (def["ends"] as Dictionary).has(String(r["end"])))


## JSON brings whole numbers back as floats.
static func _whole(v: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	if v is float:
		return int(roundf(v))
	zzt = LoadTrace.zz(zzt, "plea_book.gd _whole:507")
	if v is Array:
		return (v as Array).map(_whole)
	zzt = LoadTrace.zz(zzt, "plea_book.gd _whole:509")
	if v is Dictionary:
		var out := {}
		for k: Variant in (v as Dictionary):
			out[String(k)] = _whole(v[k])
		return out
	zzt = LoadTrace.zz(zzt, "plea_book.gd _whole:514")
	return v
