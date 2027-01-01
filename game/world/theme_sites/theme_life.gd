class_name ThemeLife
extends RefCounted
## The days a player spends among the active theme's own people (B5, generic: no theme, person or good is named here).
## ThemeSites shows the places; this decides what each offers now, what the player has done there, and what is said
## about it afterwards. Everything comes from the theme's `quests/work.json`:
##
##   "works": [{"id", "giver": <site id>, "when": COND, "repeat": bool, "title", "ask" (the giver's words), "accept"
##              (the button), "taken", "need": {"good", "count"}, "objective", "ready" (the goal once it is carried),
##              "ends": [{"id", "at": <site id>, "when": COND, "text" (button), "hint", "take": {good: n},
##                        "give": {good: n}, "store": n, "flags": [..], "unflags": [..], "line" (what is said),
##                        "outcome" (the journal's last word)}]}]
##       A work with more than one end is a choice; its flags are the consequence other rows wait for. "giver" and "at" may
##       be a list of sites; "every": mornings between two askings of a "repeat" work (1).
##   "store": {"start", "max", "words": [..]}   what the people have put by, one number: ends, acts and mornings change it
##       ("store": n), COND asks for it, {store} in a text is the word for it (words[n])
##   "mornings": [{"id", "when": COND, "once": bool, "store": n, "flags", "unflags", "line"}]   what each new morning brings,
##       in order: what is eaten, what the weather takes, what comes home
##   "goals": [{"id", "text", "when": COND}]     the one goal line while no work is in hand; the first that holds
##   "mentions": [{"id", "when": COND, "text", "own": {resident key: text}, "who": [resident keys], "not_who": [..], "bark"}]   what townsfolk
##       bring up when talked to and call across the camp: one a conversation, each person telling the one he has not told
##       yet, in his `own` words where the row has them. Every text and bark may be a list: another person says another.
##   "chat": [the same rows]   their own days: their work, the weather, the night, one another. Told when no mention is left
##       or the person has already brought one up today; told again after CHAT_AGAIN mornings
##       No text of either is heard twice in a day, whoever says it (LineMemory, pool "life"); one with nothing new to say
##       adds nothing.
##
##   "talk": [{"id", "who": [resident keys], "when": COND, "ask", "says": [line, ...]}]   questions people can be asked, with
##       their own answers; each time asked, the next answer not heard today; with none left the question is not on the list
##   "greet": [{"when": COND, "text": [text, ...]}]   greetings that stand in for the grammar's while they hold: a guest of
##       some days is not met as a stranger
##   "quiet": [text, ...]   what one does who has nothing new to say
##
##   "wrongs": {<kind of deed>: {"flags", "unflags", "store", "line"}}   what follows a blow, a killing or a theft among these people
##       where the town has no watch (`wrong`; {name}: whom it was done to)
##
##   "arrival": {"title", "body", "act", "hint"}   the card a new journey opens with ({name}: the hero)
##
## COND: {"has": [flags], "not": [flags], "any": [flags], "days": {flag: n}, "until": {flag: n}, "hours": {flag: n},
## "weather": [states], "night": [states], "season": [names], "store": {"min", "max"}, "carries": {good: n}}: `days` holds once
## the flag is n mornings old, `until` as long as it is not (or not set at all), `hours` once n hours have passed since it was
## set; `weather` is the sky now (WeatherClimateSim.WEATHER_STATES), `night` the worst of last night. A text that says how
## long ago something was waits for `days` or `hours`. Flags set by themselves:
## "arrived", "met:<site>", "ate", "slept", "traded", "taken:<work>", "done:<work>", "end:<end>", "gathered:<good>".
## Per slot, on ThemeSitesLedger's state (PLYR `theme_sites`, key `life`: {"flags": {flag: tick}, "last": {flag: tick},
## "works": {id: {"state", "tick"}}, "told": {..}, "taken": {site: {"day", "n"}}, "store": n, "morning": the last one
## reckoned, "eve": {"state", "n"}, "night": state, "said": {resident key: morning of his last mention}}); a taken work is an entry of the
## player's journal too, so the journal, the goal line and Continue keep it. No RNG.

