class_name TownTrial
extends RefCounted
## Cloud PR (the lead, 31 December, "The trial: yes"; SIM_CONTRACT 20.30): whoever spoke for a town that rose for bread is called before the bench
## by a hard ruler, five days on, at ten. The Chronicle calls them (EK_TRIAL) and, left alone, judges them; here one is told and asked, may bring
## somebody who saw it and is afraid, pay beforehand, or speak, for them or against; and meets them again afterwards.
##   told    by whoever is spoken with in that town or the next ones, once, with the reason why it is he who is asked (`why_of`: he was there, he
##           stood with the watch, he lives there, he is a stranger); he says yes, or no, or asks what happens else
##   saw it  one of the town's cast, named by whoever asked: afraid of one of three things, and says so. The answer to that brings them, another
##           one ends it for the day. No dice
##   bench   a row on the court's own card (ValleyLawLife.open_court; X has the word there): before the day the clerk takes the fine and asks for a
##           word against; on the day, from ten to four, the charge, who speaks, his own word and the verdict (`weigh`: on the Chronicle's scale, the
##           witnesses by TrialSim's measure), and what it hung on
##   after   told in the town and the next ones; the one accused stands about, in the town or where they were sent, and knows him
## The Chronicle has the last word on everything (submit_trial). In the journal and on the goal line it is an entry like any (PlayerQuestLog
## "trial:<id>"). Kept: TownLifeLog part "trial" {told {key: day}, folk {id: [name, sex, age]}, id, sid, state (asked | taken | against | refused |
## done), asker, from, wit, wit_name, fear, tried (day), ok}; ids as text. With an older library nobody is called.

const _PlayerWords := preload("res://ui/kit/player_words.gd")
const PART := "trial"
const PREFIX := "trial:"
const QUEST := "trial:"
const ROW := "trial:case"           # on the court's card
const BENCH := "bench"              # the crew's `work`
const DATA_SUB := "towns/trial.json"
const KIND := 97                    # EK_TRIAL
const CALLED := 1
const ENDS := {2: "free", 3: "fined", 4: "sent"}
const FOR := 1
const AGAINST := 2
const PAID := 3
const SIDES := {1: "_for", 2: "_against", 3: "_paid"}
const HOW := {3: "unheard", 6: "opened", 7: "cleared"}
const DEED := {"unheard": 50, "opened": 75, "cleared": 60}      # of the weight, what was done (trials.cpp trial_weight); the rest is the ruler
const FINED := 53                   # trials.cpp kFined, kSentAway
const SENT := 70
const FEARS: Array[String] = ["alone", "words", "house"]
const LOOK_S := 1.0
const LOOK_BACK := 20000            # events, the first time; then only what is new

static var planted_deaf := false    # tests: what is said at the bench weighs nothing

var _wait := 0.0
var _read := {}                     # {of, at, rows}
var _houses := {}
var _rulers := {}                   # person id -> name: the whole roll of the realm is read for one
var _bodies: StandIns = null
var _drawn := ""
var _folk: Array = []               # whoever stood accused, where they are about (folk_now, once a second)


static func doc() -> Dictionary:
	return ThemeData.table(DATA_SUB)


static func part_of(lv: Node) -> TownTrial:
	var life := ValleyLife.of(lv) if lv is LivingValley else null
	var tl := life.provider("townlife") as TownLife if life != null else null
	return tl.handlers.get(PART) as TownTrial if tl != null else null


static func _ch(lv: Node) -> Object:
	var ch := TownRiot._ch(lv)
	return ch if ch != null and ch.has_method(&"trial_state") else null


# ------------------------------------------------------------------ what there is of it

## The cases in `evs`, added to `out`: [{id, sid, who, ruler, day (called), bench (the day), how, end ("" while it is open), end_day, to, side, by}].
static func rows(evs: Array, out: Array = []) -> Array:
	for e: Dictionary in evs:
		if int(e["kind"]) != KIND:
			continue
		var day := int(e["tick"]) / StoryEngine.TICKS_PER_DAY
		var step := int(e.get("subkind", 0))
		var act: Array = (e.get("actors", []) as Array).filter(func(a: Dictionary) -> bool: return int(a["type"]) == TownRiot.T_PERSON).map(func(a: Dictionary) -> int: return int(a["id"]))
		if step == CALLED:
			out.append({"id": int(e["id"]), "sid": int(e.get("place", 0)), "who": act[0], "ruler": act[1] if act.size() > 1 else 0, "day": day, "bench": int(e.get("payload0", 0)),
				"how": String(HOW.get(int(e.get("payload1", 0)), "unheard")), "end": "", "end_day": -1, "to": 0, "side": 0, "by": []})
		elif ENDS.has(step):
			for k in range(out.size() - 1, -1, -1):
				if int(out[k]["sid"]) == int(e.get("place", 0)) and String(out[k]["end"]) == "":
					(out[k] as Dictionary).merge({"end": ENDS[step], "end_day": day, "to": int(e.get("payload0", 0)), "side": int(e.get("payload1", 0)), "by": act}, true)
					break
	return out


## Those that are spoken of on `today`: the open ones up to their day, the others for `days` after it.
static func alive(all: Array, today: int, days: int) -> Array:
	return all.filter(func(c: Dictionary) -> bool: return today <= int(c["bench"]) + 1 if String(c["end"]) == "" else today - int(c["end_day"]) <= days)


func cases(lv: Node) -> Array:
	var ch := _ch(lv)
	if ch == null or doc().is_empty():
		return []
	var n := int(ch.call(&"event_count"))
	if int(_read.get("of", 0)) != ch.get_instance_id() or n < int(_read["at"]):
		_read = {"of": ch.get_instance_id(), "at": maxi(0, n - LOOK_BACK), "rows": []}
	if n > int(_read["at"]):
		_read["rows"] = alive(rows(ch.call(&"events_since", int(_read["at"]), 0.25, false), _read["rows"]), TownLife.today(lv), int(doc()["after_days"]))
		_read["at"] = n
	return _read["rows"]


## The newest case of the town `sid` ({} for none).
func of_town(lv: Node, sid: int) -> Dictionary:
	var l := cases(lv).filter(func(c: Dictionary) -> bool: return int(c["sid"]) == sid)
	return l.back() if not l.is_empty() else {}


func _case(lv: Node, id: String) -> Dictionary:
	for c: Dictionary in cases(lv):
		if str(int(c["id"])) == id:
			return c
	return {}


static func open(c: Dictionary) -> bool:
	return not c.is_empty() and String(c["end"]) == ""


