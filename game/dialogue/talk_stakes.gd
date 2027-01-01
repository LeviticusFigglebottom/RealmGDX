class_name TalkStakes
extends RefCounted
## Persuasion, only where something is at stake: the hero wants a yes from somebody who can say no. Each stake is one row, in his own
## words, with the word for the REAL chance (DialogueService.odds) and the strongest reason for it. One try a day for each person and
## stake; the throw is fixed by journey, person, stake and day, so a save loaded again changes nothing.
##   bed    the innkeeper's price tonight        won: a quarter off (rate, asked by ValleyRegard.room_terms)
##   hear   somebody who cannot stand him        won: hears him out today (DialogueService.hearing)
##   fine   the guard who has come for him       won: half of it (fine, asked by ValleyDeeds.arrest_choice)
## Silence, the fourth, is the service's own (Bribe and Threaten about a crime seen); it gets its word of the odds here.
## Data: data/dialogue/talk_stakes.json. What was tried is TalkMenu's (`tries`), and saved with it.

const PATH := "dialogue/talk_stakes.json"
const PREFIX := "stake:"
const VERB := "charm"                  # every try is one of the hero's charm, and trains it
const NIGHT := 960                     # ticks a price for tonight holds
const WEIGHS := 4.0                    # of the sum: a reason smaller than this is none

static var _doc: Dictionary = {}
static var planted := ""               # tests only: "always" (a row for nothing), "dice" (thrown anew each time), "won", "lost", "word" (the odds are made up)


static func doc() -> Dictionary:
	if _doc.is_empty():
		var j: Variant = DataRoot.load_json(PATH)
		_doc = j if j is Dictionary else {"stakes": {}}
	return _doc


## What is at stake with this one now, of the kinds above.
static func open(tm: TalkMenu, ctx: Dictionary, offers: Array) -> Array:
	var ids := offers.map(func(r: Dictionary) -> String: return String(r["id"]))
	var out: Array = []
	if ids.has(FlagonRoom.TAKE) and ctx.get("session") != null and _bed_costs(ctx):
		out.append("bed")
	if ids.has("arrest:pay") and ctx.get("session") != null and ctx.get("world") != null and not bool((_talk(ctx).get("arrest", {}) as Dictionary).get("life", false)):
		out.append("fine")
	elif deaf(ctx):
		out.append("hear")
	if planted == "always":
		return ["hear"]
	return out.filter(func(k: String) -> bool: return tried(tm, ctx, k).is_empty())


## A bed he has for nothing is not haggled over.
static func _bed_costs(ctx: Dictionary) -> bool:
	var sf: Object = (ctx["session"] as Object).get(&"surfaces")
	return sf == null or int(sf.call(&"room_rate", FlagonRoom.INN_ID, int(ctx["slot"]))) > 0


## The service's record of the talk going on.
static func _talk(ctx: Dictionary) -> Dictionary:
	return ((ctx["svc"] as Object).get(&"sessions") as Dictionary).get("%d:%d" % [int(ctx["pid"]), int(ctx["npc"])], {})


## They cannot stand him, and have not agreed to hear him: he may ask them nothing. What they sell and what was agreed stays.
static func deaf(ctx: Dictionary) -> bool:
	return int(ctx["npc"]) > 0 and _hates(ctx) and not bool((ctx["svc"] as Object).call(&"hears", int(ctx["pid"]), int(ctx["npc"])))


static func _hates(ctx: Dictionary) -> bool:
	return int((ctx["store"] as Object).call(&"opinion", int(ctx["npc"]), int(ctx["pid"]))) / 10 <= -70


## The try of today: {day, ok, was, until}, or {}.
static func tried(tm: TalkMenu, ctx: Dictionary, kind: String) -> Dictionary:
	var t: Dictionary = tm.tries(int(ctx["slot"])).get(_key(ctx, kind), {})
	return t if not t.is_empty() and int(t["day"]) == TalkMenu._day(ctx) else {}


static func _key(ctx: Dictionary, kind: String) -> String:
	return "%s|%s" % [ctx.get("key", "") if String(ctx.get("key", "")) != "" else str(ctx["npc"]), kind]