const DOC := "quests/work.json"
const QUEST_PREFIX := "work_"
const QUEST_KIND := "clan_work"
const TALK_PREFIX := "own:"
const POOL := "life"                 # LineMemory's pool for all that is said here
const CHAT_AGAIN := 4                # mornings before a person tells the same of his own days again
const MAX_MORNINGS := 7              # of a long absence at most so many are reckoned
const COND_KEYS: Array[String] = ["has", "not", "any", "days", "until", "hours", "weather", "night", "season", "store", "carries"]
## From fair to foul: `night` keeps the worst.
const FOUL: Array[String] = ["clear", "overcast", "fog", "heatwave", "sandstorm", "rain", "snow", "storm", "blizzard"]

## Tests only (the planted fault): true forgets every consequence, so nobody mentions what was done.
static var planted_forget := false


static func doc() -> Dictionary:
	return ThemeData.table(DOC) if ThemeData.active_id() != ThemeData.DEFAULT_ID and ThemeSitesLedger.theme_ships(DOC) else {}


static func _ledger(session: Object) -> ThemeSitesLedger:
	return ThemeSitesLedger.of(session) if session != null else null


static func state(session: Object, slot: int) -> Dictionary:
	var l := _ledger(session)
	if l == null:
		return {}
	var st := l.slot_state(slot)
	if not (st.get("life") is Dictionary):
		st["life"] = {}
	var li: Dictionary = st["life"]
	for k: String in ["flags", "last", "works", "told", "taken"]:
		if not (li.get(k) is Dictionary):
			li[k] = {}
	return li


static func now(session: Object) -> int:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	return int((ch as Object).call(&"get_tick")) if ch is Object else 0


## Mornings between two ticks (a morning begins at 05:00).
static func mornings(from_tick: int, to_tick: int) -> int:
	return int(floorf(float(to_tick - 300) / 1440.0)) - int(floorf(float(from_tick - 300) / 1440.0))


static func has(session: Object, slot: int, flag: String) -> bool:
	return (state(session, slot).get("flags", {}) as Dictionary).has(flag)


## Marks `flag` (its first tick is kept; `last` holds the newest).
static func mark(session: Object, slot: int, flag: String) -> void:
	var li := state(session, slot)
	if li.is_empty():
		return
	if not (li["flags"] as Dictionary).has(flag):
		li["flags"][flag] = now(session)
	li["last"][flag] = now(session)


## Takes `flag` back (a debt settled, a place let go): the next `mark` is its first again.
static func unmark(session: Object, slot: int, flag: String) -> void:
	var li := state(session, slot)
	if not li.is_empty():
		(li["flags"] as Dictionary).erase(flag)
		(li["last"] as Dictionary).erase(flag)


## The first of `prices` ([{good: n}, ...]) the slot can pay with what is carried ({} when none). Goods are the only pay.
static func can_pay(session: Object, slot: int, prices: Variant) -> Dictionary:
	var l := _ledger(session)
	if l == null or not (prices is Array):
		return {}
	for p: Dictionary in prices:
		var enough := not p.is_empty()
		for g: Variant in p:
			enough = enough and l.carried(slot, String(g)) + 0.001 >= float(p[g])
		if enough:
			return p
	return {}


## `goods` ({good: n}) in words: "1 fish basket, 2 mammoth hides".
static func goods_words(session: Object, goods: Dictionary) -> String:
	var l := _ledger(session)
	var out := PackedStringArray()
	for g: Variant in goods:
		out.append(l.good_count_words(l.good_index(String(g)), float(goods[g])) if l != null else String(g))
	return ", ".join(out)


