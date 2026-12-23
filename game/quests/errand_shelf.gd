class_name ErrandShelf
extends RefCounted
## Cloud MQ, order V88: the errands' shelf (docs/QUESTS.md "Errands", docs/MODDING.md 8.4). What each player slot has been
## offered, has taken and has done of the errands with steps (data/quests/errands.json, read by ValleyErrands), and what their
## endings left in the town's prices. The rules here are pure: ValleyErrands does the deeds, ValleyErrandLife shows them.
##
## A row with "steps" is a shelf errand; one without is what it always was (a good brought to the board).
##   cast {alias: resident key}, giver alias, ask "board" | "talk", asked (his words, for "talk")
##   when {first: may come the first evening, band: {good: [bands]}, war: bool}: what must be true to offer it
##   days: how long it is offered; take_days: how long it is his once taken
##   steps [{do: talk | look | guard, who | at, goal, label, say, costs, gives, eff, hours, minutes}]
##   choice {goal, who | at, ask, ways {a, b: {who, label, hint, costs, gives, eff, say, then: [steps], later}}}
##   later {days, who, say, gives, eff, ways {a, b: {label, hint, costs, gives, eff, say}}}
##   with_it: what he is handed when he takes it; lapse {mind}: what is thought of him who lets it lie (else the giver minds a little)
##   needs / costs / gives {money, goods {id: n}, flora {id: n}, made: recipe}; eff {mind {alias: n}, standing: deed, price {good, bp, days}}
##
## A GameSession subsystem ("errands", PLYR, per slot; docs/SAVES.md). No draw but RealmRng: the same seed and days, the same shelf.

const SUB_NAME := "errands"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const OFFERS_MAX := 2            # on offer at once: one on the board, one asked in talk (or two on the board)
const LIVE_MAX := 3              # offered and taken together
const OFFER_DAYS := 2
const TAKE_DAYS := 6
const LATER_DAYS := 8            # the one with a word for him waits this long
const DOES: Array[String] = ["talk", "look", "guard"]
const SIDE_KEYS: Array[String] = ["money", "goods", "flora", "made"]
const EFF_KEYS: Array[String] = ["mind", "standing", "price"]
const BANDS: Array[String] = ["glut", "cheap", "fair", "dear", "scarce"]
const FLORA: Array[String] = ["herbs", "mushrooms"]
const STANDINGS: Array[String] = ["civic_service", "help_poor", "defend_town"]

var _slots: Dictionary = {}


static func register(session: Object) -> ErrandShelf:
	var gs: Object = session.get(&"game_session") as Object if session != null else null
	if gs == null:
		return null
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	if cur is ErrandShelf:
		return cur as ErrandShelf
	var s := ErrandShelf.new()
	gs.call(&"register_subsystem", SUB_NAME, s)
	return s


static func of(session: Object) -> ErrandShelf:
	return register(session)


## Before a load: a save from before the shelf must not keep the journey being left.
static func begin_load(session: Object) -> void:
	var s := of(session)
	if s != null:
		s._slots.clear()


## first_day, home (the 64-bit id as text), day (last rolled), offers {id: day}, last {id: day it left the shelf unasked},
## runs {id: {state taken | done | lapsed | moot, day, step, way, guard (tick he took his post, -1), end_day, later {state, day}}},
## prices [{good, bp, day, days}].
static func blank() -> Dictionary:
	return {"first_day": -1, "home": "", "day": -1, "offers": {}, "last": {}, "runs": {}, "prices": []}


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


# ------------------------------------------------------------------ the days

static func stepped(row: Dictionary) -> bool:
	return row.has("steps")


## Is what the errand stands on true today? snap: {bands {good: band}, war, siege, away [resident keys not in the town]}.
static func holds(row: Dictionary, snap: Dictionary) -> bool:
	if bool(snap.get("siege", false)) or _gone(row, snap):
		return false
	var w: Dictionary = row.get("when", {})
	if w.has("war") and bool(w["war"]) != bool(snap.get("war", false)):
		return false
	for g: Variant in (w.get("band", {}) as Dictionary).keys():
		if not (String((snap.get("bands", {}) as Dictionary).get(String(g), "")) in ((w["band"] as Dictionary)[g] as Array)):
			return false
	return true