## "before" its hour, "sits", or "past" ("" for a case that is over).
static func phase(lv: Node, c: Dictionary) -> String:
	if not open(c):
		return ""
	var h: Dictionary = doc()["hours"]
	var now := TownLife.today(lv) * 24.0 + TownLife.hour_of(lv) - int(c["bench"]) * 24.0
	return "before" if now < float(h["from"]) else ("sits" if now < float(h["until"]) else "past")


static func _me(lv: Node) -> int:
	return TownRiot.person_of(lv)


## Whose doing its end was, as the words have it: "_for", "_against", "_paid"; "" when it was not he.
static func mine(lv: Node, c: Dictionary) -> String:
	return String(SIDES.get(int(c["side"]), "")) if _me(lv) != 0 and (c["by"] as Array).has(_me(lv)) else ""


# ------------------------------------------------------------------ the judging (pure)

## What weighs on it: {sum, verdict, rows: [[whose word, how much; over 0 against the one accused]]}. `base`: the Chronicle's own (trial_state.weight),
## by which it judges when nobody comes. `side`: his word, 0 for none; `there`: he saw it; `cred`: how far they believe him there.
static func weigh(base: int, how: String, wit: bool, side: int, there: bool, cred: float) -> Dictionary:
	var conf := int((doc()["sure"] as Dictionary)["confidence"])
	var out: Array = [["deed", int(DEED[how])], ["ruler", base - int(DEED[how])]]
	if wit:
		out.append(["wit", -roundi(TrialSim._witness_weight({"hops": 0, "confidence": conf}))])
	if side != 0:
		out.append(["you", roundi(TrialSim._witness_weight({"hops": 0 if there else 1, "confidence": conf, "credibility": cred})) * (1 if side == AGAINST else -1)])
	var sum := base
	for r: Array in out.slice(2):
		sum += 0 if planted_deaf else int(r[1])
	return {"sum": sum, "verdict": 4 if sum >= SENT else (3 if sum >= FINED else 2), "rows": out}


static func _much(n: int) -> String:
	for row: Array in doc()["weighs"]:
		if absi(n) >= int(row[0]):
			return String(row[1])
	return ""


static func fine_of(base: int) -> int:
	return maxi(1, base * int((doc()["fine"] as Dictionary)["per_weight"]))


func _base(lv: Node, c: Dictionary) -> int:
	return int((_ch(lv).call(&"trial_state", int(c["sid"])) as Dictionary).get("weight", DEED[c["how"]]))


## What a town can say of it if nobody comes, by the ruler it has: "_mild" where the Chronicle's own judge would let him go (two in five), else "".
func _mild(lv: Node, c: Dictionary) -> String:
	return "_mild" if _base(lv, c) < FINED else ""


## How far they believe him in the town `sid`: whom the place knows for something, or who lives there, more; whom it knows for a thief, less.
static func _cred(lv: Node, sid: int) -> float:
	var k: Dictionary = doc()["sure"]
	var tm := TownMemory.of(lv.get(&"session"))
	var slot := TownLife._slot(lv)
	if not tm.made_good(slot, sid):
		return float(k["thief"])
	return float(k["known" if sid == _home(lv) or tm.knows(slot, sid, "") >= 0 else "plain"])


## Why it is he who is asked: "stood" with them at the door, "seen" it all, "watch", "own" town, "stranger".
static func why_of(lv: Node, c: Dictionary) -> String:
	var ri := TownRiot.part_of(lv)
	var r := ri.of_town(lv, int(c["sid"])) if ri != null else {}
	if not r.is_empty():
		if (r["by"] as Array).has(_me(lv)) and _me(lv) != 0 and String(r["end"]) in ["opened", "cleared"]:
			return "stood" if String(r["end"]) == "opened" else "watch"
		if TownRiot.given(lv, r) > 0 or String(TownRiot.book(lv).get("seen", "")) == str(int(r["id"])):
			return "seen"
	return "own" if int(c["sid"]) == _home(lv) else "stranger"


static func _was_there(lv: Node, c: Dictionary) -> bool:
	return why_of(lv, c) in ["stood", "seen", "watch"]


# ------------------------------------------------------------------ the words

static func _home(lv: Node) -> int:
	return TownRiot._sid(lv, TownLife.VALLEY_SID)


## Its book, whole numbers again after a load.
static func book(lv: Node) -> Dictionary:
	var b := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	for k: String in ["told", "folk"]:
		if not b.get(k) is Dictionary:
			b[k] = {}
	return b


## Whoever is accused, as TownRiot has them: {id, key, name, call, age, sex, seed}.
static func accused(lv: Node, c: Dictionary) -> Dictionary:
	var f: Array = (book(lv)["folk"] as Dictionary).get(str(int(c["id"])), [])
	if f.is_empty():
		return {"id": int(c["who"]), "key": "riot_home:%d" % int(c["who"]), "name": "", "call": String(doc()["no_name"]), "age": "adult", "sex": "", "seed": 1}
	return TownRiot.as_person(lv, int(c["sid"]), int(c["who"]), String(f[0]), int(f[2]), int(f[1]))


func words(lv: Node, c: Dictionary, text: String, more := {}) -> String:
	var d := doc()
	var p := accused(lv, c)
	var he: Array = d[{"f": "she", "m": "he"}.get(String(p["sex"]), "they")]
	var left := int(c["bench"]) - TownLife.today(lv)
	var a := {"who": p["call"], "he": he[0], "him": he[1], "his": he[2], "town": TownRiot._town_name(lv, int(c["sid"])), "ruler": _ruler(lv, c), "day": _PlayerWords.day_words(int(c["bench"])),
		"in": String((d["in"] as Dictionary)["today" if left <= 0 else ("one" if left == 1 else "more")]).format({"n": TownRiot.many(left)}), "house": house(lv, int(c["sid"])), "wit": String(book(lv).get("wit_name", "")).get_slice(" ", 0),
		"asker": String(book(lv).get("asker", "")), "to": TownRiot._town_name(lv, int(c["to"])) if int(c["to"]) != 0 else "", "wage": str(int(d["wage"]))}
	a["He"] = String(he[0]).left(1).to_upper() + String(he[0]).substr(1)
	a.merge(more, true)
	return StoryEngine.begin_well(text, a).format(a)


func _ruler(lv: Node, c: Dictionary) -> String:
	if not _rulers.has(int(c["ruler"])):
		_rulers[int(c["ruler"])] = TownRiot._ruler(lv, c)
	return String(_rulers[int(c["ruler"])])


## Where the bench of the town `sid` sits, in words.
func house(lv: Node, sid: int) -> String:
	if sid == _home(lv):
		return String(doc()["home_house"])
	if not _houses.has(sid):
		_houses[sid] = String(ValleyLawLife.of(lv).towns_of(lv).places(sid).get("court_house", ""))
	return String(_houses[sid]) if String(_houses[sid]) != "" else String(doc()["no_house"])