## Moves goods between the slot and the camp: `take` from the slot, `give` to it. False (nothing moved) when he is short.
static func settle(session: Object, slot: int, take_goods: Dictionary, give: Dictionary) -> bool:
	var l := _ledger(session)
	if l == null or (not take_goods.is_empty() and can_pay(session, slot, [take_goods]).is_empty()):
		return false
	for g: Variant in take_goods:
		l.take_good(slot, String(g), float(take_goods[g]))
	for g: Variant in give:
		l.give_good(slot, String(g), float(give[g]))
	return true


static func holds(session: Object, slot: int, cond: Variant) -> bool:
	if not (cond is Dictionary):
		return true
	var li := state(session, slot)
	var fl: Dictionary = li.get("flags", {})
	var any: Array = (cond as Dictionary).get("any", [])
	if not any.is_empty() and not any.any(func(f: Variant) -> bool: return fl.has(String(f))):
		return false
	var hrs: Dictionary = (cond as Dictionary).get("hours", {})
	for f: Variant in hrs:
		if not fl.has(String(f)) or now(session) - int(fl[String(f)]) < int(hrs[f]) * 60:
			return false
	var c: Dictionary = cond
	if c.has("weather") and not (c["weather"] as Array).has(sky(session)):
		return false
	if c.has("night") and not (c["night"] as Array).has(String(li.get("night", ""))):
		return false
	if c.has("season") and not (c["season"] as Array).has(season(session)):
		return false
	if c.has("store"):
		var n := store_of(session, slot)
		if n < int((c["store"] as Dictionary).get("min", 0)) or n > int((c["store"] as Dictionary).get("max", 1 << 30)):
			return false
	if c.has("carries") and can_pay(session, slot, [c["carries"]]).is_empty():
		return false
	for f: Variant in (cond as Dictionary).get("has", []):
		if not fl.has(String(f)):
			return false
	for f: Variant in (cond as Dictionary).get("not", []):
		if fl.has(String(f)):
			return false
	var days: Dictionary = (cond as Dictionary).get("days", {})
	for f: Variant in days:
		if not fl.has(String(f)) or mornings(int(fl[String(f)]), now(session)) < int(days[f]):
			return false
	var till: Dictionary = (cond as Dictionary).get("until", {})
	for f: Variant in till:
		if fl.has(String(f)) and mornings(int(fl[String(f)]), now(session)) >= int(till[f]):
			return false
	return true


# ------------------------------------------------------------------ the sky, the store and the mornings

static func _weather(session: Object) -> Object:
	var w: Variant = session.get(&"weather_sim") if session != null else null
	return w as Object if w is Object and is_instance_valid(w) else null


static func sky(session: Object) -> String:
	var w := _weather(session)
	return String(w.get(&"weather_state")) if w != null else ""


## "Spring", "Summer", "Autumn" or "Winter".
static func season(session: Object) -> String:
	var w := _weather(session)
	return WeatherClimateSim.SEASONS[clampi(int(w.get(&"season_index")), 0, 3)] if w != null else ""


## What the people have put by ("store" of the theme's days; 0 when it writes none).
static func store_of(session: Object, slot: int) -> int:
	var rule: Dictionary = doc().get("store", {})
	return int(state(session, slot).get("store", int(rule.get("start", 0))))


static func store_add(session: Object, slot: int, n: int) -> void:
	var rule: Dictionary = doc().get("store", {})
	var li := state(session, slot)
	if n != 0 and not rule.is_empty() and not li.is_empty():
		li["store"] = clampi(store_of(session, slot) + n, 0, int(rule.get("max", 99)))


static func store_words(session: Object, slot: int) -> String:
	var w: Array = (doc().get("store", {}) as Dictionary).get("words", [])
	var n := store_of(session, slot)
	return String(w[mini(n, w.size() - 1)]) if not w.is_empty() else str(n)


