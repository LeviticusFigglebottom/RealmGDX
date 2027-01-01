class_name TownMatters
extends RefCounted
## Cloud MQ, "the world draws him in" (docs/cloud/mq/DRAWN_IN.md): what the town quarrels about. One matter at a time: a true
## thing with two sides (data/matters/matters.json), taken from the Chronicle's lasting states (a price, a shortage) or from
## the realm's council, heard by the way, joined or not, decided on its day, and named by both sides a week later.
##
##   advance(snap)                 once a day: a matter begins when its ground is true, ends on its day, rests after
##   side(slot, s) / work(slot, s) the player's word and his work (what the work costs is the provider's: ValleyMatters)
##   offer(list) / ev              a great event of the realm's (a host, a peace, a feast ...), once, between two people: "event"
##                                 matters; at most `events_per_week`, none in the first two days
##   seat, seat_until              who holds the guild seat on the realm's council, and until when (the matter SEAT_ID)
##   ambition(key, role, seat)     what one of the town is after, for "about yourself" (data "ambitions")
##   winner                        price matters: the town's own lean, the player's weight on it; council matters: the vote
##   price_bp(good)                what the last endings left in the town's prices, for their days (apply_market)
##
## A GameSession subsystem ("matters", LAIR, mixed): shared = the matter, the rest, what was decided; per slot nothing yet.
## A matter has two sides ("a", "b") or three ("c"): sides(id). No draw but RealmRng; the same seed and the same days give the same matters. MULTIPLAYER_READY: the words and works are kept
## by slot.

const SUB_NAME := "matters"
const SCHEMA_VERSION := 1
const DATA_PATH := "matters/matters.json"
const SIDES: Array[String] = ["a", "b"]
const SEAT_ID := "guild_seat"        # theme-lint: ok (the matter's id in the data and in saves)
const OLD_IDS := {"trades_seat": SEAT_ID}      # what a matter was called in older saves

static var _data: Dictionary = {}

var day := -1
var seed_v := 0
var cur: Dictionary = {}          # {id, began, decide, lean, talked_day, heard, said: {slot: side}, worked: {slot: side}, names: {slot: [keys]}, motion}
var rest_until := -1
var count := 0                    # matters begun so far (which talk, which matter next)
var named: Dictionary = {}         # {slot: [store event ids somebody of the town has named to him]} (ValleyNamed)
var claim_told := {}              # {slot as text: [person as text]}: who wants the realm's chair and has been named to him (ValleyMatters.claim_news)
var came := {}                    # {slot: the last day a quarrel or a runner of the town's came to him of itself} (OneVoice)
var news: Dictionary = {}         # {slot: [{kind: "asks"|"sits"|"ends"|"after"|"word", id, day, won}]}: what somebody still has to come and tell him
var past: Array = []              # newest last: {id, day, won, said, worked, told: {slot: [sides]}, text, args}
var ev: Dictionary = {}           # the great event people speak of now: {id, ref, began, heard, args, said, worked}
var ev_seen: Array = []           # refs of the events offered before (each is spoken of once)
var ev_days: Dictionary = {}      # event id -> the day it last began
var first_day := 0                # the day this town was first looked at
var ev_index := -1                # how far the Chronicle's events have been read for a caravan lost
var lost: Array = []              # the town's caravans lost in the last days: {ref, day}
var talk_day := -1                # the last day two people had anything out in his hearing: once a day, whatever it is
var seat := ""                    # who has the guild seat (a resident's key) until `seat_until`, "" when it is empty
var seat_until := -1
## Tests only: true is the town as it was, saying nothing (the planted silence of the thirty days).
static var planted_silent := false


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = raw if raw is Dictionary else {}
	return HomeCast.told_doc(DATA_PATH, _data)


static func rule(key: String) -> int:
	return int((data().get("rules", {}) as Dictionary).get(key, 0))


static func word(key: String, args: Dictionary = {}) -> String:
	return String((data().get("words", {}) as Dictionary).get(key, "")).format(args)


static func matter(id: String) -> Dictionary:
	return (data().get("matters", {}) as Dictionary).get(id, {})


## "a" and "b", and "c" where three want the same thing.
static func sides(id: String) -> Array[String]:
	var out: Array[String] = ["a", "b"]
	if matter(id).has("c"):
		out.append("c")
	return out


static func is_event(id: String) -> bool:
	return bool(matter(id).get("event", false))


