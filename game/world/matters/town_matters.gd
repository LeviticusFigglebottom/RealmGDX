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
	var zzt := Time.get_ticks_usec()
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = raw if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd data:55")
	return _data


static func rule(key: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int((data().get("rules", {}) as Dictionary).get(key, 0))


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String((data().get("words", {}) as Dictionary).get(key, "")).format(args)


static func matter(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (data().get("matters", {}) as Dictionary).get(id, {})


## "a" and "b", and "c" where three want the same thing.
static func sides(id: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = ["a", "b"]
	zzt = LoadTrace.zz(zzt, "town_matters.gd sides:73")
	if matter(id).has("c"):
		out.append("c")
	zzt = LoadTrace.zz(zzt, "town_matters.gd sides:75")
	return out


static func is_event(id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool(matter(id).get("event", false))


## The quarrels, in order; the great events are not among them.
static func ids() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "town_matters.gd ids:85")
	for k: Variant in (data().get("matters", {}) as Dictionary).keys():
		if is_event(String(k)):
			continue
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "town_matters.gd ids:89")
	out.sort()
	zzt = LoadTrace.zz(zzt, "town_matters.gd ids:90")
	return out


static func other(s: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "b" if s == "a" else "a"


static func register(p_session: Object) -> TownMatters:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "town_matters.gd register:99")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "town_matters.gd register:101")
	var have: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "town_matters.gd register:102")
	if have is TownMatters:
		return have as TownMatters
	zzt = LoadTrace.zz(zzt, "town_matters.gd register:104")
	var m := TownMatters.new()
	zzt = LoadTrace.zz(zzt, "town_matters.gd register:105")
	gs.register_subsystem(SUB_NAME, m)
	zzt = LoadTrace.zz(zzt, "town_matters.gd register:106")
	return m


static func of(p_session: Object) -> TownMatters:
	var zzt := Time.get_ticks_usec()
	return register(p_session)


# ------------------------------------------------------------------ the days