## What a row (an end, an act, a morning, a quarry) changes besides goods: the store, the flags, the things given into his hands.
static func apply(session: Object, slot: int, row: Dictionary) -> void:
	store_add(session, slot, int(row.get("store", 0)))
	if row.has("gear"):
		give_gear(session, slot, row["gear"] as Array)
	for f: Variant in row.get("unflags", []):
		unmark(session, slot, String(f))
	for f: Variant in row.get("flags", []):
		mark(session, slot, String(f))


## `rows` ([[base id, options], ...], as items/data/start_gear.json writes them) put into the slot's pack; the first weapon goes to
## an empty hand. How many there were.
static func give_gear(session: Object, slot: int, rows: Array) -> int:
	var l := _ledger(session)
	var led := l.item_ledger(slot) if l != null else null
	if led == null or not led.is_slot_active(slot):
		return 0
	var held := PlayerGear.new(led, slot).in_hand()
	var plan: Array = rows.map(func(r: Array) -> Dictionary: return {"base": String(r[0]), "opts": (r[1] as Dictionary) if r.size() > 1 else {}})
	var got := StartGear.grant_into(led, slot, plan, GearMaker.context(session, 0, "middling", now(session) % 100000))
	if held != null:
		PlayerGear.new(led, slot).equip(held.item_id)
	return (got.get("items", []) as Array).size()


## A wrong done to one of these people (`rec`, ValleyDeeds.record's answer), where the theme's town has no watch to answer it:
## "wrongs" of the days has a row by the deed's kind. Its flags are set, whoever saw it, and its line is what the player is
## told ({name}: whom it was done to). "" when the theme says nothing of it.
static func wrong(session: Object, slot: int, rec: Dictionary, store: Object = null) -> String:
	var row: Dictionary = (doc().get("wrongs", {}) as Dictionary).get(String(rec.get("kind", "")), {})
	if row.is_empty():
		return ""
	apply(session, slot, row)
	var vic := int(rec.get("victim", 0))
	var name := String(store.call(&"first_name", vic)) if store != null and vic != 0 else ""
	return fill(session, slot, String(row.get("line", ""))).replace("{name}", name)


## The days go on: called as the world runs and after a night. Reckons every new morning (`mornings` rows, in order) and
## remembers the night's weather. The lines the mornings bring, to be told ([] most of the time).
static func turn(session: Object, slot: int) -> Array:
	var li := state(session, slot)
	var d := doc()
	if li.is_empty() or d.is_empty():
		return []
	if not (li["flags"] as Dictionary).has("arrived"):
		mark(session, slot, "arrived")
	var t := now(session)
	var today := mornings(0, t)
	var w := _weather(session)
	var hist: Array = w.get(&"weather_history") if w != null else []
	var out: Array = []
	if not li.has("morning"):
		li["morning"] = today
	var new_days := clampi(today - int(li["morning"]), 0, MAX_MORNINGS)
	if new_days > 0:
		var eve: Dictionary = li.get("eve", {})
		var worst := String(eve.get("state", sky(session)))
		for h: Dictionary in hist:
			if int(h.get("transition", 0)) > int(eve.get("n", 1 << 30)) and FOUL.find(String(h.get("state", ""))) > FOUL.find(worst):
				worst = String(h["state"])
		li["night"] = worst
		for _i in new_days:
			for m: Dictionary in d.get("mornings", []):
				var id := "morning:" + String(m.get("id", ""))
				if (bool(m.get("once", false)) and has(session, slot, id)) or not holds(session, slot, m.get("when")):
					continue
				if bool(m.get("once", false)):
					mark(session, slot, id)
				apply(session, slot, m)
				if String(m.get("line", "")) != "":
					out.append(fill(session, slot, String(m["line"])))
	li["morning"] = today
	var hour := DayLight.sun_hour(float(posmod(t, 1440)) / 60.0)
	if w != null and (hour >= 18.0 or hour < 5.0):
		li["eve"] = {"state": sky(session), "n": int(w.get(&"transition_count"))}
	return out