## The slot's shelf brought up to `day`: what was offered too long goes, what is true and not yet done comes, the old turn by
## turn. The first evening holds one quiet notice. Returns what happened: [{offered | gone | lapsed | moot | due | missed: id}].
func roll(s: int, rows: Array, day: int, seed_v: int, snap: Dictionary) -> Array:
	var out: Array = []
	var st := slot(s)
	if int(st["first_day"]) < 0:
		st["first_day"] = day
	if day <= int(st["day"]):
		return out
	st["day"] = day
	st["prices"] = (st["prices"] as Array).filter(func(p: Dictionary) -> bool: return day < int(p["day"]) + int(p["days"]))
	var by_id := {}
	for r: Dictionary in rows:
		if stepped(r):
			by_id[String(r["id"])] = r
	for id: String in _sorted(st["runs"]):
		var run: Dictionary = st["runs"][id]
		if not by_id.has(id):
			if String(run["state"]) == "taken":        # an errand this version no longer has
				run["state"] = "moot"
				out.append({"moot": id})
			continue
		var row: Dictionary = by_id[id]
		var gone := _gone(row, snap)
		match String(run["state"]):
			"taken":
				if gone:
					run["state"] = "moot"
					out.append({"moot": id})
				elif day > int(run["day"]) + int(row.get("take_days", TAKE_DAYS)):
					run["state"] = "lapsed"
					run["end_day"] = day
					out.append({"lapsed": id})
			"done":
				var l: Dictionary = run["later"]
				if String(l.get("state", "")) == "wait" and day >= int(run["end_day"]) + int(later_of(row, run).get("days", 3)):
					if not gone:
						l["state"] = "due"
						l["day"] = day
						out.append({"due": id})
				elif String(l.get("state", "")) == "due" and day > int(l["day"]) + LATER_DAYS:
					l["state"] = "missed"
					out.append({"missed": id})
	for id: String in _sorted(st["offers"]):
		if not by_id.has(id) or day >= int(st["offers"][id]) + int((by_id[id] as Dictionary).get("days", OFFER_DAYS)) or not holds(by_id[id], snap):
			(st["offers"] as Dictionary).erase(id)
			st["last"][id] = day
			out.append({"gone": id})
	var first := day == int(st["first_day"])
	while (st["offers"] as Dictionary).size() < (1 if first else OFFERS_MAX) and (st["offers"] as Dictionary).size() + _taken(st) < LIVE_MAX:
		var id := _next(st, by_id, first, seed_v, snap)
		if id == "":
			break
		st["offers"][id] = day
		out.append({"offered": id})
	return out