# ------------------------------------------------------------------ told, and asked

## A talk of his with the resident `key` of the town `sid` (SettlementTalk, ValleyTalk): the news of a case as it opens, and the rows of whoever asked
## him, or of whoever saw it and is afraid. `name_`: theirs; `at`: where that town lies.
static func talk(lv: Node, out: Dictionary, key: String, name_: String, sid: int, at: Vector2, opening: bool) -> Dictionary:
	var me := part_of(lv)
	if me == null or key == "" or _ch(lv) == null or doc().is_empty() or bool(out.get("closed", false)):
		return out
	var b := book(lv)
	var npc := int(out.get("npc", 0))
	var own := me._own_case(lv, key)
	var line := ""
	if opening and not own.is_empty():                   # the one accused himself: once for each way it stands
		var tag := "%dm%s" % [int(own["id"]), _met(lv, own)]
		if not (b["told"] as Dictionary).has(tag):
			(b["told"] as Dictionary)[tag] = TownLife.today(lv)
			line = me.words(lv, own, spoken(String((doc()["met"] as Dictionary)[_met(lv, own)])))
	elif opening:
		line = me._wit_line(lv, b, key)
	if line == "" and opening and own.is_empty() and String(b.get("wit", "")) != key:
		line = me.word_of(lv, sid, at, npc, key, name_)
	if line != "":
		out["lines"] = (out.get("lines", []) as Array) + [{"who": npc, "text": line, "kind": "stories" if sid == _home(lv) else "place", "feel": "stern"}]      # (one strong thing at a time in his own town: OneVoice)
	var menu := (out.get("menu", []) as Array).filter(func(r: Dictionary) -> bool: return not String(r.get("id", "")).begins_with(PREFIX))
	out["menu"] = me._rows_for(lv, b, key) + menu
	return out


func _rows_for(lv: Node, b: Dictionary, key: String) -> Array:
	var c := _case(lv, String(b.get("id", "")))
	if phase(lv, c) != "before":
		return []
	var row := func(id: String, text: String) -> Dictionary: return {"id": PREFIX + id, "label": words(lv, c, text)}
	if String(b["state"]) == "asked" and String(b.get("asker_key", "")) == key:
		return [row.call("yes", String(doc()["row_yes"]))] + ([] if bool(b.get("what", false)) else [row.call("what", String(doc()["row_what"]))]) + [row.call("no", String(doc()["row_no"]))]
	if _wit_open(lv, b) and String(b["wit"]) == key and int(b.get("tried", -1)) != TownLife.today(lv):
		return FEARS.map(func(f: String) -> Dictionary: return row.call("say:" + f, String((doc()["say"] as Dictionary)[f])))
	return []


## What somebody in the town `here` (at `at`) says of a case, unasked: once that it is to be, once how it came out. The first that he hears of becomes
## his to say yes or no to, and `key` the one who asked. "" for nothing.
func word_of(lv: Node, here: int, at: Vector2, seed_n: int, key: String, name_: String) -> String:
	var b := book(lv)
	var told: Dictionary = b["told"]
	var today := TownLife.today(lv)
	var far := float(doc()["near_m"])
	var best := {}
	for c: Dictionary in cases(lv):
		var tag := "%d%s" % [int(c["id"]), "" if open(c) else "e"]
		if told.has(tag) or (open(c) and phase(lv, c) != "before"):
			continue
		var pos := TownRiot._pos_of(lv, int(c["sid"])) if int(c["sid"]) != _home(lv) else Vector2.ZERO
		var d := 0.0 if int(c["sid"]) == here else (at.distance_to(pos) if pos.is_finite() else INF)
		if d <= far:
			far = d
			best = {"c": c, "tag": tag, "pos": pos}
	if best.is_empty():
		return ""
	var c: Dictionary = best["c"]
	told[best["tag"]] = today
	for k: String in told.keys():
		if today - int(told[k]) > 90:
			told.erase(k)
	if not open(c):
		var pool: Dictionary = doc()["end"]
		var broke := String(b.get("id", "")) == str(int(c["id"])) and String(b.get("broke", "")) == String(b["id"])
		return words(lv, c, TownRiot._pick(pool["broken" if broke else String(c["end"]) + mine(lv, c)], seed_n))
	var line := words(lv, c, String(doc()["here" if int(c["sid"]) == here else "there"]))
	if (best["pos"] as Vector2).is_finite():
		var p: Vector2 = best["pos"]
		MapKnowledge.of(lv.get(&"session")).mark(TownLife._slot(lv), {"id": "%s:%d" % [PART, int(c["id"])], "kind": "rumour", "pos": Vector3(p.x, 0.0, p.y), "words": "%s: %s" % [TownRiot._town_name(lv, int(c["sid"])), words(lv, c, String(doc()["mark"]))],
			"source": "", "truth": "true", "state": "rumoured", "tick": ValleyRumours._tick(lv)})
	if String(b.get("state", "")) in ["taken", "against"] and open(_case(lv, String(b["id"]))):
		return line                                      # one at a time
	for k: String in ["wit", "wit_name", "fear", "tried", "ok", "what", "broke"]:
		b.erase(k)
	b.merge({"id": str(int(c["id"])), "sid": str(int(c["sid"])), "state": "asked", "asker": name_ if here == _home(lv) else name_.get_slice(" ", 0), "asker_key": key}, true)
	return line + " " + words(lv, c, String((doc()["why"] as Dictionary)[why_of(lv, c)]))


## The answer to one of the rows above: [lines, outcome]. (ValleyTalk asks it so of every part, SettlementTalk by `say`.)
func answer(_tl: Object, lv: Node, choice: String) -> Array:
	var b := book(lv)
	var d := doc()
	var c := _case(lv, String(b.get("id", "")))
	if phase(lv, c) != "before":
		return [[], ""]
	var what := choice.trim_prefix(PREFIX)
	match what:
		"what":
			b["what"] = true
			return [[words(lv, c, String(d["what" + _mild(lv, c)]))], "trial_what"]
		"no":
			b["state"] = "refused"
			return [[words(lv, c, String(d["no"]))], "trial_no"]
		"yes":
			b["state"] = "taken"
			_find_witness(lv, c, b)
			var out: Array = [words(lv, c, String(d["yes"]))]
			if String(b.get("wit", "")) != "":
				out.append(words(lv, c, String(d["yes_wit"])))
			out.append(words(lv, c, String(d["yes_fine"])))
			_into_journal(lv, c, b)
			return [out, "trial_yes"]
	if not what.begins_with("say:") or not _wit_open(lv, b):
		return [[], ""]
	if what.trim_prefix("say:") != String(b["fear"]):
		b["tried"] = TownLife.today(lv)
		return [[words(lv, c, String(d["fear_no"]))], "trial_not_yet"]
	b["ok"] = 1
	_note(lv, words(lv, c, String((d["journal"] as Dictionary)["wit_ok"])))
	look(lv)
	return [[words(lv, c, String((d["fear_yes"] as Dictionary)[b["fear"]]))], "trial_brought"]