## `text` with what the days fill in: {store}, or {Store} where a sentence begins.
static func fill(session: Object, slot: int, text: String) -> String:
	if not text.containsn("{store}"):
		return text
	var n := store_words(session, slot)
	return text.replace("{store}", n).replace("{Store}", n.left(1).to_upper() + n.substr(1))


# ------------------------------------------------------------------ what was heard today

## Whether the slot's player has heard `text` today, from whomever.
static func heard(session: Object, slot: int, text: String) -> bool:
	var m := LineMemory.of(session)
	return m != null and m.heard_today(slot, LineMemory.key_of(POOL, text))


static func hear(session: Object, slot: int, text: String) -> void:
	var m := LineMemory.of(session)
	if m != null and text != "":
		m.hear(slot, LineMemory.key_of(POOL, text))


## The first of `v` (a text, or a list of them, tried from the `from`-th on) not heard today; "" when all were.
static func unheard(session: Object, slot: int, v: Variant, from := 0) -> String:
	var all: Array = v if v is Array else [v]
	for i in all.size():
		var t := String(all[(i + from) % all.size()])
		if t != "" and not heard(session, slot, t):
			return t
	return ""


static func works() -> Array:
	return doc().get("works", [])


static func work(id: String) -> Dictionary:
	for w: Dictionary in works():
		if String(w.get("id", "")) == id:
			return w
	return {}


static func work_state(session: Object, slot: int, id: String) -> String:
	return String((state(session, slot).get("works", {}) as Dictionary).get(id, {}).get("state", ""))


## The work in the slot's hands ({} when none): one at a time.
static func in_hand(session: Object, slot: int) -> Dictionary:
	for w: Dictionary in works():
		if work_state(session, slot, String(w["id"])) == "taken":
			return w
	return {}


## Whether `v` (a site's id, or a list of them) names `site_id`.
static func _names(v: Variant, site_id: String) -> bool:
	return (v as Array).has(site_id) if v is Array else String(v) == site_id


## The work `site_id`'s keeper asks for now ({} when none).
static func asked_at(session: Object, slot: int, site_id: String) -> Dictionary:
	if not in_hand(session, slot).is_empty():
		return {}
	for w: Dictionary in works():
		if not _names(w.get("giver"), site_id) or not holds(session, slot, w.get("when")):
			continue
		var id := String(w["id"])
		if work_state(session, slot, id) == "done":
			var at := int((state(session, slot)["works"][id] as Dictionary).get("tick", 0))
			if not bool(w.get("repeat", false)) or mornings(at, now(session)) < int(w.get("every", 1)):
				continue
		return w
	return {}


## Whether the slot carries what the work needs.
static func carries(session: Object, slot: int, w: Dictionary) -> bool:
	var need: Dictionary = w.get("need", {})
	var l := _ledger(session)
	return need.is_empty() or (l != null and l.carried(slot, String(need.get("good", ""))) + 0.001 >= float(need.get("count", 0)))


## The ends of the work in hand that can be taken at `site_id` now.
static func ends_at(session: Object, slot: int, site_id: String) -> Array:
	var w := in_hand(session, slot)
	if w.is_empty():
		return []
	return (w.get("ends", []) as Array).filter(func(e: Dictionary) -> bool:
		return _names(e.get("at"), site_id) and holds(session, slot, e.get("when")))


static func quest_id(work_id: String) -> String:
	return QUEST_PREFIX + work_id