## The quarrels, in order; the great events are not among them.
static func ids() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in (data().get("matters", {}) as Dictionary).keys():
		if is_event(String(k)):
			continue
		out.append(String(k))
	out.sort()
	return out


static func other(s: String) -> String:
	return "b" if s == "a" else "a"


static func register(p_session: Object) -> TownMatters:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var have: Object = gs.get_subsystem(SUB_NAME)
	if have is TownMatters:
		return have as TownMatters
	var m := TownMatters.new()
	gs.register_subsystem(SUB_NAME, m)
	return m


static func of(p_session: Object) -> TownMatters:
	return register(p_session)


# ------------------------------------------------------------------ the days

## `snap`: {seed, day, bands: {good: band}, situations: [kinds], war: the realm is at war, motions: {kind: motion_id}, closed: {motion_id: passed},
## can_table: [motion kinds the council could be given], usurper: {vid, who, first, realm, ruler} or {}, absent: [keys of residents who are away with the levy]}. Returns what happened: [{began: id} | {ended: past row}].
func advance(snap: Dictionary) -> Array:
	var out: Array = []
	var d := int(snap.get("day", -1))
	if d < 0 or planted_silent:
		return out
	seed_v = int(snap.get("seed", seed_v))
	if day < 0:
		first_day = d
		rest_until = d + rule("first_day")            # the first evening is quiet
	day = d
	if seat != "" and d >= seat_until:                # his time is up: it is empty, and may be fought over again
		seat = ""
	if not ev.is_empty() and d >= int(ev["began"]) + rule("event_days"):
		_file_event()
	if not cur.is_empty() and _void(snap):
		cur = {}                                      # whom it was about is gone: nobody argues over that any more
		rest_until = d + 1
	if not cur.is_empty():
		var won := _decided(snap)
		if won != "":
			out.append({"ended": _end(won)})
	if cur.is_empty() and d >= rest_until:
		var id := _pick(snap)
		if id != "":
			count += 1
			var lean := rule("lean")
			cur = {"id": id, "began": d, "decide": d + rule("decide_days"), "talked_day": -1, "heard": 0, "said": {}, "worked": {}, "names": {}, "motion": "",
				"args": (snap.get("usurper", {}) as Dictionary).duplicate() if (matter(id)["ground"] as Dictionary).has("usurper") else {},
				"lean": RealmRng.draw_int_range(seed_v, RealmRng.hash_string(id) & 0x7fffffff, RealmRng.STREAM_QST_TWIST, d, 0, -lean, lean)}
			out.append({"began": id})
	return out


## The matter that is on was about somebody who is no longer there.
func _void(snap: Dictionary) -> bool:
	return (matter(String(cur["id"]))["ground"] as Dictionary).has("usurper") \
		and String((snap.get("usurper", {}) as Dictionary).get("vid", "")) != String((cur.get("args", {}) as Dictionary).get("vid", ""))


## Is what the matter stands on true today?
func holds(id: String, snap: Dictionary) -> bool:
	var g: Dictionary = matter(id).get("ground", {})
	if g.has("seat"):
		return seat == "" and bool(snap.get("council", false))
	if g.has("usurper"):
		return not (snap.get("usurper", {}) as Dictionary).is_empty()
	if g.has("council"):
		var k := String(g["council"])
		return (snap.get("motions", {}) as Dictionary).has(k) or k in (snap.get("can_table", []) as Array)
	if g.has("war"):
		return bool(snap.get("war", false))
	var band := String((snap.get("bands", {}) as Dictionary).get(String(g.get("band", "")), ""))
	return band in (g.get("in", []) as Array) or (g.get("or_situation", []) as Array).any(func(k: Variant) -> bool: return k in (snap.get("situations", []) as Array))


## Is everybody the matter is about in the town? Whoever marched with the levy, or fell with it, quarrels with nobody here.
static func all_here(id: String, absent: Array) -> bool:
	return sides(id).all(func(s: String) -> bool: return not (String((matter(id)[s] as Dictionary)["key"]) in absent))


## The true matter not heard for longest; of those never heard, the draw decides.
func _pick(snap: Dictionary) -> String:
	var best := ""
	var best_v := INF
	for id: String in ids():
		if not holds(id, snap) or not all_here(id, snap.get("absent", [])):
			continue
		var last := -1
		for p: Dictionary in past:
			if String(p["id"]) == id:
				last = maxi(last, int(p["day"]))
		var v := float(last) - float(matter(id).get("pull", 0.0)) + RealmRng.draw_f01(seed_v, RealmRng.hash_string(id) & 0x7fffffff, RealmRng.STREAM_QST_DETECT, day)
		if v < best_v:
			best_v = v
			best = id
	return best


