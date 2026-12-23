class_name TownMatters
extends RefCounted
## Cloud MQ, "the world draws him in" (docs/cloud/mq/DRAWN_IN.md): what the town quarrels about. One matter at a time: a true
## thing with two sides (data/matters/matters.json), taken from the Chronicle's lasting states (a price, a shortage) or from
## the realm's council, heard by the way, joined or not, decided on its day, and named by both sides a week later.
##
##   advance(snap)                 once a day: a matter begins when its ground is true, ends on its day, rests after
##   side(slot, s) / work(slot, s) the player's word and his work (what the work costs is the provider's: ValleyMatters)
##   winner                        price matters: the town's own lean, the player's weight on it; council matters: the vote
##   price_bp(good)                what the last endings left in the town's prices, for their days (apply_market)
##
## A GameSession subsystem ("matters", LAIR, mixed): shared = the matter, the rest, what was decided; per slot nothing yet. No
## draw but RealmRng; the same seed and the same days give the same matters. MULTIPLAYER_READY: the words and works are kept
## by slot.

const SUB_NAME := "matters"
const SCHEMA_VERSION := 1
const DATA_PATH := "matters/matters.json"
const SIDES: Array[String] = ["a", "b"]
const ALL_SIDES: Array[String] = ["a", "b", "c"]

static var _data: Dictionary = {}

var day := -1
var seed_v := 0
var cur: Dictionary = {}          # {id, began, decide, lean, talked_day, heard, said: {slot: side}, worked: {slot: side}, names: {slot: [keys]}, motion}
var rest_until := -1
var count := 0                    # matters begun so far (which talk, which matter next)
var named: Dictionary = {}         # {slot: [store event ids somebody of the town has named to him]} (ValleyNamed)
var seat := ""                    # who has the guild seat (a resident's key), until `seat_until`
var seat_until := -1
var news: Dictionary = {}         # {slot: [{kind: "sits"|"ends", id, day, row}]}: what somebody still has to come and tell him
var came := {}                    # {slot: the last day a quarrel or a runner of the town's came to him of itself} (OneVoice)
var past: Array = []              # newest last: {id, day, won, said, worked, told: {slot: [sides]}, text}
## Tests only: true is the town as it was, saying nothing (the planted silence of the thirty days).
static var planted_silent := false


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = raw if raw is Dictionary else {}
	return _data


static func rule(key: String) -> int:
	return int((data().get("rules", {}) as Dictionary).get(key, 0))


static func word(key: String, args: Dictionary = {}) -> String:
	return String((data().get("words", {}) as Dictionary).get(key, "")).format(args)


static func matter(id: String) -> Dictionary:
	return (data().get("matters", {}) as Dictionary).get(id, {})


static func ids() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in (data().get("matters", {}) as Dictionary).keys():
		out.append(String(k))
	out.sort()
	return out


## The sides of a matter: two, or three where three want one thing (the guild seat).
static func sides_of(id: String) -> Array[String]:
	return ALL_SIDES if matter(id).has("c") else SIDES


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
## can_table: [motion kinds the council could be given]}. Returns what happened: [{began: id} | {ended: past row}].
func advance(snap: Dictionary) -> Array:
	var out: Array = []
	var d := int(snap.get("day", -1))
	if d < 0 or planted_silent:
		return out
	if not snap.has("seat_empty"):
		snap["seat_empty"] = d >= seat_until
	seed_v = int(snap.get("seed", seed_v))
	if day < 0:
		rest_until = d + rule("first_day")            # the first evening is quiet
	day = d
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
				"lean": RealmRng.draw_int_range(seed_v, RealmRng.hash_string(id) & 0x7fffffff, RealmRng.STREAM_QST_TWIST, d, 0, -lean, lean)}
			out.append({"began": id})
	return out


## Is what the matter stands on true today?
static func holds(id: String, snap: Dictionary) -> bool:
	var g: Dictionary = matter(id).get("ground", {})
	if g.has("council"):
		var k := String(g["council"])
		return (snap.get("motions", {}) as Dictionary).has(k) or k in (snap.get("can_table", []) as Array)
	if g.has("seat"):
		return bool(snap.get("seat_empty", false))
	if g.has("war"):
		return bool(snap.get("war", false))
	var band := String((snap.get("bands", {}) as Dictionary).get(String(g.get("band", "")), ""))
	return band in (g.get("in", []) as Array) or (String(g.get("or_situation", "")) != "" and String(g["or_situation"]) in (snap.get("situations", []) as Array))