## Takes work `id` into the slot's hands and journal.
static func take(session: Object, slot: int, id: String, giver_name := "") -> Dictionary:
	var w := work(id)
	if w.is_empty() or not in_hand(session, slot).is_empty():
		return {"ok": false, "error": "no such work now"}
	var li := state(session, slot)
	li["works"][id] = {"state": "taken", "tick": now(session)}
	mark(session, slot, "taken:" + id)
	var ql: Variant = session.get(&"quest_log")
	if ql is PlayerQuestLog:
		var qid := quest_id(id)
		var q := {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": QUEST_KIND, "situation_kind": QUEST_KIND,
			"settlement_id": int(session.get(&"active_settlement_id")), "template_id": id, "giver_name": giver_name,
			"surfaces": {"title": String(w.get("title", id)), "objective": String(w.get("objective", "")), "journal_full": String(w.get("ask", ""))},
			"clock": {"days_remaining": int(w.get("days", 3)), "stage": "simmer", "clock_kind": "standard"}}
		var kept := (ql as PlayerQuestLog).get_slot_state(slot)
		if kept.get("accepted") is Dictionary and (kept["accepted"] as Dictionary).has(qid):
			q["quest_id"] = "%s_%d" % [qid, now(session)]        # a day's work asked for again is a new entry
		(ql as PlayerQuestLog).accept_quest(slot, q, now(session))
		li["works"][id]["quest"] = String(q["quest_id"])
	return {"ok": true, "work": id}


## Ends the work in hand at `end_id`: the goods change hands, the flags are set, the journal closes.
static func finish(session: Object, slot: int, end_id: String) -> Dictionary:
	var w := in_hand(session, slot)
	var l := _ledger(session)
	for e: Dictionary in w.get("ends", []):
		if String(e.get("id", "")) != end_id:
			continue
		if not holds(session, slot, e.get("when")) or l == null:
			break
		var take_goods: Dictionary = e.get("take", {})
		for g: Variant in take_goods:
			if l.carried(slot, String(g)) + 0.001 < float(take_goods[g]):
				return {"ok": false, "error": "short"}
		for g: Variant in take_goods:
			l.take_good(slot, String(g), float(take_goods[g]))
		var give: Dictionary = e.get("give", {})
		for g: Variant in give:
			l.give_good(slot, String(g), float(give[g]))
		var id := String(w["id"])
		var li := state(session, slot)
		var qid := String((li["works"][id] as Dictionary).get("quest", quest_id(id)))
		li["works"][id] = {"state": "done", "tick": now(session), "end": end_id}
		if not planted_forget:
			mark(session, slot, "done:" + id)
			mark(session, slot, "end:" + end_id)
			apply(session, slot, e)
		var ql: Variant = session.get(&"quest_log")
		if ql is PlayerQuestLog:
			(ql as PlayerQuestLog).complete_quest(slot, qid, now(session), String(e.get("outcome", e.get("line", ""))))
		return {"ok": true, "work": id, "end": end_id, "line": String(e.get("line", ""))}
	return {"ok": false, "error": "not here"}


## Gathering at a site: {"good", "count", "minutes", "per_day", ...} (ThemeSites `gather`). What is left there today.
static func left_today(session: Object, slot: int, site_id: String, per_day: int) -> int:
	var t: Dictionary = (state(session, slot).get("taken", {}) as Dictionary).get(site_id, {})
	var same := not t.is_empty() and mornings(int(t.get("tick", 0)), now(session)) < 1
	return maxi(0, per_day - (int(t.get("n", 0)) if same else 0))


static func note_taken(session: Object, slot: int, site_id: String, per_day: int) -> void:
	var li := state(session, slot)
	var n := per_day - left_today(session, slot, site_id, per_day) + 1
	li["taken"][site_id] = {"tick": now(session), "n": n}


## The goal line of the slot's days here: the work in hand (its journal entry says the same), else the first goal row
## that holds. "" when the theme writes none.
static func goal_for(host: Object, slot: int) -> String:
	var s: Variant = host.get(&"session") if host != null else null
	var d := doc()
	if d.is_empty() or not (s is Object):
		return ""
	for g: Dictionary in d.get("goals", []):
		if holds(s, slot, g.get("when")):
			return String(g.get("text", ""))
	return ""