func weight(slot: int) -> int:
	return weight_for(slot, "a") - weight_for(slot, "b")


## What `slot` has put in for side `k`: his word (by his rank), his work, and what he ordered or did by his rank.
func weight_for(slot: int, k: String) -> int:
	var w: Dictionary = (data().get("rules", {}) as Dictionary).get("weight", {})
	var n := 0
	if String((cur.get("said", {}) as Dictionary).get(str(slot), "")) == k:
		n += maxi(1, int((cur.get("say", {}) as Dictionary).get(str(slot), 1)))
	if String((cur.get("worked", {}) as Dictionary).get(str(slot), "")) == k:
		n += int(w.get("work", 4))
	if String((cur.get("acted", {}) as Dictionary).get(str(slot), "")) == k:
		n += int(w.get("act", 5))
	return n


func _slots_in() -> Array[int]:
	var out: Array[int] = []
	for part: String in ["said", "worked", "acted"]:
		for s: Variant in (cur.get(part, {}) as Dictionary).keys():
			if not (int(String(s)) in out):
				out.append(int(String(s)))
	return out


## The trades' book as it stands (a matter with "voters"): {side: names}. Each of them writes down whom he holds
## with; the player's word and work bring more.
func tally() -> Dictionary:
	var out := {}
	for s: String in sides(String(cur["id"])):
		out[s] = 0
		for slot: int in _slots_in():
			out[s] = int(out[s]) + weight_for(slot, s)
	for k: Variant in (matter(String(cur["id"])).get("voters", []) as Array):
		var h := holds_with(String(k))
		out[h] = int(out[h]) + 1
	return out


## "" while undecided. A council matter waits for the vote itself; a price is settled on its day by lean and weight.
func _decided(snap: Dictionary) -> String:
	var g: Dictionary = matter(String(cur["id"])).get("ground", {})
	if g.has("council"):
		var closed: Dictionary = snap.get("closed", {})
		if closed.has(String(cur["motion"])):
			return "a" if bool(closed[String(cur["motion"])]) else "b"
		return ""
	if day < int(cur["decide"]):
		return ""
	if matter(String(cur["id"])).has("voters"):
		var b := tally()
		var top: Array[String] = []
		for s: String in b.keys():
			if top.is_empty() or int(b[s]) > int(b[top[0]]):
				top = [s]
			elif int(b[s]) == int(b[top[0]]):
				top.append(s)
		return top[RealmRng.draw_int_range(seed_v, RealmRng.hash_string(String(cur["id"])) & 0x7fffffff, RealmRng.STREAM_QST_TWIST, int(cur["began"]), 2, 0, top.size() - 1)]
	var total := int(cur["lean"])
	for s: int in _slots_in():
		total += weight(s)
	if total == 0:
		total = 1 if RealmRng.draw_chance(seed_v, RealmRng.hash_string(String(cur["id"])) & 0x7fffffff, RealmRng.STREAM_QST_TWIST, int(cur["began"]), 1, 0.5) else -1
	return "a" if total > 0 else "b"


func _end(won: String) -> Dictionary:
	var row := {"id": String(cur["id"]), "began": int(cur["began"]), "day": day, "won": won, "heard": int(cur["heard"]) + int(bool(cur.get("told", false))), "said": (cur["said"] as Dictionary).duplicate(), "worked": (cur["worked"] as Dictionary).duplicate(),
		"told": {}, "deeds": (cur.get("deeds", {}) as Dictionary).duplicate(), "args": (cur.get("args", {}) as Dictionary).duplicate(), "acted": (cur.get("acted", {}) as Dictionary).duplicate(),
		"text": String(((matter(String(cur["id"])).get("ends", {}) as Dictionary).get(won, {}) as Dictionary).get("text", "")).format(cur.get("args", {}))}
	if (matter(String(cur["id"]))["ground"] as Dictionary).has("seat"):
		seat = String((matter(String(cur["id"]))[won] as Dictionary)["key"])
		seat_until = day + rule("seat_days")
	_keep(row)
	cur = {}
	rest_until = day + rule("rest_days")
	return row