## The true matter not heard for longest; of those never heard, the draw decides.
func _pick(snap: Dictionary) -> String:
	var best := ""
	var best_v := INF
	for id: String in ids():
		if not holds(id, snap):
			continue
		var last := -1
		for p: Dictionary in past:
			if String(p["id"]) == id:
				last = maxi(last, int(p["day"]))
		var v := float(last) + RealmRng.draw_f01(seed_v, RealmRng.hash_string(id) & 0x7fffffff, RealmRng.STREAM_QST_DETECT, day)
		if v < best_v:
			best_v = v
			best = id
	return best


func weight(slot: int) -> int:
	var n := 0
	for k: String in SIDES:
		var sign_v := 1 if k == "a" else -1
		if String((cur.get("said", {}) as Dictionary).get(str(slot), "")) == k:
			n += sign_v * maxi(1, int((cur.get("say", {}) as Dictionary).get(str(slot), 1)))
		if String((cur.get("worked", {}) as Dictionary).get(str(slot), "")) == k:
			n += sign_v * int(((data().get("rules", {}) as Dictionary).get("weight", {}) as Dictionary).get("work", 4))
	return n


## "" while undecided. A council matter waits for the vote itself; a price is settled on its day by lean and weight.
## Of three, whoever is best spoken of: each has the town's own regard, drawn when the matter began, and what he did.
func _best_of_three() -> String:
	var id := String(cur["id"])
	var best := ""
	var best_v := -INF
	for s: String in ALL_SIDES:
		var v := RealmRng.draw_f01(seed_v, RealmRng.hash_string(id + s) & 0x7fffffff, RealmRng.STREAM_QST_TWIST, int(cur["began"])) * float(rule("lean"))
		for k: Variant in (cur["said"] as Dictionary).keys():
			if String(cur["said"][k]) == s:
				v += maxi(1, int((cur.get("say", {}) as Dictionary).get(k, 1)))
		for k: Variant in (cur["worked"] as Dictionary).keys():
			if String(cur["worked"][k]) == s:
				v += int(((data()["rules"] as Dictionary)["weight"] as Dictionary)["work"])
		if v > best_v:
			best_v = v
			best = s
	return best


func _decided(snap: Dictionary) -> String:
	var g: Dictionary = matter(String(cur["id"])).get("ground", {})
	if g.has("council"):
		var closed: Dictionary = snap.get("closed", {})
		if closed.has(String(cur["motion"])):
			return "a" if bool(closed[String(cur["motion"])]) else "b"
		return ""
	if day < int(cur["decide"]):
		return ""
	if sides_of(String(cur["id"])).size() == 3:
		return _best_of_three()
	var total := int(cur["lean"])
	for s: Variant in (cur["said"] as Dictionary).keys() + (cur["worked"] as Dictionary).keys():
		if not (int(String(s)) in _counted):
			_counted.append(int(String(s)))
			total += weight(int(String(s)))
	_counted.clear()
	if total == 0:
		total = 1 if RealmRng.draw_chance(seed_v, RealmRng.hash_string(String(cur["id"])) & 0x7fffffff, RealmRng.STREAM_QST_TWIST, int(cur["began"]), 1, 0.5) else -1
	return "a" if total > 0 else "b"


var _counted: Array[int] = []


func _end(won: String) -> Dictionary:
	var row := {"id": String(cur["id"]), "day": day, "won": won, "heard": int(cur["heard"]) + int(bool(cur.get("told", false))), "said": (cur["said"] as Dictionary).duplicate(), "worked": (cur["worked"] as Dictionary).duplicate(),
		"told": {}, "text": String(((matter(String(cur["id"])).get("ends", {}) as Dictionary).get(won, {}) as Dictionary).get("text", ""))}
	past.append(row)
	if (matter(String(row["id"])).get("ground", {}) as Dictionary).has("seat"):
		seat = String((matter(String(row["id"]))[won] as Dictionary)["key"])          # it is held for a while, then falls empty again
		seat_until = day + int(matter(String(row["id"])).get("holds_days", 40))
	if past.size() > rule("kept"):
		past = past.slice(past.size() - rule("kept"))
	cur = {}
	rest_until = day + rule("rest_days")
	return row