static func say(lv: Node, npc: int, choice: String, last: Dictionary) -> Dictionary:
	var out := last.duplicate(true)
	out["lines"] = (part_of(lv).answer(null, lv, choice)[0] as Array).map(func(t: String) -> Dictionary: return {"who": npc, "text": t, "kind": "place"})
	return out


# ------------------------------------------------------------------ whoever saw it

static func _wit_open(lv: Node, b: Dictionary) -> bool:
	return String(b.get("state", "")) == "taken" and String(b.get("wit", "")) != "" and int(b.get("ok", 0)) == 0


func _wit_line(lv: Node, b: Dictionary, key: String) -> String:
	var c := _case(lv, String(b.get("id", "")))
	if String(b.get("wit", "")) != key or String(b.get("state", "")) != "taken" or phase(lv, c) != "before":
		return ""
	if int(b.get("ok", 0)) == 1:
		return words(lv, c, String(doc()["fear_ok"]))
	return words(lv, c, String((doc()["fear"] as Dictionary)[b["fear"]])) if int(b.get("tried", -1)) != TownLife.today(lv) else ""


## One grown person of the town's own cast, by the case's number: nobody of the watch, no innkeeper, nobody of the accused's name, not who asked, nobody
## with a matter of their own.
func _find_witness(lv: Node, c: Dictionary, b: Dictionary) -> void:
	var sid := int(c["sid"])
	var one := String(accused(lv, c)["name"]).get_slice(" ", 0)
	var can: Array = []                                  # [key, name]
	if sid == _home(lv):
		var ai: Variant = lv.get(&"ai_director")
		var res: Variant = (ai as Object).get(&"residents") if ai is Object and is_instance_valid(ai) else null
		for a: ValleyResidents.Agent in (res as ValleyResidents).agents if res is ValleyResidents else []:
			if a.age == "adult" and not String(a.person.get("role", "")) in ["guard", "innkeep", "official"] and not bool(a.act.get("duelist", false)):
				can.append([a.key, a.speaker])
	else:
		var tw := TownRiot._town(lv, "s%d" % sid)
		for r: Dictionary in tw.cast.get("residents", []) if tw != null else []:
			if String(r.get("age_band", "")) == "adult" and not r.has("watch") and not r.has("visitor") and String(r.get("role", "")) != "innkeep" and int(r.get("person", 0)) == 0:
				can.append([String(r["id"]), String(r["name"])])
	var hb := ValleyHamlets.book(lv)
	var runs: Array = hb.runs(TownLife._slot(lv)).values() if hb != null else []      # whoever has a matter of their own to speak of (cloud MQ) has no room for this
	can = can.filter(func(x: Array) -> bool: return not runs.any(func(run: Dictionary) -> bool: return HamletBook.role_of(run, x[0]) != "") and String(x[1]).split(" ", false).size() <= 2 and x[0] != String(b.get("asker_key", "")) and String(x[1]).get_slice(" ", 0) != one)
	if can.is_empty():
		return
	can.sort()
	var from := posmod(int(c["id"]), can.size())
	var x: Array = can[from]
	for k in can.size() if sid != _home(lv) else 0:      # from there on the first who is out of doors for half of the day: whom one never meets one cannot ask
		if _hours_out(lv, sid, String(can[(from + k) % can.size()][0])) >= 4:
			x = can[(from + k) % can.size()]
			break
	b["wit"] = x[0]
	b["wit_name"] = x[1]
	b["fear"] = FEARS[posmod(int(c["id"]) / 7, FEARS.size())]


static func _hours_out(lv: Node, sid: int, key: String) -> int:
	var sc := SettlementTalk.crowd_of(lv)
	return range(9, 17).filter(func(h: int) -> bool: return not bool(sc.whereabouts(sid, key, h + 0.5).get("indoors", true))).size() if sc != null else 0


# ------------------------------------------------------------------ the journal, the goal line, the compass

static func _log(lv: Node) -> PlayerQuestLog:
	return (lv.get(&"session") as Object).get(&"quest_log") as PlayerQuestLog


func _goal(lv: Node, c: Dictionary, b: Dictionary) -> String:
	var g: Dictionary = doc()["goal"]
	var now := TownLife.today(lv) >= int(c["bench"])
	if String(b["state"]) == "against":
		return words(lv, c, String(g["against_today" if now else "against"]))
	if _wit_open(lv, b) and not now:
		return words(lv, c, String(g["wit"]))
	return words(lv, c, String(g["today" if now else "go"]))


## Everything the card and the journal say of it, by the names MQ gave the card's record (PlayerQuestLog.set_task, claude/cloud-mq-tasks): once that is
## here, `_follow` hands this over in one line.
func task_of(lv: Node, c: Dictionary, b: Dictionary) -> Dictionary:
	var j: Dictionary = doc()["journal"]
	var a := "_against" if String(b["state"]) == "against" else ""
	return {"aim": _goal(lv, c, b), "who": _ruler(lv, c) if a != "" else String(b.get("asker", "")), "why": words(lv, c, String(j["cause" + a])), "scale": 1, "due": int(c["bench"]),
		"due_hour": int((doc()["hours"] as Dictionary)["from"]), "due_what": String(j["due_what"]), "if_late": words(lv, c, String(j["late" + _mild(lv, c)])), "gain": words(lv, c, String(j["gain" + a])),
		"loss": words(lv, c, String(j["loss" + a])), "fresh": false}


## It stands in the journal: for whom and why, by when and what if nobody comes, what he may win and lose by it.
func _into_journal(lv: Node, c: Dictionary, b: Dictionary) -> void:
	var ql := _log(lv)
	if ql == null:
		return
	var against := String(b["state"]) == "against"
	var qid := QUEST + str(int(c["id"]))
	var k := task_of(lv, c, b)
	var full := " ".join(["why", "if_late", "gain", "loss"].map(func(n: String) -> String: return String(k[n])))
	var title := words(lv, c, String(doc()["title_against" if against else "title"]))
	if ql.accept_quest(TownLife._slot(lv), {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": PART, "settlement_id": int(c["sid"]), "settlement_name": TownRiot._town_name(lv, int(c["sid"])),
			"giver_name": k["who"], "player_linked": true, "surfaces": {"title": title, "objective": k["aim"], "journal_full": full},
			"clock": {"clock_kind": "standard", "days_remaining": maxi(0, int(k["due"]) - TownLife.today(lv))}}, ValleyRumours._tick(lv)):
		ql.pin_quest(TownLife._slot(lv), qid)            # what he has just said yes to
		return
	var e := ql.accepted_entry(TownLife._slot(lv), qid)      # he spoke with the clerk as well
	if not e.is_empty() and String(e["title"]) != title:
		e["title"] = title
		(e["notes"] as Array).append(full)