func _keep(row: Dictionary) -> void:
	past.append(row)
	if past.size() > rule("kept"):
		past = past.slice(past.size() - rule("kept"))


# ------------------------------------------------------------------ the great events

## What is true today of the realm's great events, [{id, ref, args}]: the first that nobody has spoken of yet begins, within
## the bounds (events_per_week, event_gap_days, a matter's own gap_days, nothing in the first event_first_day days).
func offer(events: Array) -> String:
	if planted_silent or day < 0 or not ev.is_empty() or day < first_day + rule("event_first_day"):
		return ""
	var week := 0
	for d: Variant in ev_days.values():
		if day - int(d) < rule("event_gap_days"):
			return ""
		week += int(day - int(d) < 7)
	if week >= rule("events_per_week"):
		return ""
	for e: Dictionary in events:
		var id := String(e["id"])
		if String(e["ref"]) in ev_seen or not is_event(id) or day - int(ev_days.get(id, -999)) < int(matter(id).get("gap_days", 0)):
			continue
		ev = {"id": id, "ref": String(e["ref"]), "began": day, "heard": 0, "args": (e.get("args", {}) as Dictionary).duplicate(), "said": {}, "worked": {}}
		ev_seen.append(String(e["ref"]))
		if ev_seen.size() > 24:
			ev_seen = ev_seen.slice(ev_seen.size() - 24)
		ev_days[id] = day
		return id
	return ""


## It is spoken of no more; if he took a side in it, the one he sided with has a word for him a week later.
func _file_event() -> void:
	if not (ev["said"] as Dictionary).is_empty() or not (ev["worked"] as Dictionary).is_empty():
		_keep({"id": String(ev["id"]), "day": int(ev["began"]), "won": "", "heard": int(ev["heard"]), "said": (ev["said"] as Dictionary).duplicate(),
			"task": {}, "worked": (ev["worked"] as Dictionary).duplicate(), "told": {}, "text": "", "args": (ev["args"] as Dictionary).duplicate()})
	ev = {}


## A word with one of the two in a great event; once.
func side_event(slot: int, s: String) -> bool:
	if ev.is_empty() or not (s in SIDES) or (ev["said"] as Dictionary).has(str(slot)):
		return false
	ev["said"][str(slot)] = s
	return true


# ------------------------------------------------------------------ the player

## What his rank let him do for side `s` (a decree, a vote, a shift, a letter to a plotter): once a matter.
func acted(slot: int, s: String) -> bool:
	if cur.is_empty() or (cur.get("acted", {}) as Dictionary).has(str(slot)):
		return false
	if not cur.has("acted"):
		cur["acted"] = {}
	cur["acted"][str(slot)] = s
	return true


## A word for side `s`: once a matter; `strength` by his rank (0 nobody, 1 known, 2 rank).
func side(slot: int, s: String, strength := 0) -> Dictionary:
	if cur.is_empty() or not (s in sides(String(cur["id"]))):
		return {"ok": false, "why": "none"}
	if (cur["said"] as Dictionary).has(str(slot)):
		return {"ok": false, "why": "said"}
	cur["said"][str(slot)] = s
	var ws: Array = ((data().get("rules", {}) as Dictionary).get("weight", {}) as Dictionary).get("word", [1])
	if not cur.has("say"):
		cur["say"] = {}
	cur["say"][str(slot)] = int(ws[clampi(strength, 0, ws.size() - 1)])
	return {"ok": true, "side": s}


## Why he cannot work for `s` now, "" when he can: he works for one side, once.
func work_why(slot: int, s: String) -> String:
	if cur.is_empty() or not (s in sides(String(cur["id"]))):
		return "none"
	var w := String((cur["worked"] as Dictionary).get(str(slot), ""))
	if w != "":
		return "done" if w == s else "other"
	var on := String((cur.get("task", {}) as Dictionary).get(str(slot), ""))
	return "other" if on != "" and on != s else ""


## A task that takes longer than the talk (a paper for names) is his from now on, and the other's is shut.
func take_task(slot: int, s: String) -> bool:
	if work_why(slot, s) != "":
		return false
	if not cur.has("task"):
		cur["task"] = {}
	cur["task"][str(slot)] = s
	return true


func task_of(slot: int) -> String:
	return String((cur.get("task", {}) as Dictionary).get(str(slot), "")) if not cur.is_empty() else ""