## The journal's objective of the work in hand follows what the slot carries.
static func sync_objective(session: Object, slot: int) -> void:
	var w := in_hand(session, slot)
	var ql: Variant = session.get(&"quest_log") if session != null else null
	if w.is_empty() or not (ql is PlayerQuestLog):
		return
	var need: Dictionary = w.get("need", {})
	var l := _ledger(session)
	var have := int(floorf(l.carried(slot, String(need.get("good", ""))) + 0.001)) if l != null and not need.is_empty() else 0
	var t := String(w.get("ready", w.get("objective", ""))) if carries(session, slot, w) else String(w.get("objective", ""))
	t = t.replace("{have}", str(mini(have, int(need.get("count", 0))))).replace("{count}", str(int(need.get("count", 0))))
	(ql as PlayerQuestLog).set_objective(slot, String((state(session, slot)["works"][String(w["id"])] as Dictionary).get("quest", quest_id(String(w["id"])))), t)


## What `key` (a townsman) brings up: something the slot did, once each, or else something of his own day ("" when there is
## nothing new). `keep`: only look.
static func mention(session: Object, slot: int, key: String, keep := false) -> String:
	if planted_forget:
		return ""
	var li := state(session, slot)
	if li.is_empty():
		return ""
	if not (li.get("said") is Dictionary):
		li["said"] = {}
	var today := mornings(0, now(session))
	var d := doc()
	var lists: Array = [["", d.get("mentions", [])], ["chat:", d.get("chat", [])]]
	if int((li["said"] as Dictionary).get(key, -1)) == today:      # he has said his piece about it: now his own day
		lists.reverse()
	for l: Array in lists:
		var r := _tell(session, slot, key, l[1], String(l[0]))
		if r.is_empty():
			continue
		if not keep:
			li["told"][r.told] = now(session)
			hear(session, slot, String(r.text))
			if String(l[0]) == "":
				li["said"][key] = today
		return String(r.text)
	return ""


## The first row of `rows` that `key` may tell now: {text, told}.
static func _tell(session: Object, slot: int, key: String, rows: Array, prefix: String) -> Dictionary:
	var told: Dictionary = state(session, slot).get("told", {})
	for m: Dictionary in rows:
		var tid := "%s%s|%s" % [prefix, String(m.get("id", "")), key]
		if not _speaks(m, key) or (told.has(tid) and (prefix == "" or mornings(int(told[tid]), now(session)) < CHAT_AGAIN)) \
				or not holds(session, slot, m.get("when")):
			continue
		var t := unheard(session, slot, (m.get("own", {}) as Dictionary).get(key, ""))
		if t == "":
			t = unheard(session, slot, m.get("text", ""), absi(key.hash()))
		if t != "":
			return {"text": fill(session, slot, t), "told": tid}
	return {}


## The same, called across the camp (a bark): a row's short words, none heard today. bark_said counts it once it was heard.
static func bark(session: Object, slot: int, key: String, max_chars: int) -> String:
	if planted_forget:
		return ""
	var d := doc()
	for m: Dictionary in (d.get("mentions", []) as Array) + (d.get("chat", []) as Array):
		if not m.has("bark") or not _speaks(m, key) or not holds(session, slot, m.get("when")):
			continue
		var t := unheard(session, slot, m["bark"], absi(key.hash()))
		if t != "" and t.length() <= max_chars:
			return t
	return ""


static func bark_said(session: Object, slot: int, line: String) -> void:
	if not doc().is_empty():
		hear(session, slot, line)