func _note(lv: Node, text: String) -> void:
	var ql := _log(lv)
	var e := ql.accepted_entry(TownLife._slot(lv), QUEST + String(book(lv)["id"])) if ql != null else {}
	if not e.is_empty() and not text in (e["notes"] as Array):
		(e["notes"] as Array).append(text)


## MQ's record of a task (PlayerQuestLog.set_task: who, why, how big, by when and what if not): handed over when the entry has none yet, or when what
## he has to do now has changed. A log without that function keeps the same words in its notes.
static func hand_over(ql: Object, slot: int, qid: String, task: Dictionary) -> void:
	# signal_fit: ok PlayerQuestLog.set_task comes with MQ's branch cloud-mq-tasks; till then the words stand in the entry's notes
	if ql == null or not ql.has_method(&"set_task"):
		return
	var e: Dictionary = ql.call(&"accepted_entry", slot, qid)
	if not e.is_empty() and String((e.get("task", {}) as Dictionary).get("aim", "")) != String(task["aim"]):
		ql.call(&"set_task", slot, qid, task)


## The entry follows its case: the days count down; when it is over it is closed, and where nobody else has told him, he is told.
func _follow(lv: Node) -> void:
	var b := book(lv)
	if not String(b.get("state", "")) in ["taken", "against"]:
		return
	var c := _case(lv, String(b["id"]))
	var ql := _log(lv)
	var slot := TownLife._slot(lv)
	var qid := QUEST + String(b["id"])
	if open(c):
		ql.set_objective(slot, qid, _goal(lv, c, b))
		var e := ql.accepted_entry(slot, qid)
		if not e.is_empty():
			e["days_remaining"] = maxi(0, int(c["bench"]) - TownLife.today(lv))
		hand_over(ql, slot, qid, task_of(lv, c, b))
		return
	b["state"] = "done"
	var over: Dictionary = doc()["over"]
	if c.is_empty():
		ql.fail_quest(slot, qid, ValleyRumours._tick(lv), String(over["without"]))
	elif mine(lv, c) == "":
		b["broke"] = String(b["id"])
		var end := words(lv, c, String(over[c["end"]]))
		ql.fail_quest(slot, qid, ValleyRumours._tick(lv), String(over["without"]) + " " + end)
		ValleyFirstHour.tell(lv, words(lv, c, String(doc()["late_told"]), {"end": end}), "story")
	else:
		ql.complete_quest(slot, qid, ValleyRumours._tick(lv), words(lv, c, String(over["paid" if int(c["side"]) == PAID else String(c["end"])])))


## The place his entry `qid` leads to now (QuestWhere): whoever saw it, or the house they are in; else the bench. {} for none.
static func where(lv: Node, qid: String) -> Dictionary:
	var me := part_of(lv)
	var b := book(lv)
	var c := me._case(lv, String(b.get("id", ""))) if me != null else {}
	if not open(c) or qid != QUEST + String(b["id"]):
		return {}
	var sid := int(c["sid"])
	if _wit_open(lv, b) and TownLife.today(lv) < int(c["bench"]):
		var ai: Variant = lv.get(&"ai_director")
		var res: Variant = (ai as Object).get(&"residents") if ai is Object and is_instance_valid(ai) else null
		var h: ValleyResidents.Agent = (res as ValleyResidents).agent(String(b["wit"])) if res is ValleyResidents and sid == _home(lv) else null
		if h != null and h.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]:
			return {"pos": h.pos, "person": true, "tall": 1.7}
		var sc := SettlementTalk.crowd_of(lv)
		var a := sc.agent(String(b["wit"])) if sc != null and sid != _home(lv) else null
		if a != null and a.drawn and a.phase != SettlementCrowd.PH_INDOORS:
			return {"pos": a.pos, "person": true, "tall": 1.7}
		var w := sc.whereabouts(sid, String(b["wit"])) if sc != null and sid != _home(lv) else {}
		if w.has("pos"):                                 # out of sight yet: where their day has them, be it a field, or the house they are in
			var p: Vector2 = w["pos"]
			return {"pos": Vector3(p.x, float((lv.get(&"world") as Object).call(&"ground_y_at", p.x, p.y)), p.y)}
	var ll := ValleyLawLife.of(lv)
	var at: Variant = (ll.home_places(lv) if sid == _home(lv) else ll.towns_of(lv).places(sid)).get("court")
	return {"pos": at} if at is Vector3 else {}


# ------------------------------------------------------------------ those who are there

func tick(_tl: Object, lv: Node, dt: float) -> void:
	_wait -= dt
	if _wait > 0.0 or lv == null:
		return
	_wait = LOOK_S
	look(lv)


func look(lv: Node) -> void:
	if _ch(lv) == null or doc().is_empty():
		return
	var folk: Dictionary = book(lv)["folk"]
	for c: Dictionary in cases(lv):
		if not folk.has(str(int(c["id"]))) and open(c):
			var st: Dictionary = _ch(lv).call(&"trial_state", int(c["sid"]))
			if int(st.get("called", 0)) == int(c["id"]) and st.has("sex"):
				folk[str(int(c["id"]))] = [String(st["who_name"]), int(st["sex"]), int(st["age"])]
	while folk.size() > 12:
		folk.erase(folk.keys()[0])
	_follow(lv)
	var sc := SettlementTalk.crowd_of(lv)
	for tw: SettlementCrowd.Town in sc.towns if sc != null else []:
		if tw.day.is_empty() or tw.ctx.is_empty() or not (CityDay.has_day(tw.rec) or VillageDay.has_day(tw.rec)) or String(tw.working.get("work", "")) == RiotCrew.RISEN:
			continue
		var c := of_town(lv, int(tw.rec.get("settlement_id", 0)))
		var on := open(c) and TownLife.today(lv) == int(c["bench"])
		var ok := on and String(book(lv).get("id", "")) == str(int(c["id"])) and int(book(lv).get("ok", 0)) == 1
		var want := "%s%d%s" % [PREFIX, int(c["id"]), "w" if ok else ""] if on else ""
		var has := String(tw.working.get("id", ""))
		if want != "" and has != want:
			sc.set_to_work(tw.idx, _crew(lv, tw, c, want, String(book(lv)["wit"]) if ok else "", sc.seed_val))
		elif want == "" and has.begins_with(PREFIX):
			sc.set_to_work(tw.idx, {})
	_folk = folk_now(lv)
	if StandIns.shown():
		_draw(lv)