func work(slot: int, s: String) -> Dictionary:
	var why := work_why(slot, s)
	if why != "":
		return {"ok": false, "why": why}
	cur["worked"][str(slot)] = s
	return {"ok": true, "side": s}


## The event his work for a side left in the town's store: the cause of what comes of it.
func note_deed(slot: int, event: int) -> void:
	if not cur.is_empty() and event != 0:
		if not cur.has("deeds"):
			cur["deeds"] = {}
		cur["deeds"][str(slot)] = event


## A name on the paper he carries. Returns {ok, n, need, full}.
func add_name(slot: int, key: String) -> Dictionary:
	var s := task_of(slot)
	if s == "" or (cur["worked"] as Dictionary).has(str(slot)):
		return {"ok": false}
	var need := int(((matter(String(cur["id"]))["work"] as Dictionary)[s] as Dictionary).get("need", 3))
	if not (cur["names"] as Dictionary).has(str(slot)):
		cur["names"][str(slot)] = []
	var ns: Array = cur["names"][str(slot)]
	if key in ns or key in asked(slot):
		return {"ok": false}
	ns.append(key)
	var full := ns.size() >= need
	if full:
		work(slot, s)
	return {"ok": true, "n": ns.size(), "need": need, "full": full}


## Whom he has asked for a name (they answered no).
func asked(slot: int) -> Array:
	return (cur.get("refused", {}) as Dictionary).get(str(slot), [])


func refuse_name(slot: int, key: String) -> void:
	if not cur.has("refused"):
		cur["refused"] = {}
	if not (cur["refused"] as Dictionary).has(str(slot)):
		cur["refused"][str(slot)] = []
	(cur["refused"][str(slot)] as Array).append(key)


func names_on(slot: int) -> Array:
	return (cur.get("names", {}) as Dictionary).get(str(slot), []) if not cur.is_empty() else []


## Would resident `key` sign for `s`? The sides' own people never; the rest hold with one of them, the same all the matter long.
func would_sign(key: String, s: String) -> bool:
	return not cur.is_empty() and side_of(String(cur["id"]), key) == "" and holds_with(key) == s


## The side `key` himself is in matter `id`, "" when he is none of them.
static func side_of(id: String, key: String) -> String:
	for s: String in sides(id):
		if String((matter(id).get(s, {}) as Dictionary).get("key", "")) == key:
			return s
	return ""


## Whom resident `key` holds with in the matter that is on (the sides' own people with themselves).
func holds_with(key: String) -> String:
	var id := String(cur["id"])
	var own := side_of(id, key)
	if own != "":
		return own
	if sides(id).size() == 3:
		return sides(id)[RealmRng.draw_int_range(seed_v, RealmRng.hash_string(key) & 0x7fffffff, RealmRng.STREAM_QST_COMPLICATION, int(cur["began"]), 1, 0, 2)]
	return "a" if RealmRng.draw_chance(seed_v, RealmRng.hash_string(key) & 0x7fffffff, RealmRng.STREAM_QST_COMPLICATION, int(cur["began"]), 0, 0.5) else "b"


# ------------------------------------------------------------------ word brought to him

func add_news(slot: int, kind: String, id: String, won := "") -> void:
	if not news.has(str(slot)):
		news[str(slot)] = []
	(news[str(slot)] as Array).append({"kind": kind, "id": id, "day": day, "won": won})


## The oldest word nobody has brought `slot` yet, {} when none; what is past its days (a sitting: its day) is let go.
func next_news(slot: int) -> Dictionary:
	var ns: Array = news.get(str(slot), [])
	while not ns.is_empty():
		var n: Dictionary = ns[0]
		var gone := String(n["kind"]) in ["sits", "asks"] and String(cur.get("id", "")) != String(n["id"])
		gone = gone or (String(n["kind"]) == "asks" and (involved(slot) or int(cur.get("heard", 0)) > 0))       # he has heard them out by himself
		if not gone and day <= int(n["day"]) + (0 if String(n["kind"]) == "sits" else rule("news_days")):
			return n
		ns.pop_front()
	return {}


