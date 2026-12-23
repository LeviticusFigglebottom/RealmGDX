class_name ThemeLife
extends RefCounted
## The days a player spends among the active theme's own people (B5, generic: no theme, person or good is named here).
## ThemeSites shows the places; this decides what each offers now, what the player has done there, and what is said
## about it afterwards. Everything comes from the theme's `quests/work.json`:
##
##   "works": [{"id", "giver": <site id>, "when": COND, "repeat": bool, "title", "ask" (the giver's words), "accept"
##              (the button), "taken", "need": {"good", "count"}, "objective", "ready" (the goal once it is carried),
##              "ends": [{"id", "at": <site id>, "when": COND, "text" (button), "hint", "take": {good: n},
##                        "give": {good: n}, "flags": [..], "line" (what is said), "outcome" (the journal's last word)}]}]
##       A work with more than one end is a choice; its flags are the consequence other rows wait for.
##   "goals": [{"id", "text", "when": COND}]     the one goal line while no work is in hand; the first that holds
##   "mentions": [{"id", "when": COND, "text", "who": [resident keys]}]   what townsfolk bring up when talked to and
##       call across the camp; one a conversation, each person telling the one he has not told yet
##
##   "talk": [{"id", "who": [resident keys], "when": COND, "ask", "says": [line, ...]}]   questions people can be asked, with
##       their own answers; each time asked, the next answer
##
##   "arrival": {"title", "body", "act", "hint"}   the card a new journey opens with ({name}: the hero)
##
## COND: {"has": [flags], "not": [flags], "days": {flag: n}, "until": {flag: n}}: `days` holds once the flag is n mornings
## old, `until` as long as it is not (or not set at all). Flags set by themselves:
## "met:<site>", "ate", "slept", "traded", "taken:<work>", "done:<work>", "end:<end>", "gathered:<good>".
## Per slot, on ThemeSitesLedger's state (PLYR `theme_sites`, key `life`: {"flags": {flag: tick}, "last": {flag: tick},
## "works": {id: {"state", "tick"}}, "told": {..}, "taken": {site: {"day", "n"}}}); a taken work is an entry of the
## player's journal too, so the journal, the goal line and Continue keep it. No RNG.

const DOC := "quests/work.json"
const QUEST_PREFIX := "work_"
const QUEST_KIND := "clan_work"
const TALK_PREFIX := "own:"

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
	var fl: Dictionary = state(session, slot).get("flags", {})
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


## The work `site_id`'s keeper asks for now ({} when none).
static func asked_at(session: Object, slot: int, site_id: String) -> Dictionary:
	if not in_hand(session, slot).is_empty():
		return {}
	for w: Dictionary in works():
		if String(w.get("giver", "")) != site_id or not holds(session, slot, w.get("when")):
			continue
		var id := String(w["id"])
		if work_state(session, slot, id) == "done":
			var at := int((state(session, slot)["works"][id] as Dictionary).get("tick", 0))
			if not bool(w.get("repeat", false)) or mornings(at, now(session)) < 1:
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
		return String(e.get("at", "")) == site_id and holds(session, slot, e.get("when")))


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
			for f: Variant in e.get("flags", []):
				mark(session, slot, String(f))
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


## What `key` (a townsman) brings up about what the slot did, once each ("" when nothing new). `keep`: only look.
static func mention(session: Object, slot: int, key: String, keep := false) -> String:
	if planted_forget:
		return ""
	var told: Dictionary = state(session, slot).get("told", {})
	for m: Dictionary in doc().get("mentions", []):
		var who: Array = m.get("who", [])
		var tid := "%s|%s" % [String(m.get("id", "")), key]
		if told.has(tid) or (not who.is_empty() and not who.has(key)) or not holds(session, slot, m.get("when")):
			continue
		if not keep:
			told[tid] = now(session)
		return String(m.get("text", ""))
	return ""


## The same, called across the camp (a bark): the row's short words, without counting it as told to the player's face.
static func bark(session: Object, slot: int, key: String, max_chars: int) -> String:
	if planted_forget:
		return ""
	for m: Dictionary in doc().get("mentions", []):
		var who: Array = m.get("who", [])
		var t := String(m.get("bark", ""))
		if t != "" and t.length() <= max_chars and (who.is_empty() or who.has(key)) and holds(session, slot, m.get("when")):
			return t
	return ""


## A talk under a theme with a town of its own: of the dialogue service's lines and rows only the kinds and topics the
## theme offers stay (ThemeTown.offers "line:<kind>", "talk_row:<id>"), and the theme's own questions for this person
## stand first. Any other theme: `resp` as it came.
static func decorate_talk(session: Object, slot: int, key: String, resp: Dictionary) -> Dictionary:
	if not ThemeTown.on():
		return resp
	var out := resp
	out["lines"] = (resp.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return ThemeTown.offers("line:" + String(l.get("kind", ""))))
	var menu: Array = []
	if not bool(resp.get("closed", false)):
		for t: Dictionary in doc().get("talk", []):
			if _speaks(t, key) and holds(session, slot, t.get("when")):
				menu.append({"id": TALK_PREFIX + String(t["id"]), "label": String(t.get("ask", ""))})
	for m: Dictionary in resp.get("menu", []):
		if not String(m.get("id", "")).begins_with(TALK_PREFIX) and ThemeTown.offers("talk_row:" + String(m.get("id", ""))):
			menu.append(m)
	out["menu"] = menu
	return out


static func _speaks(row: Dictionary, key: String) -> bool:
	var who: Array = row.get("who", [])
	return who.is_empty() or who.has(key)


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
		told[k] = n + 1
		mark(session, slot, "asked:" + id)
		return [{"who": npc, "text": String(says[n % says.size()]), "kind": "life"}]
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