## `snap`: {seed, day, bands: {good: band}, situations: [kinds], war: the realm is at war, motions: {kind: motion_id}, closed: {motion_id: passed},
## can_table: [motion kinds the council could be given], usurper: {vid, who, first, realm, ruler} or {}, absent: [keys of residents who are away with the levy]}. Returns what happened: [{began: id} | {ended: past row}].
func advance(snap: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:119")
	var d := int(snap.get("day", -1))
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:120")
	if d < 0 or planted_silent:
		return out
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:122")
	seed_v = int(snap.get("seed", seed_v))
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:123")
	if day < 0:
		first_day = d
		rest_until = d + rule("first_day")            # the first evening is quiet
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:126")
	day = d
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:127")
	if seat != "" and d >= seat_until:                # his time is up: it is empty, and may be fought over again
		seat = ""
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:129")
	if not ev.is_empty() and d >= int(ev["began"]) + rule("event_days"):
		_file_event()
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:131")
	if not cur.is_empty() and _void(snap):
		cur = {}                                      # whom it was about is gone: nobody argues over that any more
		rest_until = d + 1
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:134")
	if not cur.is_empty():
		var won := _decided(snap)
		if won != "":
			out.append({"ended": _end(won)})
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:138")
	if cur.is_empty() and d >= rest_until:
		var id := _pick(snap)
		if id != "":
			count += 1
			var lean := rule("lean")
			cur = {"id": id, "began": d, "decide": d + rule("decide_days"), "talked_day": -1, "heard": 0, "said": {}, "worked": {}, "names": {}, "motion": "",
				"args": (snap.get("usurper", {}) as Dictionary).duplicate() if (matter(id)["ground"] as Dictionary).has("usurper") else {},
				"lean": RealmRng.draw_int_range(seed_v, RealmRng.hash_string(id) & 0x7fffffff, RealmRng.STREAM_QST_TWIST, d, 0, -lean, lean)}
			out.append({"began": id})
	zzt = LoadTrace.zz(zzt, "town_matters.gd advance:147")
	return out


## The matter that is on was about somebody who is no longer there.
func _void(snap: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return (matter(String(cur["id"]))["ground"] as Dictionary).has("usurper") \
		and String((snap.get("usurper", {}) as Dictionary).get("vid", "")) != String((cur.get("args", {}) as Dictionary).get("vid", ""))


## Is what the matter stands on true today?
func holds(id: String, snap: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = matter(id).get("ground", {})
	zzt = LoadTrace.zz(zzt, "town_matters.gd holds:159")
	if g.has("seat"):
		return seat == "" and bool(snap.get("council", false))
	zzt = LoadTrace.zz(zzt, "town_matters.gd holds:161")
	if g.has("usurper"):
		return not (snap.get("usurper", {}) as Dictionary).is_empty()
	zzt = LoadTrace.zz(zzt, "town_matters.gd holds:163")
	if g.has("council"):
		var k := String(g["council"])
		return (snap.get("motions", {}) as Dictionary).has(k) or k in (snap.get("can_table", []) as Array)
	zzt = LoadTrace.zz(zzt, "town_matters.gd holds:166")
	if g.has("war"):
		return bool(snap.get("war", false))
	zzt = LoadTrace.zz(zzt, "town_matters.gd holds:168")
	var band := String((snap.get("bands", {}) as Dictionary).get(String(g.get("band", "")), ""))
	zzt = LoadTrace.zz(zzt, "town_matters.gd holds:169")
	return band in (g.get("in", []) as Array) or (g.get("or_situation", []) as Array).any(func(k: Variant) -> bool: return k in (snap.get("situations", []) as Array))


## Is everybody the matter is about in the town? Whoever marched with the levy, or fell with it, quarrels with nobody here.
static func all_here(id: String, absent: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	return sides(id).all(func(s: String) -> bool: return not (String((matter(id)[s] as Dictionary)["key"]) in absent))


## The true matter not heard for longest; of those never heard, the draw decides.
func _pick(snap: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var best := ""
	zzt = LoadTrace.zz(zzt, "town_matters.gd _pick:180")
	var best_v := INF
	zzt = LoadTrace.zz(zzt, "town_matters.gd _pick:181")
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
	zzt = LoadTrace.zz(zzt, "town_matters.gd _pick:192")
	return best


func weight(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return weight_for(slot, "a") - weight_for(slot, "b")


## What `slot` has put in for side `k`: his word (by his rank), his work, and what he ordered or did by his rank.
func weight_for(slot: int, k: String) -> int:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = (data().get("rules", {}) as Dictionary).get("weight", {})
	zzt = LoadTrace.zz(zzt, "town_matters.gd weight_for:202")
	var n := 0
	zzt = LoadTrace.zz(zzt, "town_matters.gd weight_for:203")
	if String((cur.get("said", {}) as Dictionary).get(str(slot), "")) == k:
		n += maxi(1, int((cur.get("say", {}) as Dictionary).get(str(slot), 1)))
	zzt = LoadTrace.zz(zzt, "town_matters.gd weight_for:205")
	if String((cur.get("worked", {}) as Dictionary).get(str(slot), "")) == k:
		n += int(w.get("work", 4))
	zzt = LoadTrace.zz(zzt, "town_matters.gd weight_for:207")
	if String((cur.get("acted", {}) as Dictionary).get(str(slot), "")) == k:
		n += int(w.get("act", 5))
	zzt = LoadTrace.zz(zzt, "town_matters.gd weight_for:209")
	return n


func _slots_in() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "town_matters.gd _slots_in:214")
	for part: String in ["said", "worked", "acted"]:
		for s: Variant in (cur.get(part, {}) as Dictionary).keys():
			if not (int(String(s)) in out):
				out.append(int(String(s)))
	zzt = LoadTrace.zz(zzt, "town_matters.gd _slots_in:218")
	return out


## The trades' book as it stands (a matter with "voters"): {side: names}. Each of them writes down whom he holds
## with; the player's word and work bring more.
func tally() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd tally:225")
	for s: String in sides(String(cur["id"])):
		out[s] = 0
		for slot: int in _slots_in():
			out[s] = int(out[s]) + weight_for(slot, s)
	zzt = LoadTrace.zz(zzt, "town_matters.gd tally:229")
	for k: Variant in (matter(String(cur["id"])).get("voters", []) as Array):
		var h := holds_with(String(k))
		out[h] = int(out[h]) + 1
	zzt = LoadTrace.zz(zzt, "town_matters.gd tally:232")
	return out


## "" while undecided. A council matter waits for the vote itself; a price is settled on its day by lean and weight.
func _decided(snap: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = matter(String(cur["id"])).get("ground", {})
	zzt = LoadTrace.zz(zzt, "town_matters.gd _decided:238")
	if g.has("council"):
		var closed: Dictionary = snap.get("closed", {})
		if closed.has(String(cur["motion"])):
			return "a" if bool(closed[String(cur["motion"])]) else "b"
		return ""
	zzt = LoadTrace.zz(zzt, "town_matters.gd _decided:243")
	if day < int(cur["decide"]):
		return ""
	zzt = LoadTrace.zz(zzt, "town_matters.gd _decided:245")
	if matter(String(cur["id"])).has("voters"):
		var b := tally()
		var top: Array[String] = []
		for s: String in b.keys():
			if top.is_empty() or int(b[s]) > int(b[top[0]]):
				top = [s]
			elif int(b[s]) == int(b[top[0]]):
				top.append(s)
		return top[RealmRng.draw_int_range(seed_v, RealmRng.hash_string(String(cur["id"])) & 0x7fffffff, RealmRng.STREAM_QST_TWIST, int(cur["began"]), 2, 0, top.size() - 1)]
	zzt = LoadTrace.zz(zzt, "town_matters.gd _decided:254")
	var total := int(cur["lean"])
	zzt = LoadTrace.zz(zzt, "town_matters.gd _decided:255")
	for s: int in _slots_in():
		total += weight(s)
	zzt = LoadTrace.zz(zzt, "town_matters.gd _decided:257")
	if total == 0:
		total = 1 if RealmRng.draw_chance(seed_v, RealmRng.hash_string(String(cur["id"])) & 0x7fffffff, RealmRng.STREAM_QST_TWIST, int(cur["began"]), 1, 0.5) else -1
	zzt = LoadTrace.zz(zzt, "town_matters.gd _decided:259")
	return "a" if total > 0 else "b"


func _end(won: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var row := {"id": String(cur["id"]), "began": int(cur["began"]), "day": day, "won": won, "heard": int(cur["heard"]) + int(bool(cur.get("told", false))), "said": (cur["said"] as Dictionary).duplicate(), "worked": (cur["worked"] as Dictionary).duplicate(),
		"told": {}, "deeds": (cur.get("deeds", {}) as Dictionary).duplicate(), "args": (cur.get("args", {}) as Dictionary).duplicate(), "acted": (cur.get("acted", {}) as Dictionary).duplicate(),
		"text": String(((matter(String(cur["id"])).get("ends", {}) as Dictionary).get(won, {}) as Dictionary).get("text", "")).format(cur.get("args", {}))}
	zzt = LoadTrace.zz(zzt, "town_matters.gd _end:266")
	if (matter(String(cur["id"]))["ground"] as Dictionary).has("seat"):
		seat = String((matter(String(cur["id"]))[won] as Dictionary)["key"])
		seat_until = day + rule("seat_days")
	zzt = LoadTrace.zz(zzt, "town_matters.gd _end:269")
	_keep(row)
	zzt = LoadTrace.zz(zzt, "town_matters.gd _end:270")
	cur = {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd _end:271")
	rest_until = day + rule("rest_days")
	zzt = LoadTrace.zz(zzt, "town_matters.gd _end:272")
	return row


func _keep(row: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	past.append(row)
	zzt = LoadTrace.zz(zzt, "town_matters.gd _keep:277")
	if past.size() > rule("kept"):
		past = past.slice(past.size() - rule("kept"))


# ------------------------------------------------------------------ the great events

## What is true today of the realm's great events, [{id, ref, args}]: the first that nobody has spoken of yet begins, within
## the bounds (events_per_week, event_gap_days, a matter's own gap_days, nothing in the first event_first_day days).
func offer(events: Array) -> String:
	var zzt := Time.get_ticks_usec()
	if planted_silent or day < 0 or not ev.is_empty() or day < first_day + rule("event_first_day"):
		return ""
	zzt = LoadTrace.zz(zzt, "town_matters.gd offer:288")
	var week := 0
	zzt = LoadTrace.zz(zzt, "town_matters.gd offer:289")
	for d: Variant in ev_days.values():
		if day - int(d) < rule("event_gap_days"):
			return ""
		week += int(day - int(d) < 7)
	zzt = LoadTrace.zz(zzt, "town_matters.gd offer:293")
	if week >= rule("events_per_week"):
		return ""
	zzt = LoadTrace.zz(zzt, "town_matters.gd offer:295")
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
	zzt = LoadTrace.zz(zzt, "town_matters.gd offer:305")
	return ""


## It is spoken of no more; if he took a side in it, the one he sided with has a word for him a week later.
func _file_event() -> void:
	var zzt := Time.get_ticks_usec()
	if not (ev["said"] as Dictionary).is_empty() or not (ev["worked"] as Dictionary).is_empty():
		_keep({"id": String(ev["id"]), "day": int(ev["began"]), "won": "", "heard": int(ev["heard"]), "said": (ev["said"] as Dictionary).duplicate(),
			"task": {}, "worked": (ev["worked"] as Dictionary).duplicate(), "told": {}, "text": "", "args": (ev["args"] as Dictionary).duplicate()})
	zzt = LoadTrace.zz(zzt, "town_matters.gd _file_event:313")
	ev = {}


## A word with one of the two in a great event; once.
func side_event(slot: int, s: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if ev.is_empty() or not (s in SIDES) or (ev["said"] as Dictionary).has(str(slot)):
		return false
	zzt = LoadTrace.zz(zzt, "town_matters.gd side_event:320")
	ev["said"][str(slot)] = s
	zzt = LoadTrace.zz(zzt, "town_matters.gd side_event:321")
	return true


# ------------------------------------------------------------------ the player

## What his rank let him do for side `s` (a decree, a vote, a shift, a letter to a plotter): once a matter.
func acted(slot: int, s: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if cur.is_empty() or (cur.get("acted", {}) as Dictionary).has(str(slot)):
		return false
	zzt = LoadTrace.zz(zzt, "town_matters.gd acted:330")
	if not cur.has("acted"):
		cur["acted"] = {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd acted:332")
	cur["acted"][str(slot)] = s
	zzt = LoadTrace.zz(zzt, "town_matters.gd acted:333")
	return true


## A word for side `s`: once a matter; `strength` by his rank (0 nobody, 1 known, 2 rank).
func side(slot: int, s: String, strength := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if cur.is_empty() or not (s in sides(String(cur["id"]))):
		return {"ok": false, "why": "none"}
	zzt = LoadTrace.zz(zzt, "town_matters.gd side:340")
	if (cur["said"] as Dictionary).has(str(slot)):
		return {"ok": false, "why": "said"}
	zzt = LoadTrace.zz(zzt, "town_matters.gd side:342")
	cur["said"][str(slot)] = s
	zzt = LoadTrace.zz(zzt, "town_matters.gd side:343")
	var ws: Array = ((data().get("rules", {}) as Dictionary).get("weight", {}) as Dictionary).get("word", [1])
	zzt = LoadTrace.zz(zzt, "town_matters.gd side:344")
	if not cur.has("say"):
		cur["say"] = {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd side:346")
	cur["say"][str(slot)] = int(ws[clampi(strength, 0, ws.size() - 1)])
	zzt = LoadTrace.zz(zzt, "town_matters.gd side:347")
	return {"ok": true, "side": s}


## Why he cannot work for `s` now, "" when he can: he works for one side, once.
func work_why(slot: int, s: String) -> String:
	var zzt := Time.get_ticks_usec()
	if cur.is_empty() or not (s in sides(String(cur["id"]))):
		return "none"
	zzt = LoadTrace.zz(zzt, "town_matters.gd work_why:354")
	var w := String((cur["worked"] as Dictionary).get(str(slot), ""))
	zzt = LoadTrace.zz(zzt, "town_matters.gd work_why:355")
	if w != "":
		return "done" if w == s else "other"
	zzt = LoadTrace.zz(zzt, "town_matters.gd work_why:357")
	var on := String((cur.get("task", {}) as Dictionary).get(str(slot), ""))
	zzt = LoadTrace.zz(zzt, "town_matters.gd work_why:358")
	return "other" if on != "" and on != s else ""


## A task that takes longer than the talk (a paper for names) is his from now on, and the other's is shut.
func take_task(slot: int, s: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if work_why(slot, s) != "":
		return false
	zzt = LoadTrace.zz(zzt, "town_matters.gd take_task:365")
	if not cur.has("task"):
		cur["task"] = {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd take_task:367")
	cur["task"][str(slot)] = s
	zzt = LoadTrace.zz(zzt, "town_matters.gd take_task:368")
	return true


func task_of(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String((cur.get("task", {}) as Dictionary).get(str(slot), "")) if not cur.is_empty() else ""


func work(slot: int, s: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var why := work_why(slot, s)
	zzt = LoadTrace.zz(zzt, "town_matters.gd work:377")
	if why != "":
		return {"ok": false, "why": why}
	zzt = LoadTrace.zz(zzt, "town_matters.gd work:379")
	cur["worked"][str(slot)] = s
	zzt = LoadTrace.zz(zzt, "town_matters.gd work:380")
	return {"ok": true, "side": s}


## The event his work for a side left in the town's store: the cause of what comes of it.
func note_deed(slot: int, event: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not cur.is_empty() and event != 0:
		if not cur.has("deeds"):
			cur["deeds"] = {}
		cur["deeds"][str(slot)] = event


## A name on the paper he carries. Returns {ok, n, need, full}.
func add_name(slot: int, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := task_of(slot)
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_name:394")
	if s == "" or (cur["worked"] as Dictionary).has(str(slot)):
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_name:396")
	var need := int(((matter(String(cur["id"]))["work"] as Dictionary)[s] as Dictionary).get("need", 3))
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_name:397")
	if not (cur["names"] as Dictionary).has(str(slot)):
		cur["names"][str(slot)] = []
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_name:399")
	var ns: Array = cur["names"][str(slot)]
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_name:400")
	if key in ns or key in asked(slot):
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_name:402")
	ns.append(key)
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_name:403")
	var full := ns.size() >= need
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_name:404")
	if full:
		work(slot, s)
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_name:406")
	return {"ok": true, "n": ns.size(), "need": need, "full": full}


## Whom he has asked for a name (they answered no).
func asked(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return (cur.get("refused", {}) as Dictionary).get(str(slot), [])


func refuse_name(slot: int, key: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not cur.has("refused"):
		cur["refused"] = {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd refuse_name:417")
	if not (cur["refused"] as Dictionary).has(str(slot)):
		cur["refused"][str(slot)] = []
	zzt = LoadTrace.zz(zzt, "town_matters.gd refuse_name:419")
	(cur["refused"][str(slot)] as Array).append(key)


func names_on(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return (cur.get("names", {}) as Dictionary).get(str(slot), []) if not cur.is_empty() else []


## Would resident `key` sign for `s`? The sides' own people never; the rest hold with one of them, the same all the matter long.
func would_sign(key: String, s: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return not cur.is_empty() and side_of(String(cur["id"]), key) == "" and holds_with(key) == s


## The side `key` himself is in matter `id`, "" when he is none of them.
static func side_of(id: String, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	for s: String in sides(id):
		if String((matter(id).get(s, {}) as Dictionary).get("key", "")) == key:
			return s
	zzt = LoadTrace.zz(zzt, "town_matters.gd side_of:436")
	return ""


## Whom resident `key` holds with in the matter that is on (the sides' own people with themselves).
func holds_with(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var id := String(cur["id"])
	zzt = LoadTrace.zz(zzt, "town_matters.gd holds_with:442")
	var own := side_of(id, key)
	zzt = LoadTrace.zz(zzt, "town_matters.gd holds_with:443")
	if own != "":
		return own
	zzt = LoadTrace.zz(zzt, "town_matters.gd holds_with:445")
	if sides(id).size() == 3:
		return sides(id)[RealmRng.draw_int_range(seed_v, RealmRng.hash_string(key) & 0x7fffffff, RealmRng.STREAM_QST_COMPLICATION, int(cur["began"]), 1, 0, 2)]
	zzt = LoadTrace.zz(zzt, "town_matters.gd holds_with:447")
	return "a" if RealmRng.draw_chance(seed_v, RealmRng.hash_string(key) & 0x7fffffff, RealmRng.STREAM_QST_COMPLICATION, int(cur["began"]), 0, 0.5) else "b"


# ------------------------------------------------------------------ word brought to him

func add_news(slot: int, kind: String, id: String, won := "") -> void:
	var zzt := Time.get_ticks_usec()
	if not news.has(str(slot)):
		news[str(slot)] = []
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_news:455")
	(news[str(slot)] as Array).append({"kind": kind, "id": id, "day": day, "won": won})


## The oldest word nobody has brought `slot` yet, {} when none; what is past its days (a sitting: its day) is let go.
func next_news(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ns: Array = news.get(str(slot), [])
	zzt = LoadTrace.zz(zzt, "town_matters.gd next_news:461")
	while not ns.is_empty():
		var n: Dictionary = ns[0]
		var gone := String(n["kind"]) in ["sits", "asks"] and String(cur.get("id", "")) != String(n["id"])
		gone = gone or (String(n["kind"]) == "asks" and (involved(slot) or int(cur.get("heard", 0)) > 0))       # he has heard them out by himself
		if not gone and day <= int(n["day"]) + (0 if String(n["kind"]) == "sits" else rule("news_days")):
			return n
		ns.pop_front()
	zzt = LoadTrace.zz(zzt, "town_matters.gd next_news:468")
	return {}


## A week after an ending: whoever put himself in is sought out, once, by the one he stood by.
func call_after() -> void:
	var zzt := Time.get_ticks_usec()
	for p: Dictionary in past:
		if day < int(p["day"]) + rule("after_days") or day > int(p["day"]) + rule("after_days") * 4:
			continue
		for k: Variant in (p["said"] as Dictionary).keys() + (p["worked"] as Dictionary).keys() + (p.get("acted", {}) as Dictionary).keys():
			if not (String(k) in (p.get("sought", []) as Array)):
				p["sought"] = (p.get("sought", []) as Array) + [String(k)]
				add_news(int(String(k)), "after", String(p["id"]), String(p["won"]))


## Who seeks him out with word `n` of kind "after": his side's own, "" when that one has had his say already.
func seeker(slot: int, n: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	for p: Dictionary in past:
		if String(p["id"]) == String(n["id"]) and str(slot) in (p.get("sought", []) as Array):
			var s := stood(p, slot)
			if s == "":
				return ""
			var key := String((matter(String(p["id"]))[s] as Dictionary)["key"])
			return key if String(after_line(slot, key).get("id", "")) == String(n["id"]) else ""
	zzt = LoadTrace.zz(zzt, "town_matters.gd seeker:491")
	return ""


## A word that is nobody's quarrel (the carters' cart): the same runner brings it.
func add_word(slot: int, title: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not news.has(str(slot)):
		news[str(slot)] = []
	zzt = LoadTrace.zz(zzt, "town_matters.gd add_word:498")
	(news[str(slot)] as Array).append({"kind": "word", "id": "", "day": maxi(day, 0), "won": "", "title": title, "text": text})


func came_day(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(came.get(str(slot), -1))


func news_told(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	(news.get(str(slot), []) as Array).pop_front()


## Did `slot` put himself into the matter that is on (a word, a work, a paper)?
func involved(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return not cur.is_empty() and ((cur["said"] as Dictionary).has(str(slot)) or (cur["worked"] as Dictionary).has(str(slot)) or (cur.get("acted", {}) as Dictionary).has(str(slot)) or task_of(slot) != "")


## The side `slot` stood by in a row of `past`: his work before his rank's act before his word; "" when he kept out of it.
static func stood(row: Dictionary, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	for part: String in ["worked", "acted", "said"]:
		if (row.get(part, {}) as Dictionary).has(str(slot)):
			return String((row[part] as Dictionary)[str(slot)])
	zzt = LoadTrace.zz(zzt, "town_matters.gd stood:519")
	return ""


# ------------------------------------------------------------------ afterwards

## What resident `key` has to say of a matter that ended a week ago or more, once a slot: {text, id, side} or {}.
func after_line(slot: int, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "town_matters.gd after_line:550")
	return {}


func told(slot: int, row: int, s: String) -> void:
	var zzt := Time.get_ticks_usec()
	if row < 0 or row >= past.size():
		return
	zzt = LoadTrace.zz(zzt, "town_matters.gd told:556")
	var t: Dictionary = (past[row] as Dictionary)["told"]
	zzt = LoadTrace.zz(zzt, "town_matters.gd told:557")
	if not t.has(str(slot)):
		t[str(slot)] = []
	zzt = LoadTrace.zz(zzt, "town_matters.gd told:559")
	(t[str(slot)] as Array).append(s)


## What the endings of the last `effect_days` left in the price of `good`, falling to nothing over them.
func price_bp(good: String) -> int:
	var zzt := Time.get_ticks_usec()
	var out := 0
	zzt = LoadTrace.zz(zzt, "town_matters.gd price_bp:565")
	var days := rule("effect_days")
	zzt = LoadTrace.zz(zzt, "town_matters.gd price_bp:566")
	for p: Dictionary in past:
		var age := day - int(p["day"])
		if age < 0 or age >= days:
			continue
		var e: Dictionary = ((matter(String(p["id"])).get("ends", {}) as Dictionary).get(String(p["won"]), {}) as Dictionary).get("price", {})
		out += int(e.get(good, 0)) * (days - age) / days
	zzt = LoadTrace.zz(zzt, "town_matters.gd price_bp:572")
	return clampi(out, -2500, 2500)


static func apply_market(p_session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var t := of(p_session)
	zzt = LoadTrace.zz(zzt, "town_matters.gd apply_market:577")
	var surf: Variant = p_session.get(&"surfaces") if p_session != null else null
	zzt = LoadTrace.zz(zzt, "town_matters.gd apply_market:578")
	if t == null or t.past.is_empty() or not (surf is ValleySurfaces):
		return
	zzt = LoadTrace.zz(zzt, "town_matters.gd apply_market:580")
	var m: Dictionary = (surf as ValleySurfaces).market.price_mult_bp
	zzt = LoadTrace.zz(zzt, "town_matters.gd apply_market:581")
	for g: Variant in m.keys():
		var bp := t.price_bp(String(g))
		if bp != 0:
			m[g] = clampi(int(m[g]) * (ValleySurfaces.BP + bp) / ValleySurfaces.BP, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)


## What a person of the town is after, in "about yourself" (DialogueContext): the seat for its rivals, else a want of their own.
## `hope`: what people of this world wish for (TownWorld.hope), for whoever has no wish of their own written down.
static func ambition(key: String, role: String, p_seat := "", hope := "") -> String:
	var zzt := Time.get_ticks_usec()
	var a: Dictionary = data().get("ambitions", {})
	zzt = LoadTrace.zz(zzt, "town_matters.gd ambition:591")
	if side_of(SEAT_ID, key) != "":
		return String(a.get("holder" if p_seat == key else "rivals", ""))
	zzt = LoadTrace.zz(zzt, "town_matters.gd ambition:593")
	if hope != "" and not a.has(key):
		return hope if hope != String(a.get("rivals", "")) else String(a.get("else", ""))      # the seat is its rivals' wish alone
	zzt = LoadTrace.zz(zzt, "town_matters.gd ambition:595")
	return String(a.get(key, (a.get("by_role", {}) as Dictionary).get(role, a.get("else", ""))))


## The data's faults, [] when sound: every matter two sides, work and endings for both, lines short enough to be captions.
static func validate(d: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var errs: Array[String] = []
	zzt = LoadTrace.zz(zzt, "town_matters.gd validate:601")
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
	zzt = LoadTrace.zz(zzt, "town_matters.gd validate:637")
	return errs


# ------------------------------------------------------------------ save (LAIR, mixed; docs/SAVES.md)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "LAIR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(_slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func save_shared_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"schema_version": SCHEMA_VERSION, "ev": ev.duplicate(true), "ev_seen": ev_seen.duplicate(), "ev_days": ev_days.duplicate(), "talk_day": talk_day, "first_day": first_day, "ev_index": ev_index, "lost": lost.duplicate(true), "seat": seat, "seat_until": seat_until, "named": _as_text(named), "came": came.duplicate(),
		"day": day, "seed": str(seed_v), "cur": cur.duplicate(true), "rest_until": rest_until, "count": count, "past": past.duplicate(true), "news": news.duplicate(true)}


func load_shared_dict(d_in: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d_in is Dictionary) or int((d_in as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR.matters: bad schema"}
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:666")
	var d := _ints(d_in) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:667")
	_rename(d)
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:668")
	var c: Dictionary = d.get("cur", {}) if d.get("cur") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:669")
	if not c.is_empty() and matter(String(c.get("id", ""))).is_empty():
		c = {}                              # a matter this version no longer has: the town goes on to the next
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:671")
	ev = d.get("ev", {}) if d.get("ev") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:672")
	if not ev.is_empty() and not is_event(String(ev.get("id", ""))):
		ev = {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:674")
	ev_seen = d.get("ev_seen", []) if d.get("ev_seen") is Array else []
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:675")
	ev_days = d.get("ev_days", {}) if d.get("ev_days") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:676")
	talk_day = int(d.get("talk_day", -1))
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:677")
	first_day = int(d.get("first_day", 0))
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:678")
	ev_index = int(d.get("ev_index", -1))
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:679")
	lost = d.get("lost", []) if d.get("lost") is Array else []
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:680")
	seat_until = int(d.get("seat_until", -1))
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:681")
	if d.get("seat") is Dictionary:                    # an older save: {key, since, until}
		seat = String((d["seat"] as Dictionary).get("key", ""))
		seat_until = int((d["seat"] as Dictionary).get("until", -1))
	else:
		seat = String(d.get("seat", ""))
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:686")
	named = {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:687")
	for k: Variant in (d_in as Dictionary).get("named", {}):
		named[String(k)] = ((d_in as Dictionary)["named"][k] as Array).map(func(x: Variant) -> int: return String(x).to_int())
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:689")
	came = {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:690")
	for k: Variant in (d.get("came", {}) as Dictionary if d.get("came") is Dictionary else {}).keys():
		came[String(k)] = int(d["came"][k])
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:692")
	day = int(d.get("day", -1))
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:693")
	seed_v = String(d.get("seed", "0")).to_int()
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:694")
	cur = c
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:695")
	rest_until = int(d.get("rest_until", -1))
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:696")
	count = int(d.get("count", 0))
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:697")
	past = (d.get("past", []) as Array).filter(func(p: Variant) -> bool: return p is Dictionary and not matter(String((p as Dictionary).get("id", ""))).is_empty())
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:698")
	news = {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:699")
	for k: Variant in (d.get("news", {}) as Dictionary if d.get("news") is Dictionary else {}).keys():
		news[String(k)] = ((d["news"] as Dictionary)[k] as Array).filter(func(n: Variant) -> bool: return n is Dictionary and (String((n as Dictionary).get("kind", "")) == "word" or not matter(String((n as Dictionary).get("id", ""))).is_empty()))
	zzt = LoadTrace.zz(zzt, "town_matters.gd load_shared_dict:701")
	return {"ok": true, "error": ""}


## The rows of an older save under the names of today (OLD_IDS).
static func _rename(d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var rows: Array = [d.get("cur")]
	zzt = LoadTrace.zz(zzt, "town_matters.gd _rename:707")
	if d.get("past") is Array:
		rows.append_array(d["past"])
	zzt = LoadTrace.zz(zzt, "town_matters.gd _rename:709")
	if d.get("news") is Dictionary:
		for ns: Variant in (d["news"] as Dictionary).values():
			if ns is Array:
				rows.append_array(ns)
	zzt = LoadTrace.zz(zzt, "town_matters.gd _rename:713")
	for r: Variant in rows:
		if r is Dictionary and OLD_IDS.has(String((r as Dictionary).get("id", ""))):
			(r as Dictionary)["id"] = OLD_IDS[String((r as Dictionary)["id"])]


## Ids are wider than JSON's numbers: they go as text.
static func _as_text(ids_of: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "town_matters.gd _as_text:721")
	for k: Variant in ids_of:
		out[k] = (ids_of[k] as Array).map(func(x: Variant) -> String: return str(int(x)))
	zzt = LoadTrace.zz(zzt, "town_matters.gd _as_text:723")
	return out


## JSON gives whole numbers back as floats.
static func _ints(v: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	if v is float and float(v) == floorf(float(v)):
		return int(v)
	zzt = LoadTrace.zz(zzt, "town_matters.gd _ints:730")
	if v is Dictionary:
		var out := {}
		for k: Variant in (v as Dictionary).keys():
			out[k] = _ints((v as Dictionary)[k])
		return out
	zzt = LoadTrace.zz(zzt, "town_matters.gd _ints:735")
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _ints(x))
	zzt = LoadTrace.zz(zzt, "town_matters.gd _ints:737")
	return v


func to_dict(_slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {}


func from_dict(_slot: Variant, _d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"ok": true, "error": ""}