## A week after an ending: whoever put himself in is sought out, once, by the one he stood by.
func call_after() -> void:
	for p: Dictionary in past:
		if day < int(p["day"]) + rule("after_days") or day > int(p["day"]) + rule("after_days") * 4:
			continue
		for k: Variant in (p["said"] as Dictionary).keys() + (p["worked"] as Dictionary).keys() + (p.get("acted", {}) as Dictionary).keys():
			if not (String(k) in (p.get("sought", []) as Array)):
				p["sought"] = (p.get("sought", []) as Array) + [String(k)]
				add_news(int(String(k)), "after", String(p["id"]), String(p["won"]))


## Who seeks him out with word `n` of kind "after": his side's own, "" when that one has had his say already.
func seeker(slot: int, n: Dictionary) -> String:
	for p: Dictionary in past:
		if String(p["id"]) == String(n["id"]) and str(slot) in (p.get("sought", []) as Array):
			var s := stood(p, slot)
			if s == "":
				return ""
			var key := String((matter(String(p["id"]))[s] as Dictionary)["key"])
			return key if String(after_line(slot, key).get("id", "")) == String(n["id"]) else ""
	return ""


## A word that is nobody's quarrel (the carters' cart): the same runner brings it.
func add_word(slot: int, title: String, text: String) -> void:
	if not news.has(str(slot)):
		news[str(slot)] = []
	(news[str(slot)] as Array).append({"kind": "word", "id": "", "day": maxi(day, 0), "won": "", "title": title, "text": text})


func came_day(slot: int) -> int:
	return int(came.get(str(slot), -1))


func news_told(slot: int) -> void:
	(news.get(str(slot), []) as Array).pop_front()


## Did `slot` put himself into the matter that is on (a word, a work, a paper)?
func involved(slot: int) -> bool:
	return not cur.is_empty() and ((cur["said"] as Dictionary).has(str(slot)) or (cur["worked"] as Dictionary).has(str(slot)) or (cur.get("acted", {}) as Dictionary).has(str(slot)) or task_of(slot) != "")


## The side `slot` stood by in a row of `past`: his work before his rank's act before his word; "" when he kept out of it.
static func stood(row: Dictionary, slot: int) -> String:
	for part: String in ["worked", "acted", "said"]:
		if (row.get(part, {}) as Dictionary).has(str(slot)):
			return String((row[part] as Dictionary)[str(slot)])
	return ""


# ------------------------------------------------------------------ afterwards

## What resident `key` has to say of a matter that ended a week ago or more, once a slot: {text, id, side} or {}.
func after_line(slot: int, key: String) -> Dictionary:
	for i in range(past.size() - 1, -1, -1):
		var p: Dictionary = past[i]
		if day < int(p["day"]) + rule("after_days") or day > int(p["day"]) + rule("after_days") * 4:
			continue
		var m := matter(String(p["id"]))
		for s: String in sides(String(p["id"])):
			if m.is_empty() or String((m[s] as Dictionary)["key"]) != key or s in ((p["told"] as Dictionary).get(str(slot), []) as Array):
				continue
			var his := stood(p, slot)
			var won := String(p["won"])
			if won == "":                            # a great event: nobody won it, only the one he sided with speaks of it
				if his != s:
					continue
				return {"text": String((m["after"] as Dictionary)[s]).format(p.get("args", {})), "id": String(p["id"]), "side": s, "row": i, "yours": true}
			var lines: Dictionary = (m["after"] as Dictionary)[won]
			var three := sides(String(p["id"])).size() == 3
			var text := String(lines[s])
			if his == won and (three or String((p["worked"] as Dictionary).get(str(slot), "")) == won):
				text = String(lines[s + "_you"])             # of two, these name what he did, so only for him who did it
			elif his == s and lines.has(s + "_with"):        # he stood by the one who lost it
				text = String(lines[s + "_with"])
			elif his != "" and not three:
				text += " " + word("after_word_for" if his == s else "after_word_against")
			return {"text": text.format(p.get("args", {})), "id": String(p["id"]), "side": s, "row": i, "yours": his == won or (his == s and lines.has(s + "_with"))}
	return {}


func told(slot: int, row: int, s: String) -> void:
	if row < 0 or row >= past.size():
		return
	var t: Dictionary = (past[row] as Dictionary)["told"]
	if not t.has(str(slot)):
		t[str(slot)] = []
	(t[str(slot)] as Array).append(s)