## A talk under a theme with a town of its own: of the dialogue service's lines and rows only the kinds and topics the
## theme offers stay (ThemeTown.offers "line:<kind>", "talk_row:<id>"), and the theme's own questions for this person
## stand first. Any other theme: `resp` as it came.
static func decorate_talk(session: Object, slot: int, key: String, resp: Dictionary) -> Dictionary:
	if not ThemeTown.on():
		return resp
	var out := resp
	out["lines"] = (resp.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return ThemeTown.offers("line:" + String(l.get("kind", ""))))
	out["lines"] = _once(session, slot, key, out["lines"])
	if (out["lines"] as Array).is_empty() and not (resp.get("lines", []) as Array).is_empty():
		var q := unheard(session, slot, doc().get("quiet", []), absi(key.hash()))
		if q != "":
			hear(session, slot, q)
			out["lines"] = [{"who": int(resp.get("npc", 0)), "text": q, "kind": "life", "once": true}]
	var menu: Array = []
	if not bool(resp.get("closed", false)):
		for t: Dictionary in doc().get("talk", []):
			if _speaks(t, key) and holds(session, slot, t.get("when")) and unheard(session, slot, t.get("says", [])) != "":
				menu.append({"id": TALK_PREFIX + String(t["id"]), "label": String(t.get("ask", ""))})
	for m: Dictionary in resp.get("menu", []):
		if not String(m.get("id", "")).begins_with(TALK_PREFIX) and ThemeTown.offers("talk_row:" + String(m.get("id", ""))):
			menu.append(m)
	out["menu"] = menu
	return out


## Of a talk's lines, the greetings and partings two people would say word for word on one day are said once.
static func _once(session: Object, slot: int, key: String, lines: Array) -> Array:
	var out: Array = []
	for l: Dictionary in lines:
		if String(l.get("kind", "")) in ["greet", "farewell"] and not l.has("once"):
			for g: Dictionary in doc().get("greet", []) if String(l["kind"]) == "greet" else []:
				var own := unheard(session, slot, g.get("text", []), absi((key + str(mornings(0, now(session)))).hash())) if holds(session, slot, g.get("when")) else ""
				if own != "":
					l["text"] = own
					break
			if heard(session, slot, String(l.get("text", ""))):
				continue
			hear(session, slot, String(l.get("text", "")))
			l["once"] = true               # the same reply decorated again is not a second saying
		out.append(l)
	return out


static func _speaks(row: Dictionary, key: String) -> bool:
	var who: Array = row.get("who", [])
	return (who.is_empty() or who.has(key)) and not (row.get("not_who", []) as Array).has(key)


static func answer(session: Object, slot: int, key: String, choice: String, npc: int) -> Array:
	var id := choice.trim_prefix(TALK_PREFIX)
	for t: Dictionary in doc().get("talk", []):
		if String(t.get("id", "")) != id or not _speaks(t, key):
			continue
		var says: Array = t.get("says", [])
		if says.is_empty():
			break
		var told: Dictionary = state(session, slot).get("told", {})
		var k := "talk:%s|%s" % [id, key]
		var n := int(told.get(k, 0))
		var t2 := unheard(session, slot, says, n)
		if t2 == "":
			break
		told[k] = n + 1
		hear(session, slot, t2)
		mark(session, slot, "asked:" + id)
		return [{"who": npc, "text": fill(session, slot, t2), "kind": "life"}]
	return []


## The card a new journey opens with here, in the shape ValleyOrientation.way_words gives ({} when the theme has none).
static func arrival(host: Object) -> Dictionary:
	var a: Dictionary = doc().get("arrival", {})
	if a.is_empty():
		return {}
	var s: Variant = host.get(&"session") if host != null else null
	var j: Variant = (s as Object).get(&"journey") if s is Object else null
	var bg: Dictionary = (j as Dictionary).get("background", {}) if j is Dictionary and (j as Dictionary).get("background") is Dictionary else {}
	var nm := String(bg.get("character_name", ""))
	return {"title": String(a.get("title", "")), "body": String(a.get("body", "")).replace("{name}", nm if nm != "" else String(a.get("nobody", ""))),
		"told": String(a.get("act", "")), "told_hint": String(a.get("hint", ""))}