# ------------------------------------------------------------------ the player

## A word for side `s`: once a matter; `strength` by his rank (0 nobody, 1 known, 2 rank).
func side(slot: int, s: String, strength := 0) -> Dictionary:
	if cur.is_empty() or not (s in sides_of(String(cur["id"]))):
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
	if cur.is_empty() or not (s in sides_of(String(cur["id"]))):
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


## Would resident `key` sign for `s`? The two sides' own never; the rest hold with one of them, the same all the matter long.
func would_sign(key: String, s: String) -> bool:
	var m := matter(String(cur.get("id", "")))
	var all := sides_of(String(cur.get("id", "")))
	if m.is_empty() or all.any(func(k: String) -> bool: return String((m[k] as Dictionary)["key"]) == key):
		return false
	if all.size() == 3:
		return all[RealmRng.draw_int_range(seed_v, RealmRng.hash_string(key) & 0x7fffffff, RealmRng.STREAM_QST_COMPLICATION, int(cur["began"]), 0, 0, 2)] == s
	return RealmRng.draw_chance(seed_v, RealmRng.hash_string(key) & 0x7fffffff, RealmRng.STREAM_QST_COMPLICATION, int(cur["began"]), 0, 0.5) == (s == "a")


## Whom resident `key` holds with in the matter that is on ("a" or "b"; the two themselves with themselves).
func holds_with(key: String) -> String:
	for s: String in sides_of(String(cur["id"])):
		if String((matter(String(cur["id"]))[s] as Dictionary)["key"]) == key or would_sign(key, s):
			return s
	return "a"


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
		if day <= int(n["day"]) + (0 if String(n["kind"]) == "sits" else rule("news_days")):
			return n
		ns.pop_front()
	return {}


## A week after an ending: whoever put himself in is sought out, once, by the one he stood by.
func call_after() -> void:
	for p: Dictionary in past:
		if day < int(p["day"]) + rule("after_days") or day > int(p["day"]) + rule("after_days") * 4:
			continue
		for k: Variant in (p["said"] as Dictionary).keys() + (p["worked"] as Dictionary).keys():
			if not (String(k) in (p.get("sought", []) as Array)):
				p["sought"] = (p.get("sought", []) as Array) + [String(k)]
				add_news(int(String(k)), "after", String(p["id"]), String(p["won"]))


## Who seeks him out with word `n` of kind "after": his side's own, "" when that one has had his say already.
func seeker(slot: int, n: Dictionary) -> String:
	for p: Dictionary in past:
		if String(p["id"]) == String(n["id"]) and str(slot) in (p.get("sought", []) as Array):
			var s := String((p["worked"] as Dictionary).get(str(slot), (p["said"] as Dictionary).get(str(slot), "a")))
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
	return not cur.is_empty() and ((cur["said"] as Dictionary).has(str(slot)) or (cur["worked"] as Dictionary).has(str(slot)) or task_of(slot) != "")


# ------------------------------------------------------------------ afterwards

## What resident `key` has to say of a matter that ended a week ago or more, once a slot: {text, id, side} or {}.
func after_line(slot: int, key: String) -> Dictionary:
	for i in range(past.size() - 1, -1, -1):
		var p: Dictionary = past[i]
		if day < int(p["day"]) + rule("after_days") or day > int(p["day"]) + rule("after_days") * 4:
			continue
		var m := matter(String(p["id"]))
		for s: String in sides_of(String(p["id"])):
			if m.is_empty() or String((m[s] as Dictionary)["key"]) != key or s in ((p["told"] as Dictionary).get(str(slot), []) as Array):
				continue
			var his := String((p["worked"] as Dictionary).get(str(slot), (p["said"] as Dictionary).get(str(slot), "")))
			var won := String(p["won"])
			var lines: Dictionary = (m["after"] as Dictionary)[won]
			var text := String(lines[s])
			if his == won and String((p["worked"] as Dictionary).get(str(slot), "")) == won:
				text = String(lines[s + "_you"])             # these name what he did, so only for him who did it
			elif his != "":
				text += " " + word("after_word_for" if his == s else "after_word_against")
			return {"text": text, "id": String(p["id"]), "side": s, "row": i, "yours": his == won}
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