## What the endings of the last `effect_days` left in the price of `good`, falling to nothing over them.
func price_bp(good: String) -> int:
	var out := 0
	var days := rule("effect_days")
	for p: Dictionary in past:
		var age := day - int(p["day"])
		if age < 0 or age >= days:
			continue
		var e: Dictionary = ((matter(String(p["id"])).get("ends", {}) as Dictionary).get(String(p["won"]), {}) as Dictionary).get("price", {})
		out += int(e.get(good, 0)) * (days - age) / days
	return clampi(out, -2500, 2500)


static func apply_market(p_session: Object) -> void:
	var t := of(p_session)
	var surf: Variant = p_session.get(&"surfaces") if p_session != null else null
	if t == null or t.past.is_empty() or not (surf is ValleySurfaces):
		return
	var m: Dictionary = (surf as ValleySurfaces).market.price_mult_bp
	for g: Variant in m.keys():
		var bp := t.price_bp(String(g))
		if bp != 0:
			m[g] = clampi(int(m[g]) * (ValleySurfaces.BP + bp) / ValleySurfaces.BP, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)


## What a person of the town is after, in "about yourself" (DialogueContext): the seat for its rivals, else a want of their own.
## `hope`: what people of this world wish for (TownWorld.hope), for whoever has no wish of their own written down.
static func ambition(key: String, role: String, p_seat := "", hope := "") -> String:
	var a: Dictionary = data().get("ambitions", {})
	if side_of(SEAT_ID, key) != "":
		return String(a.get("holder" if p_seat == key else "rivals", ""))
	if hope != "" and not a.has(key):
		return hope if hope != String(a.get("rivals", "")) else String(a.get("else", ""))      # the seat is its rivals' wish alone
	return String(a.get(key, (a.get("by_role", {}) as Dictionary).get(role, a.get("else", ""))))


## The data's faults, [] when sound: every matter two sides, work and endings for both, lines short enough to be captions.
static func validate(d: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	for id: Variant in (d.get("matters", {}) as Dictionary).keys():
		var m: Dictionary = (d["matters"] as Dictionary)[id]
		if (m.get("ground", {}) as Dictionary).is_empty():
			errs.append("%s: no ground" % id)
		if (m.get("talk", []) as Array).is_empty():
			errs.append("%s: nobody speaks" % id)
		var event := bool(m.get("event", false))
		var ss: Array[String] = ["a", "b"]
		if m.has("c"):
			ss.append("c")
		for s: String in ss:
			var p: Dictionary = m.get(s, {})
			if String(p.get("key", "")) == "" or String(p.get("name", "")) == "":
				errs.append("%s: side %s is nobody" % [id, s])
			if event:
				if int(m.get("gap_days", 0)) < 7:
					errs.append("%s: an event may come twice in a week" % id)
				if String((m.get("after", {}) as Dictionary).get(s, "")) == "":
					errs.append("%s: %s has no word for him afterwards" % [id, s])
				continue
			for part: String in ["work", "ends"]:
				if ((m.get(part, {}) as Dictionary).get(s, {}) as Dictionary).is_empty():
					errs.append("%s: no %s for side %s" % [id, part, s])
			var ks: Array[String] = []
			for x: String in ss:
				ks.append_array([x, x + "_you"])
				if ss.size() == 3 and x != s:
					ks.append(x + "_with")
			for k: String in ks:
				if String(((m.get("after", {}) as Dictionary).get(s, {}) as Dictionary).get(k, "")) == "":
					errs.append("%s: nobody speaks of it after %s won (%s)" % [id, s, k])
		for t: Variant in (m.get("talk", []) as Array) + ([m["hearing"]] if m.has("hearing") else []):
			for l: Array in t:
				var who := String((m.get(String(l[0]), {}) as Dictionary).get("name", ""))
				if who == "" or ("%s: %s" % [who, l[1]]).length() > 48:
					errs.append("%s: a line too long to be heard: %s" % [id, l[1]])
	return errs


# ------------------------------------------------------------------ save (LAIR, mixed; docs/SAVES.md)

func save_chunk_tag() -> String:
	return "LAIR"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(_slot: int) -> void:
	pass


func save_shared_dict() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "ev": ev.duplicate(true), "ev_seen": ev_seen.duplicate(), "ev_days": ev_days.duplicate(), "talk_day": talk_day, "first_day": first_day, "ev_index": ev_index, "lost": lost.duplicate(true), "seat": seat, "seat_until": seat_until, "named": _as_text(named), "came": came.duplicate(), "claim_told": claim_told.duplicate(true),
		"day": day, "seed": str(seed_v), "cur": cur.duplicate(true), "rest_until": rest_until, "count": count, "past": past.duplicate(true), "news": news.duplicate(true)}


