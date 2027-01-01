class_name TownSights
extends RefCounted
## Cloud PR (QA AUDIT_8, "one town three times"): what stands in the town's square because of the world it lies in, and the one
## custom a stranger can take part in. The world's own facts choose the kit (TownWorld: who rules, how, what walks by night), never
## a preset's name; what is written there is the Chronicle's own history (the ruler, the lost, the league, the towns round about).
## Data: data/themes/<theme>/towns/sights.json, the first kit whose `need` holds. A kit, once chosen for a town, stays: stone does
## not leave when a realm falls, only its words change. A line of text whose facts are not known here is not said.
##
## Kept per player slot in WildEncounterLog's record, key "sights" (plain ints and texts, saved with it):
##   fell (the evening he was beaten down in the dark), fell_said (what has told him of it): in a hungry land only;
##   logs (how many he owes the fire for it), logs_day (the last evening reckoned), logs_said (told of the debt), missed (evenings told of);
##   {town: settlement id as text (it is larger than JSON holds whole), kit: id, lost: [names, newest first], lost_n, raids, day (the last day he took part or -1),
##    times, did (the choice of that day), tied, been, owed {topic, day}, won, read {thing: times read}}
## Pure reads and that record; the valley's side is ValleyTownSights.

const _JourneyStart = preload("res://scenes/valley/journey_start.gd")
const FALL_DAYS := 3                  # so long the town still speaks of the night it was one short
const JK := preload("res://core/journey_knobs.gd")
const SUB := "towns/sights.json"
const KEY := "sights"
const DAY := 1440
const CART_DAY_VOX := 7600.0       # what a cart makes in a day (Chronicle caravans, 400 voxels an hour, with its nights)
const EK_FOUNDED := 1              # chronicle/src/core_tokens.h
const EK_MISSING := 62             # EK_MISSING_PRESUMED_DEAD
const EK_RAID := 88                # EK_MONSTER_RAID
const HISTORY_MIN := 0.24          # both are recorded at 0.25 and more
const HISTORY_EVENTS := 150000     # the newest of the log, read once in a journey, behind the loading veil (a second at most)
const SALT := 0x53494748           # "SIGH"

static var _name_in: RegEx = null


static func doc() -> Dictionary:
	return ThemeData.table(SUB)