## The data's faults, [] when sound: every matter two sides, work and endings for both, lines short enough to be captions.
## What a person of the town is after, in "about yourself" (DialogueContext): the seat for its rivals, else a want of their own.
static func ambition(key: String, role: String, p_seat := "") -> String:
	var a: Dictionary = data().get("ambitions", {})
	var sid := ""
	for k: String in ids():
		if (matter(k).get("ground", {}) as Dictionary).has("seat"):
			sid = k
	var m := matter(sid)
	for s: String in sides_of(sid):
		if not m.is_empty() and String((m[s] as Dictionary)["key"]) == key:
			return String(a.get("holder" if p_seat == key else "rivals", ""))
	return String(a.get(key, (a.get("by_role", {}) as Dictionary).get(role, a.get("else", ""))))


static func validate(d: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	for id: Variant in (d.get("matters", {}) as Dictionary).keys():
		var m: Dictionary = (d["matters"] as Dictionary)[id]
		if (m.get("ground", {}) as Dictionary).is_empty():
			errs.append("%s: no ground" % id)
		if (m.get("talk", []) as Array).is_empty():
			errs.append("%s: nobody speaks" % id)
		var all: Array[String] = ALL_SIDES if m.has("c") else SIDES
		for s: String in all:
			var p: Dictionary = m.get(s, {})
			if String(p.get("key", "")) == "" or String(p.get("name", "")) == "":
				errs.append("%s: side %s is nobody" % [id, s])
			for part: String in ["work", "ends"]:
				if ((m.get(part, {}) as Dictionary).get(s, {}) as Dictionary).is_empty():
					errs.append("%s: no %s for side %s" % [id, part, s])
			for k: String in all + all.map(func(x: String) -> String: return x + "_you"):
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
	return {"schema_version": SCHEMA_VERSION, "day": day, "seed": str(seed_v), "cur": cur.duplicate(true), "rest_until": rest_until, "count": count, "past": past.duplicate(true), "news": news.duplicate(true), "seat": seat, "seat_until": seat_until, "named": _as_text(named), "came": came.duplicate()}


func load_shared_dict(d_in: Variant) -> Dictionary:
	if not (d_in is Dictionary) or int((d_in as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR.matters: bad schema"}
	var d := _ints(d_in) as Dictionary
	var c: Dictionary = d.get("cur", {}) if d.get("cur") is Dictionary else {}
	if not c.is_empty() and matter(String(c.get("id", ""))).is_empty():
		c = {}                              # a matter this version no longer has: the town goes on to the next
	day = int(d.get("day", -1))
	seed_v = String(d.get("seed", "0")).to_int()
	cur = c
	rest_until = int(d.get("rest_until", -1))
	count = int(d.get("count", 0))
	past = (d.get("past", []) as Array).filter(func(p: Variant) -> bool: return p is Dictionary and not matter(String((p as Dictionary).get("id", ""))).is_empty())
	seat = String(d.get("seat", ""))
	named = {}
	for k: Variant in (d_in as Dictionary).get("named", {}):
		named[String(k)] = ((d_in as Dictionary)["named"][k] as Array).map(func(x: Variant) -> int: return String(x).to_int())
	seat_until = int(d.get("seat_until", -1))
	came = {}
	for k: Variant in (d.get("came", {}) as Dictionary if d.get("came") is Dictionary else {}).keys():
		came[String(k)] = int(d["came"][k])
	news = {}
	for k: Variant in (d.get("news", {}) as Dictionary if d.get("news") is Dictionary else {}).keys():
		news[String(k)] = ((d["news"] as Dictionary)[k] as Array).filter(func(n: Variant) -> bool: return n is Dictionary and (String((n as Dictionary).get("kind", "")) == "word" or not matter(String((n as Dictionary).get("id", ""))).is_empty()))
	return {"ok": true, "error": ""}


## Ids are wider than JSON's numbers: they go as text.
static func _as_text(ids: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in ids:
		out[k] = (ids[k] as Array).map(func(x: Variant) -> String: return str(int(x)))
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