func load_shared_dict(d_in: Variant) -> Dictionary:
	if not (d_in is Dictionary) or int((d_in as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR.matters: bad schema"}
	var d := _ints(d_in) as Dictionary
	_rename(d)
	var c: Dictionary = d.get("cur", {}) if d.get("cur") is Dictionary else {}
	if not c.is_empty() and matter(String(c.get("id", ""))).is_empty():
		c = {}                              # a matter this version no longer has: the town goes on to the next
	ev = d.get("ev", {}) if d.get("ev") is Dictionary else {}
	if not ev.is_empty() and not is_event(String(ev.get("id", ""))):
		ev = {}
	ev_seen = d.get("ev_seen", []) if d.get("ev_seen") is Array else []
	ev_days = d.get("ev_days", {}) if d.get("ev_days") is Dictionary else {}
	claim_told = {}
	var told: Variant = (d_in as Dictionary).get("claim_told")      # (as they were written: person numbers are text)
	for k: Variant in told if told is Dictionary else {}:
		claim_told[str(k)] = (told[k] as Array).map(func(p: Variant) -> String: return str(p)) if told[k] is Array else []
	talk_day = int(d.get("talk_day", -1))
	first_day = int(d.get("first_day", 0))
	ev_index = int(d.get("ev_index", -1))
	lost = d.get("lost", []) if d.get("lost") is Array else []
	seat_until = int(d.get("seat_until", -1))
	if d.get("seat") is Dictionary:                    # an older save: {key, since, until}
		seat = String((d["seat"] as Dictionary).get("key", ""))
		seat_until = int((d["seat"] as Dictionary).get("until", -1))
	else:
		seat = String(d.get("seat", ""))
	named = {}
	for k: Variant in (d_in as Dictionary).get("named", {}):
		named[String(k)] = ((d_in as Dictionary)["named"][k] as Array).map(func(x: Variant) -> int: return String(x).to_int())
	came = {}
	for k: Variant in (d.get("came", {}) as Dictionary if d.get("came") is Dictionary else {}).keys():
		came[String(k)] = int(d["came"][k])
	day = int(d.get("day", -1))
	seed_v = String(d.get("seed", "0")).to_int()
	cur = c
	rest_until = int(d.get("rest_until", -1))
	count = int(d.get("count", 0))
	past = (d.get("past", []) as Array).filter(func(p: Variant) -> bool: return p is Dictionary and not matter(String((p as Dictionary).get("id", ""))).is_empty())
	news = {}
	for k: Variant in (d.get("news", {}) as Dictionary if d.get("news") is Dictionary else {}).keys():
		news[String(k)] = ((d["news"] as Dictionary)[k] as Array).filter(func(n: Variant) -> bool: return n is Dictionary and (String((n as Dictionary).get("kind", "")) == "word" or not matter(String((n as Dictionary).get("id", ""))).is_empty()))
	return {"ok": true, "error": ""}


## The rows of an older save under the names of today (OLD_IDS).
static func _rename(d: Dictionary) -> void:
	var rows: Array = [d.get("cur")]
	if d.get("past") is Array:
		rows.append_array(d["past"])
	if d.get("news") is Dictionary:
		for ns: Variant in (d["news"] as Dictionary).values():
			if ns is Array:
				rows.append_array(ns)
	for r: Variant in rows:
		if r is Dictionary and OLD_IDS.has(String((r as Dictionary).get("id", ""))):
			(r as Dictionary)["id"] = OLD_IDS[String((r as Dictionary)["id"])]


## Ids are wider than JSON's numbers: they go as text.
static func _as_text(ids_of: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in ids_of:
		out[k] = (ids_of[k] as Array).map(func(x: Variant) -> String: return str(int(x)))
	return out


## JSON gives whole numbers back as floats.
static func _ints(v: Variant) -> Variant:
	if v is float and float(v) == floorf(float(v)):
		return int(v)
	if v is Dictionary:
		var out := {}
		for k: Variant in (v as Dictionary).keys():
			out[k] = _ints((v as Dictionary)[k])
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _ints(x))
	return v


func to_dict(_slot: int = -1) -> Dictionary:
	return {}


func from_dict(_slot: Variant, _d: Variant = null) -> Dictionary:
	return {"ok": true, "error": ""}