static func rows(tm: TalkMenu, ctx: Dictionary, offers: Array) -> Array:
	return open(tm, ctx, offers).map(func(k: String) -> Dictionary: return {"id": PREFIX + k, "order": int(doc()["stakes"][k]["order"]), "at": 0, "group": "", "news": false,
		"label": ScreenWords.w("talk.menu.persuade", {"say": _pick(ctx, k, "say")}) + " " + odds_words(ctx, VERB)})


const ScreenWords := preload("res://ui/kit/screen_words.gd")


static func _pick(ctx: Dictionary, kind: String, list: String) -> String:
	var all: Array = doc()["stakes"][kind][list]
	return String(all[posmod(("%s|%s|%d" % [_key(ctx, kind), list, TalkMenu._day(ctx)]).hash(), all.size())])


## "[unlikely: she is honest]", from the same sum that decides.
static func odds_words(ctx: Dictionary, verb: String, silence := false) -> String:
	var o: Dictionary = (ctx["svc"] as Object).call(&"odds", int(ctx["pid"]), int(ctx["npc"]), verb, silence)
	var word := word_of(float(o["p"]))
	return "[%s: %s]" % [ScreenWords.w("talk.menu.odds_" + word), reason(ctx, word, o["terms"])]


static func word_of(p: float) -> String:
	if planted == "word":
		return "likely"
	for w: Array in doc()["odds"]:
		if roundi(p * 100.0) >= int(w[1]):
			return String(w[0])
	return "unlikely"


## The weightiest term of the sum that speaks for the word: for him when it is likely, against him when it is not.
static func reason(ctx: Dictionary, word: String, terms: Array) -> String:
	var said: Dictionary = doc()["reasons"]
	var best := ""
	var most := WEIGHS
	for t: Array in terms:
		var r: Dictionary = said.get(String(t[0]), {})
		if r.is_empty():
			continue
		var v := float(t[1]) - float(r["even"])
		var side := "for" if v > 0.0 else "against"
		if absf(v) < most or String(r[side]) == "" or (word == "likely" and v < 0.0) or (word == "unlikely" and v > 0.0):
			continue
		most = absf(v)
		best = String(r[side])
	if best == "":
		var first := not bool(((ctx["svc"] as Object).call(&"memory", int(ctx["pid"])) as Object).call(&"met_before", int(ctx["npc"]), TalkMenu._their_day(ctx)))
		best = String(doc()["nothing"]["first" if first else "known"])
	return best.format({"she": _she(ctx)})


static func _she(ctx: Dictionary) -> String:
	return ["she", "he", "they"][clampi(int(((ctx["store"] as Object).get(&"persons") as Dictionary)[int(ctx["npc"])].sex), 0, 2)]


# ------------------------------------------------------------------ the try

