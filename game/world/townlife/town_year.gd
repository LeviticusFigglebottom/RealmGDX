class_name TownYear
extends RefCounted
## Cloud PR (SIM_CONTRACT 20.23, YEAR_TO_DAYS.md): the town's own year as its people tell it. Where a player lives the Chronicle reckons the
## town's households day by day and says so with three quiet events (somebody born, buried, or moved out into a house of their own, with
## a name). Here one of them a day comes into a greeting, unasked, by whoever he speaks with; each once. Words: data/themes/<theme>/towns/year.json.
## With a Chronicle that has no such events (an older library) nobody says anything. Kept: {last: the newest event told, day} in the story
## engine's slot ("year"). Reads only; the choice of words is the event's own number.

const SUB := "towns/year.json"
const BIRTH := 115                 # chronicle/src/core_tokens.h EK_TOWN_BIRTH, EK_TOWN_DEATH, EK_TOWN_HOUSE
const DEATH := 116
const HOUSE := 117
const WORKS := 118                # EK_TOWN_WORKS: what the crown's wages of the month are paid for
const WORK_KINDS := {1: "roofs", 2: "granary", 3: "well", 4: "road", 5: "bridge"}
const DONE_DAYS := 7               # so long after its last day one speaks of what is different
const FRESH_DAYS := 6              # so long it is news
const LOOK_BACK := 3000            # events

static var planted_again := false  # tests: he is told the same again


static func doc() -> Dictionary:
	return ThemeData.table(SUB)


## The town's news of the last days, the oldest first: [{id, kind (cradle, twins, child, grown, old, hearth, wed), who, age, day}].
static func rows(ch: Object, home: int, today: int) -> Array:
	var out: Array = []
	if ch == null or not ch.has_method(&"events_since"):
		return out
	for e: Dictionary in ch.call(&"events_since", maxi(0, int(ch.call(&"event_count")) - LOOK_BACK), 0.03, false):
		var k := int(e["kind"])
		var day := int(e["tick"]) / StoryEngine.TICKS_PER_DAY
		if k == WORKS:
			var w := work_of(e, home, today)
			if not w.is_empty():
				out.append(w)
			continue
		if k < BIRTH or k > HOUSE or int(e.get("place", 0)) != home or day < today - FRESH_DAYS or String(e.get("who", "")) == "":
			continue
		var age := int(e.get("age", 0))
		var kind := "hearth"
		if k == BIRTH:
			kind = "twins" if int(e.get("many", 1)) > 1 else "cradle"
		elif k == DEATH:
			kind = "child" if age < 15 else ("old" if age >= 60 else "grown")
		var with := String(e.get("with", "")).get_slice(" of ", 0)
		if kind == "hearth" and with != "":
			kind = "wed"
		out.append({"id": int(e["id"]), "kind": kind, "with": with, "who": String(e["who"]).get_slice(" of ", 0), "age": age, "day": day})      # neighbours say the first name
	return out


## The crown's work in `e` as the town `home` speaks of it on `today`: while it lasts, and in the week after ("done"); {} otherwise.
static func work_of(e: Dictionary, home: int, today: int) -> Dictionary:
	var from := int(e["tick"]) / StoryEngine.TICKS_PER_DAY
	var last := from + int(e.get("payload1", 0)) - 1
	var what := String(WORK_KINDS.get(int(e.get("subkind", 0)), ""))
	if int(e.get("place", 0)) != home or what == "" or today < from or today > last + DONE_DAYS:
		return {}
	var done := today > last
	return {"id": "%d%s" % [int(e["id"]), "d" if done else ""], "kind": ("done_" if done else "works_") + what, "work": what, "with": "", "who": String(e.get("who", "")).get_slice(" of ", 0),
		"age": 0, "day": from, "last": last, "payer": int(((e.get("actors", []) as Array)[1] as Dictionary).get("id", 0)) if (e.get("actors", []) as Array).size() > 1 else 0}


## The wedding kept at the inn this evening, as he finds it: two of the town moved in together today. "" on any other evening.
static func evening(ch: Object, home: int, today: int, keeper: String) -> String:
	var pool: Array = doc().get("wed_evening", [])
	for r: Dictionary in rows(ch, home, today):
		if String(r["kind"]) == "wed" and int(r["day"]) == today and not pool.is_empty():
			return String(pool[posmod(int(r["id"]), pool.size())]).format({"who": r["who"], "with": r["with"], "keeper": keeper})
	return ""


## An age as people say it, "seventy-two" (begin_well writes it large where it opens a sentence); under two years the data's own words.
static func age_words(n: int) -> String:
	var a: Dictionary = doc().get("ages", {})
	if n < 2:
		return String(a.get("under", ""))
	var t: Array = a["words"]
	var o: Array = a["ones"]
	if n < 10:
		return String(o[n])
	if n < 20:
		return String((a["teens"] as Array)[n - 10])
	if n >= 100:
		return String(t[10])
	return String(t[n / 10]) + ("-" + String(o[n % 10]) if n % 10 != 0 else "")


## "till tomorrow", "for three days more": how long a work goes on that has `left` days, today among them.
static func until_words(left: int) -> String:
	var u: Dictionary = doc().get("until", {})
	return String(u.get("today" if left <= 1 else ("tomorrow" if left == 2 else "days"), "")).format({"n": age_words(left)})


## What `speaker` says of it to slot `s` today, "" for nothing: the freshest burial first (one does not begin with a cradle on such a
## day), else the newest; a greeting has one, and a day has one.
static func line(e: StoryEngine, s: int, ch: Object, home: int, speaker := "") -> String:
	var kept: Dictionary = e._slot(s).get_or_add("year", {"told": [], "day": -1})
	if int(kept["day"]) == e.day and not planted_again:
		return ""
	var told: Array = kept["told"]
	var best := {}
	for r: Dictionary in rows(ch, home, e.day):
		if (str(r["id"]) in told and not planted_again) or speaker.begins_with(String(r["who"])):
			continue
		if best.is_empty() or _weight(r) >= _weight(best):
			best = r
	if best.is_empty():
		return ""
	var own := best.has("work") and _pays(ch, s, int(best["payer"]))      # he rules, and it is his coin: said to his face
	var pool: Array = doc().get("own_done" if own and String(best["kind"]).begins_with("done_") else "own_works", []) if own else doc().get("wed_tonight" if String(best["kind"]) == "wed" and int(best["day"]) == e.day else String(best["kind"]), [])
	if pool.is_empty():
		return ""
	kept["day"] = e.day
	told.append(str(best["id"]))
	while told.size() > 24:
		told.pop_front()
	var a := {"what": String(((doc().get("hand", {}) as Dictionary).get("what", {}) as Dictionary).get(String(best.get("work", "")), "")), "who": String(best["who"]), "with": String(best.get("with", "")), "age": age_words(int(best["age"]))}
	return StoryEngine.begin_well(String(pool[posmod(int(str(best["id"])), pool.size())]), a).format(a)


static func _weight(r: Dictionary) -> int:
	return int(r["day"]) + (2 if String(r["kind"]) in ["child", "grown", "old"] else 0)


## Whether the player of slot `s` is the person `who`.
static func _pays(ch: Object, s: int, who: int) -> bool:
	return who != 0 and ch.has_method(&"players") and (ch.call(&"players") as Array).any(func(p: Dictionary) -> bool: return int(p.get("slot", -1)) == s and int(p.get("person", 0)) == who)