static func word(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func kit_row(id: String) -> Dictionary:
	for k: Dictionary in doc().get("kits", []):
		if String(k["id"]) == id:
			return k
	return {}


## Does the world `w` (TownWorld.facts) meet `need`? A value is one of a list, a truth, or {min} / {max}.
static func meets(need: Dictionary, w: Dictionary) -> bool:
	for k: String in need:
		var want: Variant = need[k]
		var is_v: Variant = w.get(k)
		if is_v == null:
			return false
		if want is Dictionary:
			if float(is_v) < float((want as Dictionary).get("min", -INF)) or float(is_v) > float((want as Dictionary).get("max", INF)):
				return false
		elif want is Array:
			if not (want as Array).has(String(is_v)):
				return false
		elif bool(is_v) != bool(want):
			return false
	return true


## The kit a world's square has, "" for a world with nothing marked about it.
static func kit_for(w: Dictionary) -> String:
	if w.is_empty():
		return ""
	for k: Dictionary in doc().get("kits", []):
		if meets(k["need"], w):
			return String(k["id"])
	return ""


static func today(session: Object) -> int:
	return int(session.get(&"chronicle").call(&"get_tick")) / DAY


## The slot's record for the town he is in, made on first use ({} without a living Chronicle).
static func record(session: Object, slot: int) -> Dictionary:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	if not (ch is Object) or not is_instance_valid(ch) or not (ch as Object).has_method(&"get_realms") or not (ch as Object).has_method(&"events_since"):
		return {}
	var st := WildEncounterLog.of(session).slot(slot)
	var sid := int(session.get(&"active_settlement_id"))
	var have: Variant = st.get(KEY)
	if have is Dictionary and String((have as Dictionary).get("town", "")) == str(sid):
		return have
	var kit := kit_for(TownWorld.of_session(session))
	var r := {"town": str(sid), "kit": kit, "lost": [], "lost_n": 0, "raids": 0, "day": -1, "times": 0, "did": "", "tied": false, "been": false, "owed": {}, "won": 0, "read": {}}
	if bool(kit_row(kit).get("history", false)):
		r.merge(history(ch, sid), true)
	st[KEY] = r
	return r


## Who went from this town and did not come home, by name, and how often the wild came down on it: the Chronicle's own events.
static func history(ch: Object, sid: int) -> Dictionary:
	if _name_in == null:
		_name_in = RegEx.create_from_string("^\\S+\\s+(.+?) is presumed lost")
	var lost: Array = []
	var here := {}                                # the Chronicle keeps who is given up for lost alive: nobody on a board walks past it
	if ch.has_method(&"get_notables"):
		for n: Dictionary in _JourneyStart.settlement_residents(ch, sid, 0):
			here[String(n.get("name", ""))] = true
	var raids := 0
	for ev: Dictionary in ch.call(&"events_since", maxi(0, int(ch.call(&"event_count")) - HISTORY_EVENTS), HISTORY_MIN, false):
		if int(ev.get("place", 0)) != sid:
			continue
		if int(ev["kind"]) == EK_RAID:
			raids += 1
		elif int(ev["kind"]) == EK_MISSING:
			var m := _name_in.search(String(ev.get("text", "")))
			if m != null and not lost.has(m.get_string(1)) and not here.has(m.get_string(1)):      # one may be given up for lost twice
				lost.push_front(m.get_string(1))
	return {"lost": lost.slice(0, 6), "lost_n": lost.size(), "raids": raids}


## A count as people remember it: "seven", "some thirty", "some four hundred".
static func about(n: int) -> String:
	if n < TownWorld.NUMBERS.size() - 1:
		return number(n)
	var tens: Array = (doc().get("words", {}) as Dictionary).get("tens", [])
	var k := roundi(n / 10.0)
	if n >= 95:
		k = roundi(n / 100.0)
		return word("some_hundred") if k <= 1 else word("some_hundreds").replace("{n}", number(k))
	return word("some").replace("{n}", String(tens[k]))


## The words of a thing for one who reads it now: in the first hour, the first time, those with few names ("first"); the whole
## of it when he looks again, or later (the owner's limit on new names, data/ui/first_hour.json).
static func words_for(rec: Dictionary, row: Dictionary, first_hour: bool) -> Array:
	return row["first"] if first_hour and row.has("first") and int((rec.get("read", {}) as Dictionary).get(String(row["id"]), 0)) <= 1 else row.get("body", [])


## How the town's own story `row` answers to ended ("" while it has not): the story engine's shared mark.
static func ended(session: Object, row: Dictionary) -> String:
	var st: Dictionary = row.get("story", {})
	var e := StoryEngine.of(session) if not st.is_empty() and session != null and session.get(&"game_session") != null else null
	return String(e.marks.get(String(st["line"]) + ".ending", "")) if e != null else ""


## What `below` ({job, said: {state: words}}) says of a way down's work as it stands (WaysDown.seen_state), "" when it has nothing.
static func below_words(session: Object, slot: int, below: Dictionary) -> String:
	if below.is_empty() or session == null:
		return ""
	var id := String(below["job"])
	var now := WaysDown.seen_state(session, slot, id)
	var t := String((below["said"] as Dictionary).get(now, (below["said"] as Dictionary).get(now.trim_suffix(":next"), "")))
	return WaysDown.say(session, id, t, slot) if t != "" else ""


## Is it still there? A thing the story used up goes with its end.
static func stands(session: Object, row: Dictionary) -> bool:
	return not bool((row.get("story", {}) as Dictionary).get("gone", false)) or ended(session, row) == ""


static func number(n: int) -> String:
	return String(TownWorld.NUMBERS[n]) if n >= 1 and n < TownWorld.NUMBERS.size() - 1 else str(n)


## Everything the words may ask for; what is not known here has no key.
static func args_of(session: Object, slot: int) -> Dictionary:
	var rec := record(session, slot)
	if rec.is_empty():
		return {}
	var ch: Object = session.get(&"chronicle")
	var sid := int(String(rec["town"]))
	var out := {"town": String(session.call(&"settlement_name"))}
	var home := {}
	var towns: Array = ch.call(&"get_settlements")
	for t: Dictionary in towns:
		if int(t["id"]) == sid:
			home = t
	if home.is_empty():
		return out
	var realms := {}
	for r: Dictionary in ch.call(&"get_realms"):
		if bool(r.get("alive", false)) and int(r.get("settlements", 0)) > 0:
			realms[int(r["id"])] = r
	var owner := int(home.get("owner", 0))
	out.merge({"people": str(int(home["population"])), "food_days": str(roundi(float(home.get("food_days", 0.0)))), "garrison": str(int(home.get("garrison", 0))),
		"all_towns": str(towns.filter(func(t: Dictionary) -> bool: return int(t.get("ruined", 0)) == 0).size()), "realms": number(realms.size())})
	if realms.has(owner):
		var r: Dictionary = realms[owner]
		out["realm"] = String(r["name"])
		out["held"] = str(int(r["settlements"]))
		if String(r.get("leader_name", "")) != "":
			out["ruler"] = String(r["leader_name"])
		if int(r.get("capital", 0)) == sid:
			out["seat"] = out["town"]
		var foes: Array = r.get("at_war_with", [])
		if not foes.is_empty() and realms.has(int(foes[0])):
			out["enemy"] = String(realms[int(foes[0])]["name"])
		var k := 0
		for p: Variant in r.get("pacts", []):
			if realms.has(int(p)) and k < 3:
				k += 1
				out["league_%d" % k] = String(realms[int(p)]["name"])
		var years := (int(ch.call(&"get_tick")) / DAY) / TownFalls.DAYS_PER_YEAR - int(r.get("founded_year", 0))
		if years > 0:
			out["realm_years"] = str(years)
		var pol: Dictionary = ch.call(&"get_realm_policy", owner) if ch.has_method(&"get_realm_policy") else {}
		if pol.has("tax_rate"):
			out["tax"] = str(roundi(float(pol["tax_rate"]) * 100.0))
	for f: Dictionary in ch.call(&"get_fates", sid, 60 * TownFalls.DAYS_PER_YEAR) if ch.has_method(&"get_fates") else []:
		if String(f["what"]) != "fallen" and int(f.get("realm", 0)) == owner and String(f.get("old_ruler_name", "")) != "" and String(f.get("ruler_name", "")) == String(out.get("ruler", "?")) and not out.has("old_ruler"):
			out["old_ruler"] = String(f["old_ruler_name"])
			out["rules_since"] = TownFalls.ago(int(f["days"]))
		elif String(f["what"]) == "fallen" and String(f.get("realm_name", "")) != "" and not out.has("dead_realm"):
			out["dead_realm"] = String(f["realm_name"])
			if String(f.get("old_ruler_name", "")) != "":
				out["dead_ruler"] = String(f["old_ruler_name"])
			out["dead_since"] = TownFalls.ago(int(f["days"]))
	_towns_round(out, towns, home, realms, owner)
	var fell := TownFalls.top(session)
	for k: String in fell:
		if k != "fell_here":
			out[k] = String(fell[k])
	var w := TownWorld._quarrel(session)
	if String(w.get("quarrel_a", "")) != "" and String(w.get("quarrel_b", "")) != "":
		out["quarrel_a"] = String(w["quarrel_a"])
		out["quarrel_b"] = String(w["quarrel_b"])
	_trade(out, ch, sid, towns, home)
	if int(rec["raids"]) > 0:
		out["raids"] = about(int(rec["raids"]))
	if int(rec["lost_n"]) > 1:
		out["lost_n"] = number(int(rec["lost_n"]))
	for i in (rec["lost"] as Array).size():
		out["lost_%d" % (i + 1)] = String(rec["lost"][i])
	return out


static func way(from: Dictionary, to: Dictionary) -> String:
	var d := Vector2(float(int(to["x"]) - int(from["x"])), float(int(to["z"]) - int(from["z"])))
	var a := rad_to_deg(atan2(d.x, -d.y))           # 0 is north, to -z
	return String(((doc().get("words", {}) as Dictionary).get("winds", []) as Array)[posmod(roundi(a / 45.0), 8)])


static func days_said(vox: float) -> String:
	var n := maxi(1, roundi(vox / CART_DAY_VOX))
	return word("day_one") if n == 1 else word("days").replace("{n}", number(n))


static func _towns_round(out: Dictionary, towns: Array, home: Dictionary, realms: Dictionary, owner: int) -> void:
	var rows: Array = []
	for t: Dictionary in towns:
		if t == home or int(t.get("ruined", 0)) != 0:
			continue
		rows.append([Vector2(float(int(t["x"]) - int(home["x"])), float(int(t["z"]) - int(home["z"]))).length(), int(t["id"]), t])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	for i in mini(5, rows.size()):
		out["near_%d" % (i + 1)] = String(rows[i][2]["name"])
		out["near_%d_days" % (i + 1)] = days_said(rows[i][0])
		out["near_%d_way" % (i + 1)] = way(home, rows[i][2])
	for r: Array in rows:
		var o := int(r[2].get("owner", 0))
		if o != owner and realms.has(o):
			out["foreign_town"] = String(r[2]["name"])
			out["foreign_realm"] = String(realms[o]["name"])
			out["foreign_days"] = days_said(r[0])
			out["foreign_way"] = way(home, r[2])
			break


## What is cheap and what is dear here against its usual price, and a cart that came or is coming.
static func _trade(out: Dictionary, ch: Object, sid: int, towns: Array, home: Dictionary) -> void:
	var goods: Dictionary = doc().get("goods", {})
	if ch.has_method(&"get_settlement_prices"):
		var lo := INF
		var hi := -INF
		for g: Dictionary in (ch.call(&"get_settlement_prices", sid) as Dictionary).get("goods", []):
			var id := String(g.get("theme_id", ""))
			if not goods.has(id):
				continue
			var r := float(g["price"]) / maxf(0.001, float(g["base"]))
			if r < lo:
				lo = r
				out["cheap"] = String(goods[id])
			if r > hi:
				hi = r
				out["dear"] = String(goods[id])
		if out.get("cheap", "") == out.get("dear", ""):
			out.erase("cheap")
			out.erase("dear")
	if not ch.has_method(&"get_active_caravans"):
		return
	var by := {}
	for t: Dictionary in towns:
		by[int(t["id"])] = t
	var best := {}
	var load := ""
	for c: Dictionary in ch.call(&"get_active_caravans"):
		var other := int(c.get("destination", 0)) if int(c.get("origin", 0)) == sid else int(c.get("origin", 0))
		if not sid in [int(c.get("origin", 0)), int(c.get("destination", 0))] or other == sid or not by.has(other) or (not best.is_empty() and int(c["id"]) > int(best["id"])):
			continue
		var most := 0.0
		var what := ""
		var man: Dictionary = c.get("cargo_manifest", {})
		for g: Variant in man:
			if float(man[g]) > most and goods.has(String(g)):
				most = float(man[g])
				what = String(goods[String(g)])
		if what != "":
			best = c
			load = what
			out["wares_town"] = String(by[other]["name"])
			out["wares_days"] = days_said(Vector2(float(int(by[other]["x"]) - int(home["x"])), float(int(by[other]["z"]) - int(home["z"]))).length())
	if load != "":
		out["wares"] = load


## The lines of `lines` whose every {fact} is known, filled; a line may be {need: {fact: value}, text}.
static func say(lines: Variant, args: Dictionary) -> String:
	var out: PackedStringArray = []
	for l: Variant in (lines as Array if lines is Array else [lines]):
		var t := WaysDown.begin_well(String(l), args)
		if not t.contains("{"):
			out.append(t)
	return " ".join(out)


# ------------------------------------------------------------------ the custom

static func custom(rec: Dictionary) -> Dictionary:
	return kit_row(String(rec.get("kit", ""))).get("custom", {})


## How it stands with his part in the custom: "open", "done" (today, or for good), "tied" (his knot waits for him), "home" (he
## has been below since and may undo it).
static func state(rec: Dictionary, day: int) -> String:
	var c := custom(rec)
	match String(c.get("rhythm", "")):
		"once":
			return "done" if int(rec["times"]) > 0 else "open"
		"below":
			return ("home" if bool(rec["been"]) else "tied") if bool(rec["tied"]) else "open"
	return "done" if int(rec["day"]) == day or not (rec.get("owed", {}) as Dictionary).is_empty() else "open"


## What a thing or its keeper says on a later day to one who took part: by what he did last (`again`, "" for whatever it was);
## [] on the first day, or where nothing is remembered.
static func again(rec: Dictionary, row: Dictionary, day: int) -> Array:
	if int(rec["times"]) <= 0 or not (rec.get("owed", {}) as Dictionary).is_empty() or int(rec["day"]) == day and not bool(row.get("at_once", false)):
		return []
	var by: Dictionary = row.get("again", {})
	return by.get(String(rec["did"]), by.get("", []))


## He was beaten down in the dark of a land that counts its people at dusk: they were one short that night, and it was he.
static func he_fell(session: Object, slot: int, hour: float) -> void:
	var rec := record(session, slot) if session != null else {}
	if not rec.is_empty() and custom_kit_has_fall(rec) and HungryNight.is_dark(hour):
		rec["fell"] = today(session) - int(hour < 12.0)       # the evening the night began on
		rec["fell_said"] = ""
		var o := debt_terms(rec)
		if not o.is_empty():                                  # and he owes the fire for it: a log an evening, never more than these
			rec.merge({"logs": int(o["evenings"]), "logs_day": int(rec["fell"]), "logs_said": false, "missed": 0}, true)


static func custom_kit_has_fall(rec: Dictionary) -> bool:
	return not (kit_row(String(rec.get("kit", ""))).get("fall", {}) as Dictionary).is_empty()


# ------------------------------------------------------------------ the log owed

## The lead's order of 30 December: to be beaten down after dark in a hungry land costs something, is said to him plainly, can
## always be paid, and never grows: a log for each of three evenings (kit `fall.owes`: evenings, cost each, minutes to fetch one).
## An evening he lets go by is told to him, as often as there were evenings; the log stays owed and may be laid on any later day.
static func debt_terms(rec: Dictionary) -> Dictionary:
	return (kit_row(String(rec.get("kit", ""))).get("fall", {}) as Dictionary).get("owes", {})


static func owes(rec: Dictionary) -> int:
	return int(rec.get("logs", 0))


## The facts a word about the debt may use.
static func debt_args(rec: Dictionary, args: Dictionary) -> Dictionary:
	var o := debt_terms(rec)
	if not o.is_empty():
		args["owe"] = String((o["said"] as Array)[clampi(owes(rec), 0, (o["said"] as Array).size() - 1)])
		args["log_cost"] = VoiceWords.money(int(o["cost"]))
	return args


## The evening that went by without his log ({title, text}), each once; {} otherwise.
static func missed_due(session: Object, slot: int) -> Dictionary:
	var rec := record(session, slot)
	if rec.is_empty() or owes(rec) <= 0 or not bool(rec.get("logs_said", false)):
		return {}
	var last := today(session) - 1                            # the last evening that is over
	if last <= int(rec["logs_day"]):
		return {}
	var gone := range(int(rec["logs_day"]) + 1, last + 1).any(func(d: int) -> bool: return d != int(rec["day"]))
	rec["logs_day"] = last
	var o := debt_terms(rec)
	var n := int(rec.get("missed", 0))
	if not gone or n >= (o["missed"] as Array).size():
		return {}
	rec["missed"] = n + 1
	var args := debt_args(rec, args_of(session, slot))
	return {"title": say(String(o["title"]), args), "text": say((o["missed"] as Array)[n], args)}


## The ways to lay what he owes, [] when he owes nothing or has laid today's: {id, text, hint, cost, enabled}.
static func debt_choices(rec: Dictionary, day: int, purse: int, hour: float, args: Dictionary) -> Array:
	var o := debt_terms(rec)
	var n := owes(rec)
	if n <= 0 or o.is_empty() or int(rec["day"]) == day:
		return []
	debt_args(rec, args)
	var out: Array = []
	for c: Dictionary in o["choices"]:
		if bool(c.get("all", false)) and n < 2:
			continue
		var cost := int(o["cost"]) * (n if bool(c.get("all", false)) else 1) if not bool(c.get("fetch", false)) else 0
		out.append({"id": String(c["id"]), "text": say(String(c["text"]), args), "hint": VoiceWords.money(cost) if cost > 0 else say(String(c["hint"]), args),
			"cost": cost, "enabled": cost <= maxi(0, purse) if cost > 0 else not HungryNight.is_dark(hour)})
	return out


## He lays it: {ok, text, journal, cost, minutes, standing}.
static func lay_owed(session: Object, slot: int, id: String, purse: int, hour: float) -> Dictionary:
	var rec := record(session, slot)
	var args := args_of(session, slot) if not rec.is_empty() else {}
	for c: Dictionary in debt_choices(rec, today(session), purse, hour, args) if not rec.is_empty() else []:
		if String(c["id"]) != id:
			continue
		if not bool(c["enabled"]):
			return {"ok": false, "text": word("too_poor") if int(c["cost"]) > 0 else String(c["hint"])}
		var o := debt_terms(rec)
		var way: Dictionary = (o["choices"] as Array).filter(func(x: Dictionary) -> bool: return String(x["id"]) == id)[0]
		rec["logs"] = 0 if bool(way.get("all", false)) else owes(rec) - 1
		rec["day"] = today(session)
		debt_args(rec, args)
		var clear := owes(rec) == 0
		return {"ok": true, "cost": int(c["cost"]), "pay": 0, "minutes": int(o["minutes"]) if bool(way.get("fetch", false)) else 0, "standing": float(o["standing"]) if clear else 0.0,
			"text": say(way["after"], args) + " " + say(o["clear"] if clear else o["left"], args), "journal": say(String(o["journal_clear" if clear else "journal"]), args)}
	return {"ok": false}


## What is said to him of the night itself ({title, text}): the debt as soon as he is on his feet, that they were one short on the
## morning after (both at once, when it is past midnight), each once; {} when there is nothing.
static func fall_due(session: Object, slot: int) -> Dictionary:
	var rec := record(session, slot)
	if rec.is_empty() or not rec.has("fell"):
		return {}
	var morning := today(session) > int(rec["fell"]) and not String(rec.get("fell_said", "")).contains("*")
	var debt := owes(rec) > 0 and not bool(rec.get("logs_said", true))
	if not morning and not debt:
		return {}
	var f: Dictionary = kit_row(String(rec["kit"])).get("fall", {})
	var o := debt_terms(rec)
	var args := debt_args(rec, args_of(session, slot))
	var text: Array = []
	if morning:
		rec["fell_said"] = String(rec.get("fell_said", "")) + "*"
		text.append_array(f["text"])
	if debt:
		rec["logs_said"] = true
		text.append_array(o["debt"] if morning else (o["now"] as Array) + (o["debt"] as Array))
	return {"title": say(String(o["title"] if debt else f["title"]), args), "text": say(text, args)}


## What `row` says of it to him who comes within FALL_DAYS, each thing once.
static func fall_words(session: Object, rec: Dictionary, row: Dictionary) -> Array:
	var id := String(row.get("id", ""))
	if not rec.has("fell") or not row.has("fell") or today(session) <= int(rec["fell"]) or today(session) > int(rec["fell"]) + FALL_DAYS or String(rec.get("fell_said", "")).contains(id + "|"):
		return []
	return row["fell"]


## He stands under the hills, or was there: a knot tied before may be undone.
static func went_below(session: Object, slot: int) -> void:
	var rec: Variant = WildEncounterLog.of(session).slot(slot).get(KEY) if session != null else null
	if rec is Dictionary and bool((rec as Dictionary).get("tied", false)):
		(rec as Dictionary)["been"] = true


## The choices open to him now.
static func choices(rec: Dictionary, day: int) -> Array:
	var st := state(rec, day)
	var c := custom(rec)
	return c.get("choices", []) if st == "open" else (c.get("home", []) if st == "home" else [])


## The answer the scales give today: which of `n` guesses is right.
static func right_guess(session: Object, slot: int, day: int, n: int) -> int:
	return RealmRng.draw_int_range(WildEncounters._seed(session), SALT ^ slot, RealmRng.STREAM_TRV_ENCOUNTER, day, 0, 0, n - 1)


## He does `id`: writes the record and returns {ok, text, journal, cost, pay, standing}. The purse and the realm's regard are the
## caller's to move; `purse` is what he has.
static func take(session: Object, slot: int, id: String, purse: int) -> Dictionary:
	var rec := record(session, slot)
	if rec.is_empty() or String(rec["kit"]) == "":
		return {"ok": false}
	var day := today(session)
	var c := custom(rec)
	for ch: Dictionary in choices(rec, day):
		if String(ch["id"]) != id:
			continue
		var cost := int(ch.get("cost", 0))
		if cost > maxi(0, purse):
			return {"ok": false, "text": word("too_poor")}
		var args := args_of(session, slot)
		var out := {"ok": true, "cost": cost, "pay": 0, "standing": float(ch.get("standing", 0.0)) if int(rec["times"]) < int(c.get("counts", 3)) else 0.0}
		var text: Variant = ch["after"]
		if ch.has("guess"):
			var hit := int(ch["guess"]) == right_guess(session, slot, day, (c["choices"] as Array).filter(func(x: Dictionary) -> bool: return x.has("guess")).size())
			text = c["hit"] if hit else c["miss"]
			if hit:
				out["pay"] = int(c.get("prize", 0))
				rec["won"] = int(rec["won"]) + 1
			args["answer"] = String((c["answers"] as Array)[right_guess(session, slot, day, (c["answers"] as Array).size())])
		if ch.has("reply"):
			rec["owed"] = {"topic": String(ch["reply"]), "day": day + int(c.get("reply_days", 3))}
		if String(c.get("rhythm", "")) == "below":
			rec["tied"] = state(rec, day) == "open"
			rec["been"] = false
		rec["day"] = day
		rec["times"] = int(rec["times"]) + 1
		rec["did"] = id
		out["text"] = say(text, args)
		var seen := below_words(session, slot, ch.get("after_below", {}))
		if seen != "":
			out["text"] = seen
		out["journal"] = say(ch.get("journal", ""), args)
		return out
	return {"ok": false}


## The answer that is due by today, {title, text}, once; {} otherwise.
static func answer_due(session: Object, slot: int) -> Dictionary:
	var rec := record(session, slot)
	var owed: Dictionary = rec.get("owed", {}) if not rec.is_empty() else {}
	if owed.is_empty() or today(session) < int(owed["day"]):
		return {}
	var c := custom(rec)
	rec["owed"] = {}
	var args := args_of(session, slot)
	return {"title": say(String(c.get("reply_title", "")), args), "text": say((c.get("replies", {}) as Dictionary).get(String(owed["topic"]), []), args)}