## The answer to a row of rows(): {lines, menu (what is offered now), closed}.
static func take(tm: TalkMenu, ctx: Dictionary, id: String, offers: Array) -> Dictionary:
	var kind := id.trim_prefix(PREFIX)
	if not open(tm, ctx, offers).has(kind):
		return {"lines": []}
	var svc: Object = ctx["svc"]
	var npc := int(ctx["npc"])
	var p := float((svc.call(&"odds", int(ctx["pid"]), npc, VERB) as Dictionary)["p"])
	var ok := throw(ctx, kind) < p
	svc.set(&"attitude_seq", int(svc.get(&"attitude_seq")) + 1)
	svc.set(&"last_attitude", {"seq": int(svc.get(&"attitude_seq")), "verb": VERB, "ok": ok, "npc": npc, "player": int(ctx["pid"]), "p": p, "stake": kind})
	var d: Dictionary = doc()["stakes"][kind]
	var t := {"day": TalkMenu._day(ctx), "ok": ok, "was": 0, "until": 0}
	var menu := offers.duplicate(true)
	var cost := 0
	var closed := false
	match kind:
		"bed":
			var sf: ValleySurfaces = (ctx["session"] as Object).get(&"surfaces")
			t["until"] = _now(ctx["session"]) + NIGHT
			tm.tries(int(ctx["slot"]))[_key(ctx, kind)] = t
			cost = sf.room_rate(FlagonRoom.INN_ID, int(ctx["slot"]))
			for r: Dictionary in menu:
				if String(r["id"]) == FlagonRoom.TAKE:
					r["label"] = FlagonRoom.take_label(cost, FlagonRoom.wake_at(posmod(int(ctx.get("now", _now(ctx["session"]))), 1440)))
		"fine":
			var dl: ValleyDeeds = (ctx["session"] as Object).get(&"deeds")
			t["was"] = int(dl.arrest_choice(int(ctx["slot"]), "open").get("fine", 0))          # (the sheet's, which the watch asks)
			t["cause"] = int(dl.arrest_goal(int(ctx["slot"])).get("cause", 0))
			tm.tries(int(ctx["slot"]))[_key(ctx, kind)] = t
			var r2 := dl.arrest_choice(int(ctx["slot"]), "open")
			cost = int(r2.get("fine", 0))
			menu = r2.get("menu", menu)
		"hear":
			tm.tries(int(ctx["slot"]))[_key(ctx, kind)] = t
			closed = not ok
			if ok:
				(svc.get(&"hearing") as Dictionary)["%d:%d" % [int(ctx["pid"]), npc]] = int(t["day"])
				menu = svc.call(&"resume", int(ctx["pid"]), npc)
	var words := {"cost": VoiceWords.money(cost), "Name": String((ctx["store"] as Object).call(&"first_name", npc))}
	words["cost"] = String(words["cost"])
	var line := _pick(ctx, kind, "won" if ok else "lost").format({"cost": String(words["cost"]).left(1).to_upper() + String(words["cost"]).substr(1)} if _starts(_pick(ctx, kind, "won" if ok else "lost")) else words)
	var lines: Array = [{"who": npc, "text": line, "kind": "attitude", "feel": "" if ok else "stern"}]
	var then := String(d["then_won" if ok else "then_lost"]).format(words)
	if then != "":
		lines.append({"who": 0, "text": then, "kind": "note"})
	return {"lines": lines, "menu": menu, "closed": closed}


## "{cost}" stands where a sentence begins.
static func _starts(t: String) -> bool:
	return t.begins_with("{cost}") or t.contains(". {cost}")


static var _thrown := 0      # tests only, the planted dice


## 0 to 1, the same however often it is asked.
static func throw(ctx: Dictionary, kind: String) -> float:
	if planted in ["won", "lost"]:
		return 0.0 if planted == "won" else 1.0
	if planted == "dice":                     # another throw each time he asks (by a count: the game rolls no dice of its own, raw_rng_lint)
		_thrown += 1
		return float(posmod(hash(["dice", _thrown]), 100000)) / 100000.0
	var s: Variant = ctx.get("session")
	var seed := int((s as Object).get(&"world_seed")) if s is Object and s != null else 1
	return float(posmod(hash([seed, _key(ctx, kind), TalkMenu._day(ctx)]), 100000)) / 100000.0


static func _now(session: Object) -> int:
	return int((session.get(&"chronicle") as Object).call(&"get_tick"))


# ------------------------------------------------------------------ what was won

static func _won(session: Object, slot: int, ends: String) -> Dictionary:
	if session == null or not session.has_meta(TalkMenu.META):
		return {}
	var all: Dictionary = (session.get_meta(TalkMenu.META) as TalkMenu).tries(slot)
	for k: String in all:
		if k.ends_with(ends) and bool(all[k]["ok"]):
			return all[k]
	return {}


## A night at the Flagon for whoever talked the price down tonight.
static func bed(session: Object, slot: int, rate: int) -> int:
	var t := _won(session, slot, "|bed")
	if t.is_empty() or _now(session) > int(t["until"]):
		return rate
	return maxi(1, rate - rate * int(doc()["stakes"]["bed"]["off_bp"]) / 10000)


## The fine for warrant `cause`: what he was let off stays off, what came on the sheet since is asked in full.
static func fine(session: Object, slot: int, cause: int, due: int) -> int:
	var t := _won(session, slot, "|fine")
	if t.is_empty() or int(t.get("cause", 0)) != cause:
		return due
	return maxi(1, due - mini(int(t["was"]), due) * int(doc()["stakes"]["fine"]["off_bp"]) / 10000)