## On the day some of those who stood before the granary stand before the bench, and whoever saw it, if he brought them (SettlementCrowd.set_to_work).
static func _crew(lv: Node, tw: SettlementCrowd.Town, c: Dictionary, id: String, wit: String, seed_v: int) -> Dictionary:
	var pl := _court(tw, String(ValleyLawLife.of(lv).towns_of(lv).duty(int(c["sid"]), "court").get("building_id", "")))
	var all: Dictionary = RiotCrew.people(tw.rec, tw.cast, tw.ctx, int(c["id"]), seed_v)
	var folk: Array = (all["crowd"] as Array) + (all["next"] as Array)
	folk = ([wit] if wit != "" else []) + folk.filter(func(k: String) -> bool: return k != wit)
	var o: Vector2 = pl["face"]
	var h: Dictionary = doc()["hours"]
	var b := before_bench(lv, int(c["sid"]))
	var room: Array = (pl["crowd"] as Array).filter(func(p: Vector2) -> bool: return b.is_empty() or p.distance_to(b["pos"]) > 0.9)
	var out := {"id": id, "work": BENCH, "at": pl["at"], "face": o, "stands": [], "yaws": [], "tools": [""], "who": {}, "watch": [], "speaker": "", "next": [], "sure": [wit]}
	for k in mini(mini(folk.size(), room.size()), int(doc()["crowd"]) + (1 if wit != "" else 0)):
		out["who"][folk[k]] = [[int(h["from"]) - 1, int(h["until"]) - 3, WorksCrew.KIND, str(k)]]
		(out["stands"] as Array).append(room[k])
		(out["yaws"] as Array).append(atan2(-o.x, -o.y))
	var him := String(resident(tw, int(c["who"])).get("id", ""))      # one of the town's people by now: he comes as they do, and stands before them
	out["next"] = folk.slice((out["who"] as Dictionary).size()).filter(func(k: String) -> bool: return k != him)
	(out["sure"] as Array).append(him)
	if him != "" and not b.is_empty():
		out["who"][him] = [[int(h["from"]) - 1, int(h["until"]) - 3, WorksCrew.KIND, str((out["stands"] as Array).size())]]
		(out["stands"] as Array).append(b["pos"])
		(out["yaws"] as Array).append(atan2((b["face"] as Vector2).x, (b["face"] as Vector2).y))
	return out


## {at, face, crowd}: before the door of the house where the bench of the town sits, else on its square.
static func _court(tw: SettlementCrowd.Town, building_id: String) -> Dictionary:
	var at: Vector2 = tw.rec["pos"]
	var o := Vector2(0, 1)
	var b := ValleyLawTowns._building(tw, building_id)
	if not b.is_empty():
		at = b["door"]
		o = at - (b["pos"] as Vector2)
		o = o.normalized() if o.length() > 0.01 else Vector2(0, 1)
	var side := Vector2(-o.y, o.x)
	var crowd: Array = []
	for row in 4:
		for k in 7:
			var p := at + o * (3.4 + 1.3 * row) + side * (ceilf(k / 2.0) * (1.0 if k % 2 == 1 else -1.0) * 1.3 + (0.6 if row % 2 == 1 else 0.0))
			if WorksCrew._free(tw.rec, p, 0.45):
				crowd.append(p)
	return {"at": at, "face": o, "crowd": crowd}


## The one accused among the cast of `tw`: whoever is called becomes a person of the Chronicle, and the next time the country is laid (a load) they are
## one of the town's people like any other, with a house and a day. {} until then.
static func resident(tw: SettlementCrowd.Town, who: int) -> Dictionary:
	for r: Dictionary in tw.cast.get("residents", []):
		if who != 0 and int(r.get("person", 0)) == who:
			return r
	return {}


## Whose words the one accused has now (`met` in the data).
static func _met(lv: Node, c: Dictionary) -> String:
	if open(c):
		return "called"
	return "broken" if String(book(lv).get("broke", "")) == str(int(c["id"])) else String(c["end"]) + mine(lv, c)


## Only what is said of a card's words, for a talk, where nobody has to be told who speaks.
static func spoken(text: String) -> String:
	var parts := text.split("\"")
	var out: Array = []
	for i in range(1, parts.size(), 2):
		out.append(parts[i].trim_suffix(",") + ("." if parts[i].ends_with(",") else ""))
	return " ".join(out)


## The case of the resident `key`, who is the one accused himself; {} for anybody else.
func _own_case(lv: Node, key: String) -> Dictionary:
	var sc := SettlementTalk.crowd_of(lv)
	var a := sc.agent(key) if sc != null else null
	if a == null or int(a.r.get("person", 0)) == 0:
		return {}
	for c: Dictionary in cases(lv):
		if int(c["who"]) == int(a.r["person"]):
			return c
	return {}


## Whoever stands accused, or stood, and has no house in the town yet: where they are about now, [{... as accused(), case, sid, met (whose words), pos, yaw}].
func folk_now(lv: Node) -> Array:
	var out: Array = []
	var hr := TownLife.hour_of(lv)
	var hs: Array = doc().get("folk_hours", [0, 0])
	if hr < float(hs[0]) or hr >= float(hs[1]):
		return out
	for c: Dictionary in cases(lv):
		var p := accused(lv, c)
		var sid := int(c["to"]) if String(c["end"]) == "sent" else int(c["sid"])
		if String(p["name"]) == "" or phase(lv, c) == "past":
			continue
		var pl := {}
		if sid == _home(lv):
			var nav: Variant = (lv.get(&"ai_director") as Object).get(&"nav") if is_instance_valid(lv.get(&"ai_director")) else null
			pl = RiotHome.place(nav as TownNav) if nav is TownNav else {}
		else:
			var tw := TownRiot._town(lv, "s%d" % sid)
			if tw != null and not resident(tw, int(c["who"])).is_empty():
				continue                                     # he goes about among them himself by now
			pl = RiotCrew.place(tw.rec) if tw != null else {}
		var crowd: Array = pl.get("crowd", [])
		if crowd.is_empty():
			continue
		var o: Vector2 = pl["face"]
		var at: Vector2 = crowd[mini(3, crowd.size() - 1)]
		var sits := phase(lv, c) == "sits"
		if sits:                                             # on the day, before the bench, his face to it
			var b := before_bench(lv, sid)
			if b.is_empty():
				continue
			at = b["pos"]
			o = b["face"]
		out.append(p.merged({"case": c, "sid": sid, "met": _met(lv, c), "pos": at, "yaw": atan2(o.x, o.y), "bench": sits}))
	return out