static func _sorted(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k: Variant in d.keys():
		out.append(String(k))
	out.sort()
	return out


static func _taken(st: Dictionary) -> int:
	var n := 0
	for r: Dictionary in (st["runs"] as Dictionary).values():
		n += int(String(r["state"]) == "taken")
	return n


## Is somebody the errand needs not in the town (marched with the levy)?
static func _gone(row: Dictionary, snap: Dictionary) -> bool:
	for k: Variant in (row.get("cast", {}) as Dictionary).values():
		if String(k) in (snap.get("away", []) as Array):
			return true
	return false


## The next errand for the shelf: the board first, then one asked in talk; what has not been up longest, the world's draw between
## those that never were.
func _next(st: Dictionary, by_id: Dictionary, first: bool, seed_v: int, snap: Dictionary) -> String:
	var board := false
	var busy := {}                     # who is in something of his already: one person, one errand at a time
	for id: String in _sorted(st["offers"]) + _sorted(st["runs"]):
		if not by_id.has(id):
			continue
		var live := (st["offers"] as Dictionary).has(id) or String((st["runs"][id] as Dictionary)["state"]) == "taken"
		board = board or ((st["offers"] as Dictionary).has(id) and String((by_id[id] as Dictionary).get("ask", "board")) == "board")
		if live:
			busy[String((by_id[id] as Dictionary)["cast"][(by_id[id] as Dictionary)["giver"]])] = true
	var best := ""
	var best_v := INF
	for id: String in _sorted(by_id):
		var r: Dictionary = by_id[id]
		if (st["runs"] as Dictionary).has(id) or (st["offers"] as Dictionary).has(id) or not holds(r, snap) or int((st["last"] as Dictionary).get(id, -1)) == int(st["day"]) \
				or busy.has(String((r["cast"] as Dictionary)[r["giver"]])):
			continue
		var talk := String(r.get("ask", "board")) == "talk"
		if first and (talk or not bool((r.get("when", {}) as Dictionary).get("first", false))):
			continue
		var v := float((st["last"] as Dictionary).get(id, 0)) * 10.0 + (5.0 if talk != board else 0.0) \
			+ RealmRng.draw_f01(seed_v, RealmRng.hash_string("errand:" + id) & 0x7fffffff, RealmRng.STREAM_QST_DETECT, 0)
		if v < best_v:
			best_v = v
			best = id
	return best


# ------------------------------------------------------------------ one errand

func offered(s: int, id: String) -> bool:
	return (slot(s)["offers"] as Dictionary).has(id)


func run_of(s: int, id: String) -> Dictionary:
	return (slot(s)["runs"] as Dictionary).get(id, {}) if _slots.has(s) else {}


func take(s: int, id: String, day: int) -> bool:
	var st := slot(s)
	if not (st["offers"] as Dictionary).has(id) or (st["runs"] as Dictionary).has(id):
		return false
	(st["offers"] as Dictionary).erase(id)
	st["runs"][id] = {"state": "taken", "day": day, "step": 0, "way": "", "guard": -1, "end_day": -1, "later": {"state": "", "day": -1}}
	return true


## Everything a run goes through, in order: the steps, the choice ({"choice": true, ...}), what the chosen way still asks.
static func stages(row: Dictionary, run: Dictionary) -> Array:
	var out: Array = (row.get("steps", []) as Array).duplicate()
	if row.has("choice"):
		var c: Dictionary = (row["choice"] as Dictionary).duplicate()
		c["choice"] = true
		out.append(c)
		out.append_array(way_of(row, String(run.get("way", ""))).get("then", []))
	return out


static func stage(row: Dictionary, run: Dictionary) -> Dictionary:
	if String(run.get("state", "")) != "taken":
		return {}
	var all := stages(row, run)
	var i := int(run.get("step", 0))
	return all[i] if i < all.size() else {}


static func way_of(row: Dictionary, way: String) -> Dictionary:
	return ((row.get("choice", {}) as Dictionary).get("ways", {}) as Dictionary).get(way, {})


static func later_of(row: Dictionary, run: Dictionary) -> Dictionary:
	return way_of(row, String(run.get("way", ""))).get("later", {})


## The run is past its present stage; true when that was the last of it.
func step_on(s: int, row: Dictionary, day: int) -> bool:
	var run := run_of(s, String(row["id"]))
	run["step"] = int(run["step"]) + 1
	run["guard"] = -1
	if int(run["step"]) < stages(row, run).size():
		return false
	run["state"] = "done"
	run["end_day"] = day
	run["later"] = {"state": "wait" if not later_of(row, run).is_empty() else "", "day": -1}
	return true


func add_price(s: int, good: String, bp: int, day: int, days: int) -> void:
	(slot(s)["prices"] as Array).append({"good": good, "bp": bp, "day": day, "days": days})


## What the errands' endings hold the price of `good` at today (all slots), in basis points off or on.
func price_bp(good: String, day: int) -> int:
	var out := 0
	for st: Dictionary in _slots.values():
		for p: Dictionary in st["prices"]:
			if String(p["good"]) == good and day >= int(p["day"]) and day < int(p["day"]) + int(p["days"]):
				out += int(p["bp"])
	return clampi(out, -2000, 2000)


## ValleySession._sync_market_prices_from_chronicle, after the Chronicle's own prices.
static func apply_market(p_session: Object) -> void:
	var t := of(p_session)
	var surf: Variant = p_session.get(&"surfaces") if p_session != null else null
	if t == null or t._slots.is_empty() or not (surf is ValleySurfaces) or p_session.get(&"chronicle") == null or AwayTown.is_away(p_session):
		return
	var day := int(p_session.get(&"chronicle").call(&"get_tick")) / TICKS_PER_DAY
	var m: Dictionary = (surf as ValleySurfaces).market.price_mult_bp
	for g: Variant in m.keys():
		var bp := t.price_bp(String(g), day)
		if bp != 0:
			m[g] = clampi(int(m[g]) * (ValleySurfaces.BP + bp) / ValleySurfaces.BP, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)


# ------------------------------------------------------------------ what is wrong with a row (tools/mod_lint/packlib/errands.py is its twin)

## Every fault of the errands with steps, as "<id>: <what>", [] when all are sound: every person is in the cast, every step can be
## done, a choice has two ways and one of them is free, a cost is asked for, somebody tells of each ending, and every word is filled.
static func faults(d: Dictionary, known: Array = []) -> Array[String]:
	var out: Array[String] = []
	for r: Variant in d.get("errands", []):
		if r is Dictionary and stepped(r):
			out.append_array(row_faults(r, known))
	return out


## known: the keys of the town's people ([] asks nothing about them).
static func row_faults(r: Dictionary, known: Array = []) -> Array[String]:
	var out: Array[String] = []
	var id := String(r.get("id", "?"))
	var cast: Dictionary = r.get("cast", {}) if r.get("cast") is Dictionary else {}
	if not cast.has(r.get("giver", "")):
		out.append("%s: nobody gives it" % id)
	for k: Variant in cast.values():
		if not known.is_empty() and not (String(k) in known):
			out.append("%s: nobody in the town is %s" % [id, k])
	if String(r.get("offer", "")) == "":
		out.append("%s: no offer" % id)
	if not (String(r.get("ask", "board")) in ["board", "talk"]):
		out.append("%s: asked neither on the board nor in talk" % id)
	if String(r.get("ask", "board")) == "talk" and String(r.get("asked", "")) == "":
		out.append("%s: asked in talk without a word" % id)
	for k: Variant in ((r.get("when", {}) as Dictionary).get("band", {}) as Dictionary).keys():
		if not ValleySurfaces.BASE_PRICES.has(StringName(String(k))):
			out.append("%s: when: no such good %s" % [id, k])
		for w: Variant in r["when"]["band"][k]:
			if not (String(w) in BANDS):
				out.append("%s: when: no such price %s" % [id, w])
	if not (r["steps"] is Array):
		return out + (["%s: steps is no list" % id] as Array[String])
	for i in (r["steps"] as Array).size():
		_step_faults(out, "%s step %d" % [id, i], r["steps"][i], cast)
	var c: Dictionary = r.get("choice", {}) if r.get("choice") is Dictionary else {}
	if c.is_empty() and (r["steps"] as Array).is_empty():
		out.append("%s: nothing to do" % id)
	if not c.is_empty():
		if String(c.get("goal", "")) == "":
			out.append("%s choice: no goal" % id)
		_ways_faults(out, "%s choice" % id, c, cast, String(c.get("who", "")), r.get("with_it", {}), true)
	_side_faults(out, "%s with it" % id, {"gives": r.get("with_it", {}), "eff": r.get("lapse", {})}, cast)
	_word_faults(out, id, r, cast)
	return out


static func _step_faults(out: Array[String], at: String, s: Dictionary, cast: Dictionary) -> void:
	var does := String(s.get("do", ""))
	if not (does in DOES):
		out.append("%s: no such deed '%s'" % [at, does])
	elif does == "talk" and not cast.has(s.get("who", "")):
		out.append("%s: speaks with nobody" % at)
	elif does != "talk" and not (s.get("at") is Array and (s["at"] as Array).size() == 2):
		out.append("%s: is nowhere" % at)
	if does == "guard" and (int(s.get("minutes", 0)) <= 0 or int(s.get("minutes", 0)) > 180 or not (s.get("hours") is Array) or (s["hours"] as Array).size() != 2):
		out.append("%s: a watch without hours or minutes" % at)
	for k: String in ["goal", "label", "say"]:
		if String(s.get(k, "")) == "":
			out.append("%s: no %s" % [at, k])
	_side_faults(out, at, s, cast)


static func _ways_faults(out: Array[String], at: String, c: Dictionary, cast: Dictionary, who: String, has: Dictionary, ends: bool) -> void:
	var ways: Dictionary = c.get("ways", {})
	if ways.size() < 2:
		out.append("%s: no choice to make" % at)
	var free := false
	for w: Variant in ways.keys():
		var way: Dictionary = ways[w]
		var a := "%s/%s" % [at, w]
		if not cast.has(way.get("who", who)):
			out.append("%s: said to nobody" % a)
		for k: String in ["label", "say", "hint"]:
			if String(way.get(k, "")) == "":
				out.append("%s: no %s" % [a, k])
		_side_faults(out, a, way, cast)
		var costs: Dictionary = way.get("costs", {})
		free = free or not (costs.has("money") or costs.has("flora") or (costs.has("goods") and costs["goods"] != has.get("goods", {})))
		for i in (way.get("then", []) as Array).size():
			_step_faults(out, "%s then %d" % [a, i], way["then"][i], cast)
		if not ends:
			continue
		var l: Dictionary = way.get("later", {})
		if l.is_empty() or int(l.get("days", 0)) < 1 or not cast.has(l.get("who", "")) or String(l.get("say", "")) == "":
			out.append("%s: nobody tells of it later" % a)
		else:
			_side_faults(out, a + " later", l, cast)
			if l.has("ways"):
				_ways_faults(out, a + " later", l, cast, String(l["who"]), {}, false)
	if not ways.is_empty() and not free:
		out.append("%s: a man with nothing has no way out of it" % at)


static func _side_faults(out: Array[String], at: String, s: Dictionary, cast: Dictionary) -> void:
	for side: String in ["needs", "costs", "gives"]:
		var d: Dictionary = s.get(side, {})
		for k: Variant in d.keys():
			if not (String(k) in SIDE_KEYS):
				out.append("%s: unknown %s '%s'" % [at, side, k])
		if int(d.get("money", 0)) < 0 or int(d.get("money", 0)) > 40:
			out.append("%s: %s too much" % [at, side])
		for g: Variant in (d.get("goods", {}) as Dictionary).keys():
			if not ValleySurfaces.BASE_PRICES.has(StringName(String(g))) or int(d["goods"][g]) < 1 or int(d["goods"][g]) > 5:
				out.append("%s: no such good %s" % [at, g])
		for g: Variant in (d.get("flora", {}) as Dictionary).keys():
			if not (String(g) in FLORA) or int(d["flora"][g]) < 1 or int(d["flora"][g]) > 5:
				out.append("%s: no such herb %s" % [at, g])
		if d.has("made") and (side == "gives" or not _can_make(String(d["made"]))):
			out.append("%s: nobody can make '%s'" % [at, d["made"]])
	var e: Dictionary = s.get("eff", {})
	for k: Variant in e.keys():
		if not (String(k) in EFF_KEYS):
			out.append("%s: unknown effect '%s'" % [at, k])
	for k: Variant in (e.get("mind", {}) as Dictionary).keys():
		if not cast.has(k) or absi(int(e["mind"][k])) > 200:
			out.append("%s: moves the mind of nobody (%s)" % [at, k])
	if e.has("standing") and not (String(e["standing"]) in STANDINGS):
		out.append("%s: unknown standing '%s'" % [at, e["standing"]])
	if e.has("price"):
		var p: Dictionary = e["price"]
		if not ValleySurfaces.BASE_PRICES.has(StringName(String(p.get("good", "")))) or absi(int(p.get("bp", 0))) > 2000 or int(p.get("bp", 0)) == 0 or int(p.get("days", 0)) < 1 or int(p.get("days", 0)) > 14:
			out.append("%s: a price out of bounds" % at)


## A recipe of one of the crafting stations.
static func _can_make(recipe: String) -> bool:
	for station: String in StationCraft.STATIONS:
		if not StationCraft.recipe_of(station, recipe).is_empty():
			return true
	return false


static func _word_faults(out: Array[String], id: String, v: Variant, cast: Dictionary) -> void:
	if v is Dictionary:
		for x: Variant in (v as Dictionary).values():
			_word_faults(out, id, x, cast)
	elif v is Array:
		for x: Variant in v:
			_word_faults(out, id, x, cast)
	elif v is String:
		for w: String in OnwardThreads.slots_in(v):
			if not cast.has(w):
				out.append("%s: {%s} is never filled" % [id, w])


# ------------------------------------------------------------------ save (PLYR, slot; docs/SAVES.md)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not _slots.has(s):
		return {}
	var out: Dictionary = (_slots[s] as Dictionary).duplicate(true)
	out["schema_version"] = SCHEMA_VERSION
	return out


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.errands needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].errands is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("runs") is Dictionary) or not (dd.get("offers") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].errands: bad schema" % si}
	var st := blank()
	var clean: Dictionary = OnwardLog._whole(dd)
	for k: String in st.keys():
		if clean.has(k) and typeof(clean[k]) == typeof(st[k]):
			st[k] = clean[k]
	for id: String in _sorted(st["runs"]):                      # a half-written run is let go rather than half played
		var run: Variant = st["runs"][id]
		if not (run is Dictionary) or not (run as Dictionary).has_all(["state", "day", "step", "way", "guard", "end_day", "later"]) or not ((run as Dictionary)["later"] is Dictionary):
			(st["runs"] as Dictionary).erase(id)
	_slots[si] = st
	return {"ok": true, "error": ""}


func state_hash() -> String:
	return RealmRng.hash_variant(_slots)