## Where the one accused stands while the bench sits: {pos, face}, a step aside from where the player stands for it; {} where there is no room.
static func before_bench(lv: Node, sid: int) -> Dictionary:
	if sid != _home(lv):
		var tw := TownRiot._town(lv, "s%d" % sid)
		if tw == null:
			return {}
		var pl := _court(tw, String(ValleyLawLife.of(lv).towns_of(lv).duty(sid, "court").get("building_id", "")))
		var out: Vector2 = pl["face"]
		for far: float in [1.6, 2.2, 2.8]:
			for lat: float in [1.4, -1.4, 2.2, -2.2, 0.0]:
				var p := (pl["at"] as Vector2) + out * far + Vector2(-out.y, out.x) * lat
				if WorksCrew._free(tw.rec, p, 0.45):
					return {"pos": p, "face": -out}
		return {"pos": pl["crowd"][0], "face": -out} if not (pl["crowd"] as Array).is_empty() else {}
	var stone: Variant = ValleyLawLife.of(lv).home_places(lv).get("court")
	var nav: Variant = (lv.get(&"ai_director") as Object).get(&"nav") if is_instance_valid(lv.get(&"ai_director")) else null
	if not stone is Vector3 or not nav is TownNav:
		return {}
	var at := Vector2((stone as Vector3).x, (stone as Vector3).z)
	for k in 8:
		var d := Vector2.from_angle(TAU * k / 8.0 + PI * 0.75)
		if (nav as TownNav).box_index_at(at + d * 1.8, 0.45) < 0:
			return {"pos": at + d * 1.8, "face": -d}
	return {}


func _draw(lv: Node) -> void:
	var body := lv.get(&"player_actor") as Node3D
	if body == null or not body.is_inside_tree():
		return
	var me := Vector2(body.global_position.x, body.global_position.z)
	var near := _folk.filter(func(f: Dictionary) -> bool: return me.distance_to(f["pos"]) < float(doc()["draw_m"]))
	var tag := str(near.map(func(f: Dictionary) -> Array: return [f["key"], f["pos"]]))
	if tag == _drawn and (near.is_empty() or is_instance_valid(_bodies)):
		return
	_drawn = tag
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	_bodies = null
	if near.is_empty():
		return
	_bodies = StandIns.make(lv, "TownTrialFolk")
	for f: Dictionary in near:
		_bodies.person(String(f["key"]), RiotHome.person(f.merged({"watch": false})), StandIns.low_ground(lv.get(&"world"), Vector3((f["pos"] as Vector2).x, 0.0, (f["pos"] as Vector2).y)), float(f["yaw"]))


# ------------------------------------------------------------------ the key: whoever stood accused

func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	if _folk.is_empty():
		return []
	var reach := float(doc()["reach_m"])
	for f: Dictionary in _folk:
		var at: Vector2 = f["pos"]
		if not bool(f["bench"]) and at.distance_to(Vector2(pos.x, pos.z)) <= reach:
			return [{"id": String(f["key"]), "pos": Vector3(at.x, pos.y, at.y), "reach": reach, "bias_deg": 0.0}]
	return []


func _one(key: String) -> Dictionary:
	for f: Dictionary in _folk:
		if String(f["key"]) == key:
			return f
	return {}


func part_prompt(_tl: Object, _lv: Node, id: String) -> String:
	return String(doc()["prompt"]).format({"who": _one(id).get("call", "")})


func part_open(tl: Object, lv: Node, id: String) -> void:
	var f := _one(id)
	if f.is_empty():
		return
	_show(tl as TownLife, lv, f["case"], String(f["name"]), TownRiot._town_name(lv, int(f["sid"])), String((doc()["met"] as Dictionary)[f["met"]]), [], [])


# ------------------------------------------------------------------ the bench

## The open case of the town where he stands, up to the end of its day ({} for none): the court of that town is there for him too (TownDuties).
static func case_here(lv: Node) -> Dictionary:
	var me := part_of(lv)
	if me == null or _ch(lv) == null:
		return {}
	var here := int(ValleyLawLife.of(lv).towns_of(lv).here().get("sid", 0))
	var c := me.of_town(lv, here if here != 0 else _home(lv))
	return c if phase(lv, c) != "" else {}


## A row on the court's card (ValleyLawLife.open_court). It waits while he has something to answer for himself.
static func court_choices(lv: Node, own_charges: bool) -> Array:
	var c := case_here(lv)
	if c.is_empty():
		return []
	var me := part_of(lv)
	return [{"id": ROW, "text": me.words(lv, c, String(doc()["row_before" if phase(lv, c) == "before" else "row_today"])), "enabled": not own_charges,
		"hint": String(doc()["row_wait" if own_charges else "row_hint"])}]


## What the row to the court says under it, in a house where a case is waiting.
static func door_hint(lv: Node) -> String:
	var c := case_here(lv)
	return part_of(lv).words(lv, c, String(doc()["door_hint"])) if not c.is_empty() else ""


static func open_bench(lv: Node) -> void:
	var me := part_of(lv)
	var c := case_here(lv)
	if me != null and not c.is_empty():
		me._page(ValleyLife.of(lv).provider("townlife") as TownLife, lv, c, "")


func _row(lv: Node, c: Dictionary, id: String, hint: String, on := true, harm := false, more := {}) -> Dictionary:
	return {"id": PREFIX + id, "text": words(lv, c, String(doc()["row_" + id]), more), "enabled": on, "hint": words(lv, c, String(doc()[hint]), more), "harm": harm}


func _page(t: TownLife, lv: Node, c: Dictionary, said: String) -> void:
	var d := doc()
	var b := book(lv)
	var his := String(b.get("id", "")) == str(int(c["id"]))
	var choices: Array = []
	var body := said
	var title := String(d["before_title"])
	match phase(lv, c):
		"before":
			var fine := fine_of(_base(lv, c))
			var can := TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) >= fine
			var pledged := his and String(b["state"]) == "against"
			if said == "":
				body = words(lv, c, String(d["before_said" if pledged else "before"]), {"fine": fine})
			choices.append(_row(lv, c, "fine", "hint_fine" if can else "short", can, false, {"fine": fine}))
			if not pledged:
				choices.append(_row(lv, c, "promise", "hint_promise", true, true))
		"sits":
			title = String(d["case_title"])
			var there := _was_there(lv, c)
			var wit := his and int(b.get("ok", 0)) == 1
			body = "%s\n\n%s" % [words(lv, c, String((d["charge"] as Dictionary)[c["how"]])), words(lv, c, String(d["wit_says" if wit else "wit_not"]))]
			choices.append(_row(lv, c, "for", "hint_for_there" if there else "hint_for_heard"))
			choices.append(_row(lv, c, "against", "hint_against_wage" if his and String(b["state"]) == "against" else "hint_against", true, true))
			choices.append(_row(lv, c, "quiet", "hint_quiet"))
		"past":
			body = String(d["swept"])
	_show(t, lv, c, title, TownRiot._town_name(lv, int(c["sid"])), body, [], choices, phase(lv, c) != "sits")


func _show(t: TownLife, lv: Node, c: Dictionary, title: String, under: String, body: String, facts: Array, choices: Array, leave := true) -> void:
	if leave:
		choices.append({"id": "leave", "text": String(doc()["leave"]), "enabled": true, "hint": ""})
	t.open_part_page(lv, {"bid": PREFIX + str(int(c["sid"])), "sid": TownLife.VALLEY_SID if int(c["sid"]) == _home(lv) else "s%d" % int(c["sid"]), "kind": "", "name": "", "keeper": ""}, PART,
		{"title": words(lv, c, title), "subtitle": under, "body": words(lv, c, body), "facts": facts, "choices": choices, "show_hints": true})


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var d := doc()
	var c := of_town(lv, int(String(biz["bid"]).trim_prefix(PREFIX)))
	var ph := phase(lv, c)
	var what := id.trim_prefix(PREFIX)
	if ph == "before" and what == "fine":
		return _pay(t, lv, c)
	if ph == "before" and what == "promise":
		var b := book(lv)
		if String(b.get("id", "")) != str(int(c["id"])):
			b.merge({"id": str(int(c["id"])), "sid": str(int(c["sid"])), "asker": "", "asker_key": ""}, true)
		b["state"] = "against"
		_into_journal(lv, c, b)
		_follow(lv)
		var text := words(lv, c, String(d["promised"]))
		_page(t, lv, c, text)
		return {"ok": true, "text": text}
	if ph == "sits" and what in ["for", "against"]:
		return _speak(t, lv, c, FOR if what == "for" else AGAINST)
	if what == "quiet":
		t.put_down()
		return {"ok": true, "text": ""}
	_page(t, lv, c, "")
	return {"ok": false, "text": ""}


func _pay(t: TownLife, lv: Node, c: Dictionary) -> Dictionary:
	var fine := fine_of(_base(lv, c))
	if TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < fine:
		_page(t, lv, c, "")
		return {"ok": false, "text": ""}
	var got := send(lv, c, 3, PAID, fine)
	if not bool(got["ok"]):
		_page(t, lv, c, "")
		return {"ok": false, "text": "", "reason": got["reason"]}
	t.pay(lv, -fine)
	TownMemory.note(lv.get(&"session"), TownLife._slot(lv), int(c["sid"]), TownMemory.ALL, "helped", words(lv, c, String(doc()["helped"])))
	_follow(lv)
	var text := words(lv, c, String(doc()["paid"]))
	_show(t, lv, c, String(doc()["before_title"]), TownRiot._town_name(lv, int(c["sid"])), text, [], [])
	return {"ok": true, "text": text, "paid": fine}


func _speak(t: TownLife, lv: Node, c: Dictionary, side: int) -> Dictionary:
	var d := doc()
	var b := book(lv)
	var his := String(b.get("id", "")) == str(int(c["id"]))
	var there := _was_there(lv, c)
	var w := weigh(_base(lv, c), String(c["how"]), his and int(b.get("ok", 0)) == 1, side, there, _cred(lv, int(c["sid"])))
	var got := send(lv, c, int(w["verdict"]), side, 0)
	if not bool(got["ok"]):
		push_warning("TownTrial: the word of the bench did not reach the Chronicle: %s" % got["reason"])
		_page(t, lv, c, "")
		return {"ok": false, "text": "", "reason": got["reason"]}
	c = got["case"]
	var body := "%s\n\n%s" % [words(lv, c, String((d["said"] as Dictionary)["%s_%s" % ["for" if side == FOR else "against", "there" if there else "heard"]])), words(lv, c, String((d["verdict"] as Dictionary)[c["end"]]))]
	if side == AGAINST and his and String(b["state"]) == "against":
		t.pay(lv, int(d["wage"]))
		body += "\n\n" + words(lv, c, String(d["wage_paid"]))
	if side == FOR:
		TownMemory.note(lv.get(&"session"), TownLife._slot(lv), int(c["sid"]), TownMemory.ALL, "helped", words(lv, c, String(d["helped"])))
	if his and not String(b["state"]) in ["taken", "against"]:
		b["state"] = "done"
	_follow(lv)
	t._pass_time(lv, 60)
	_show(t, lv, c, String(d["case_title"]), String(d["sum_title"]), body, _facts(lv, c, w["rows"]), [])
	return {"ok": true, "text": body, "sum": w["sum"], "end": c["end"]}


## What it hung on, a line each.
func _facts(lv: Node, c: Dictionary, rows_: Array) -> Array:
	var d := doc()
	var out: Array = []
	for r: Array in rows_:
		var n := int(r[1])
		match String(r[0]):
			"deed":
				out.append({"k": String((d["fact"] as Dictionary)["done"]), "v": words(lv, c, String((d["done_weighs"] as Dictionary)[c["how"]]))})
			"ruler":
				if absi(n) >= 5:
					out.append({"k": words(lv, c, String((d["fact"] as Dictionary)["ruler"])), "v": String(d["ruler_hard" if n > 0 else "ruler_mild"])})
			_:
				out.append({"k": words(lv, c, "{wit}") if String(r[0]) == "wit" else String((d["fact"] as Dictionary)["you"]), "v": words(lv, c, String(d["tilt_against" if n > 0 else "tilt_for"]), {"much": _much(n)})})
	return out


# ------------------------------------------------------------------ to the Chronicle

## The word of the bench goes into the history (OP_P_TRIAL), and the Chronicle runs on until it has it, at most an hour, as TownRiot.send: {ok, reason, case}.
func send(lv: Node, c: Dictionary, verdict: int, side: int, amount: int) -> Dictionary:
	var ch := _ch(lv)
	var me := _me(lv)
	var sid := int(c["sid"])
	if ch == null or me == 0:
		return {"ok": false, "reason": "no_slot"}
	var why := String(ch.call(&"trial_check", me, sid, verdict, side, amount))
	if why != "ok":
		return {"ok": false, "reason": why}
	var seq := int(TownRiot._row(lv).get("last_client_seq", 0)) + 1
	ch.call(&"submit_trial", me, TownLife._slot(lv), sid, verdict, side, amount, seq)
	var t0 := int(ch.call(&"get_tick"))
	for k: int in [1, 2, 5, 15, 30, 60]:
		ch.call(&"run_to_tick", t0 + k)
		if int(TownRiot._row(lv).get("last_client_seq", 0)) >= seq:
			break
	var now := of_town(lv, sid)
	return {"ok": not open(now) and mine(lv, now) != "", "reason": "" if not open(now) else "pending", "case": now}
