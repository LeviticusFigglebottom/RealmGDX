class_name TownMemory
extends RefCounted
## What the people of the country's towns remember of a player: who sold him bread, whose bed he slept in, whom he sold to, cheated
## or helped, and what the whole place knows (`ALL`: the house or the mount he bought, a trouble he saw to). The next greeting says it
## (SettlementTalk; the words: voices.json "remember"). docs/cloud/x/voices.md.
##
## The GameSession subsystem `town_memory` (PLYR chunk, per slot, canonical JSON): settlement id (as text) -> person's name (or ALL) ->
## kind -> [times, last tick, what (words), day it was last told, times told]. At most TOWNS towns and FOLK people of each, who had to do with him
## last. Thefts seen are not kept here: ValleyLawTowns.what_saw reads them from the people's own store.

const SUB_NAME := "town_memory"
const META := &"town_memory"
const SCHEMA_VERSION := 1
const ALL := "*"
## What weighs more comes later: it is said first. `robbed`: he took it from this one, who knows (what: "answered" once he has paid or sat for it);
## `taught`: a lesson in something (what: the thing taught);
## `drank`: he sat with them of an evening and stood the table a drink, or took this one's hand on something (TownEvening);
## `worked`: an hour at the crown's works beside this one (what: the thing they mended, TownWorks);
## `blood`: he has killed one of them, and it was seen (cloud U; what: "whom|where"), `slain`: one of them was killed and nobody knows by whom;
## of the whole place `loss`: something was gone in the morning, nobody knows by whom; `crime`: a theft he was named for, which other places hear of;
## `beast`: a beast of the wild was among the houses and they ran from it (BeastAlarm; what: "wolf|where").
const KINDS: Array[String] = ["crime", "slain", "met", "bought", "sold", "slept", "drank", "paid", "worked", "taught", "loss", "beast", "helped", "mount", "house", "caught", "robbed", "blood"]
const FACE: Array[String] = ["helped", "mount", "house"]      # what the whole place knows him for by his face
const ANSWERED := "answered"
const PAID := -2                          # in the place's `crime` row, where others keep the day it was told
const AFAR_DAYS := [1, 20]                # so many days after it the next town and the road speak of it
const BEAST_DAYS := [1, 5]                # ... and of a beast among the houses; in the place itself so many too
const FOUND_MIN := 300                    # so many minutes till a loss is found and talked of
const SORE_DAYS := 30                     # so long a man robbed and never paid serves him with an eye on his hands
const TOWNS := 24
const FOLK := 40
const DAY := 1440

var _slots: Dictionary = {}
var loads := 0                            # how often a journey was read into this one: what was said in the time he left behind is unsaid then


static func register(session: Object) -> TownMemory:
	if session == null:
		return null
	var cur: TownMemory = session.get_meta(META) as TownMemory if session.has_meta(META) else null
	if cur == null:
		cur = TownMemory.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> TownMemory:
	return register(session)


## `who` (a name, ALL for the whole place) of settlement `sid` keeps this in mind: `kind` of KINDS, `what` in words that stand in a sentence.
## Nothing for the home valley (sid 0) nor for a counter without a keeper.
static func note(session: Object, slot: int, sid: int, who: String, kind: String, what := "") -> void:
	var m := of(session)
	if m == null or sid == 0 or who == "" or not KINDS.has(kind):
		return
	var town := m.town(slot, sid, true)
	if not town.has(who):
		town[who] = {}
	var was: Array = (town[who] as Dictionary).get(kind, [0, 0, "", -1, 0])
	(town[who] as Dictionary)[kind] = [int(was[0]) + 1, tick_of(session), what, -1 if kind in ["crime", "blood"] else int(was[3]), int(was[4]) if kind == "met" else 0]      # another deal is worth another word; another meeting is not
	_thin(town, FOLK, who)
	_thin(m._slots[slot], TOWNS, str(sid))


static func tick_of(session: Object) -> int:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	return int((ch as Object).call(&"get_tick")) if ch is Object and (ch as Object).has_method(&"get_tick") else 0


## What `who` has to say of him today, the weightiest first: [{kind, n, days, what, all}]. What they have said today, or often enough, is out.
## `most`: so often a thing is told before it is let be.
func to_tell(slot: int, sid: int, who: String, now: int, most := 3) -> Array:
	var out: Array = []
	var town := town(slot, sid)
	@warning_ignore("integer_division")
	var day := now / DAY
	for name: String in [who, ALL]:
		for kind: String in (town.get(name, {}) as Dictionary):
			if kind == "crime" or not KINDS.has(kind) or (kind == "blood" and int(town[name][kind][3]) == PAID) or (kind == "loss" and now - int(town[name][kind][1]) < FOUND_MIN) \
					or (kind == "beast" and day - int(town[name][kind][1]) / DAY > int(BEAST_DAYS[1])):
				continue
			var r: Array = town[name][kind]
			var told: Array = _told(town, who, kind) if name == ALL else [r[3], r[4]]
			@warning_ignore("integer_division")
			if int(told[0]) != day and int(told[1]) < most:
				out.append({"kind": kind, "n": int(r[0]), "days": day - int(r[1]) / DAY, "what": String(r[2]).get_slice("|", 0), "all": name == ALL,
					"night": int(r[1]) % DAY >= 1200 or int(r[1]) % DAY < 360})
	out.append_array(_afar(slot, sid, who, now))
	if out.is_empty():
		out.append_array(_afar_beast(slot, sid, who, now))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return KINDS.find(a["kind"]) > KINDS.find(b["kind"]) if a["kind"] != b["kind"] else int(a["days"]) < int(b["days"]))
	return out


## What is told here of a theft he was named for in another town: nobody knows it was he. Each says it once. Rows of to_tell, kind "afar", what: that town.
func _afar(slot: int, sid: int, who: String, now: int) -> Array:
	var out: Array = []
	var told := _told(town(slot, sid), who, "afar")
	if int(told[1]) > 0 or int(_told(town(slot, sid), who, "afar_blood")[1]) > 0:
		return out
	for k: String in _slots.get(slot, {}):
		var all: Dictionary = ((_slots[slot] as Dictionary)[k] as Dictionary).get(ALL, {})
		var killed: Array = all.get("blood", all.get("slain", []))      # cloud U: of a killing they speak before they speak of a theft
		var r: Array = killed if not killed.is_empty() else all.get("crime", [])
		if k == str(sid) or r.is_empty() or int(r[3]) == PAID:
			continue
		@warning_ignore("integer_division")
		var days := now / DAY - int(r[1]) / DAY
		if days >= int(AFAR_DAYS[0]) and days <= int(AFAR_DAYS[1]):
			out.append({"kind": "afar" if killed.is_empty() else "afar_blood", "n": int(r[0]), "days": days, "what": String(r[2]).get_slice("|", 1 if not killed.is_empty() else 0), "all": true})
	return out


## ... and of a beast that came among the houses of another place. Each says it once; kind "afar_beast", what: that place.
func _afar_beast(slot: int, sid: int, who: String, now: int) -> Array:
	var told := _told(town(slot, sid), who, "afar_beast")
	if int(told[1]) > 0:
		return []
	for k: String in _slots.get(slot, {}):
		var r: Array = (((_slots[slot] as Dictionary)[k] as Dictionary).get(ALL, {}) as Dictionary).get("beast", [])
		if k == str(sid) or r.is_empty():
			continue
		@warning_ignore("integer_division")
		var days := now / DAY - int(r[1]) / DAY
		if days >= int(BEAST_DAYS[0]) and days <= int(BEAST_DAYS[1]):
			return [{"kind": "afar_beast", "n": int(r[0]), "days": days, "what": String(r[2]).get_slice("|", 1), "beast": String(r[2]).get_slice("|", 0), "all": true}]
	return []


## The same for somebody met on the road (`who`: that party's id): the town it was in, "" when there is nothing to tell or they have told it.
func on_the_road(slot: int, who: String, now: int) -> Dictionary:
	var rows := _afar(slot, 0, who, now)
	if rows.is_empty():
		rows = _afar_beast(slot, 0, who, now)
	if rows.is_empty():
		return {}
	tell(slot, 0, who, rows[0], now)
	return rows[0]


## He has paid, or sat, for what he did in `sid`: whom he robbed knows it, and the next town has nothing more to tell.
static func answered(session: Object, slot: int, sid: int) -> void:
	var m := of(session)
	var crime: Array = (m.town(slot, sid).get(ALL, {}) as Dictionary).get("crime", []) if m != null else []
	if not crime.is_empty():
		crime[3] = PAID
	var blood: Array = (m.town(slot, sid).get(ALL, {}) as Dictionary).get("blood", []) if m != null else []
	if not blood.is_empty():
		blood[3] = PAID
	for who: String in (m.town(slot, sid) if m != null else {}):
		var mind: Dictionary = m.town(slot, sid)[who]
		if mind.has("robbed") and String(mind["robbed"][2]) != ANSWERED:
			mind["robbed"][2] = ANSWERED
			mind["robbed"][4] = 0


## The tick at which `who` last had to do with him, in whatever way (a talk, a trade, a lesson, a round, a hand given, a theft they know of), or
## all of the place knows him for something (a deed, a house, a mount bought there): he is no stranger to them. -1 for a stranger.
func knows(slot: int, sid: int, who: String) -> int:
	var out := -1
	var town := town(slot, sid)
	for name: String in [who, ALL]:
		for kind: String in (town.get(name, {}) as Dictionary):
			if KINDS.has(kind) and (name == who or kind in FACE):
				out = maxi(out, int(town[name][kind][1]))
	return out


## How often `who` has had to do with him in good part: talks, trades, a drink, an hour's work, a lesson, a bed.
func times(slot: int, sid: int, who: String) -> int:
	var n := 0
	var kinds: Dictionary = town(slot, sid).get(who, {})
	for kind: String in ["met", "bought", "sold", "slept", "drank", "worked", "taught", "helped"]:
		n += int((kinds.get(kind, [0]) as Array)[0])
	return n


## Whether `who` has asked his name: over a drink, an hour's work, a lesson, a bed.
func has_name(slot: int, sid: int, who: String) -> bool:
	var mind: Dictionary = town(slot, sid).get(who, {})
	return ["drank", "worked", "taught", "slept"].any(func(k: String) -> bool: return mind.has(k))


## Whether he has paid or sat for all he was named for in `sid` (also when there was nothing).
func made_good(slot: int, sid: int) -> bool:
	var crime: Array = (town(slot, sid).get(ALL, {}) as Dictionary).get("crime", [])
	return crime.is_empty() or int(crime[3]) == PAID


## Whether `who` was robbed by him, knows it, and has never had it made good, within SORE_DAYS.
func sore(slot: int, sid: int, who: String, now: int) -> bool:
	var r: Array = (town(slot, sid).get(who, {}) as Dictionary).get("robbed", [])
	@warning_ignore("integer_division")
	return not r.is_empty() and String(r[2]) != ANSWERED and (now - int(r[1])) / DAY <= SORE_DAYS


## `who` has said it today.
func tell(slot: int, sid: int, who: String, row: Dictionary, now: int) -> void:
	var town := town(slot, sid, true)
	@warning_ignore("integer_division")
	var day := now / DAY
	if bool(row["all"]):              # the place knows it; who has said it is their own
		if not town.has(who):
			town[who] = {}
		var t := _told(town, who, String(row["kind"]))
		(town[who] as Dictionary)["said:" + String(row["kind"])] = [0, now, "", day, int(t[1]) + 1]
		return
	var r: Array = town[who][row["kind"]]
	r[3] = day
	r[4] = int(r[4]) + 1


static func _told(town: Dictionary, who: String, kind: String) -> Array:
	var r: Array = (town.get(who, {}) as Dictionary).get("said:" + kind, [0, 0, "", -1, 0])
	return [r[3], r[4]]


func town(slot: int, sid: int, make := false) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {}
	var ts: Dictionary = _slots[slot]
	if not ts.has(str(sid)) and make:
		ts[str(sid)] = {}
	return ts.get(str(sid), {})


## Goods as they stand in a sentence: "a loaf of rye, still warm" is "the loaf of rye".
static func thing(words: String) -> String:
	var w := words.get_slice(",", 0).strip_edges()
	for a: String in ["a ", "an ", "some ", "the "]:
		if w.to_lower().begins_with(a):
			w = w.substr(a.length())
			break
	return "the " + w if w != "" else ""


## Past `cap` whoever he only talked with goes first, then whoever had to do with him longest ago; never `keep` nor what the whole place knows.
static func _thin(d: Dictionary, cap: int, keep: String) -> void:
	while d.size() > cap:
		var old := ""
		var at := 0.0
		for k: String in d:
			if k == keep or k == ALL:
				continue
			var last := float(_last(d[k])) + (0.0 if (d[k] as Dictionary).keys() == ["met"] else 1.0e12)
			if old == "" or last < at:
				old = k
				at = last
		if old == "":
			return
		d.erase(old)


static func _last(d: Dictionary) -> int:
	var out := 0
	for v: Variant in d.values():
		out = maxi(out, int((v as Array)[1]) if v is Array else _last(v as Dictionary))
	return out


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	if s < 0:
		return {}
	return {"schema_version": SCHEMA_VERSION, "towns": (_slots.get(s, {}) as Dictionary).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.town_memory needs a slot"}
	var si := int(s)
	loads += 1
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].town_memory is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("towns") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].town_memory: bad schema" % si}
	var out := {}
	for k: Variant in (dd["towns"] as Dictionary):
		if not String(k).is_valid_int() or not (dd["towns"][k] is Dictionary):
			continue
		var town := {}
		for who: Variant in (dd["towns"][k] as Dictionary):
			var folk: Variant = dd["towns"][k][who]
			var mind := {}
			for kind: Variant in (folk as Dictionary if folk is Dictionary else {}):
				var r: Variant = folk[kind]
				if (KINDS.has(String(kind).trim_prefix("said:")) or String(kind) in ["said:afar", "said:afar_blood", "said:afar_beast"]) and r is Array and (r as Array).size() == 5:
					mind[String(kind)] = [maxi(0, int(r[0])), int(r[1]), String(r[2]), int(r[3]), maxi(0, int(r[4]))]
			if not mind.is_empty():
				town[String(who)] = mind
		if not town.is_empty():
			out[String(k)] = town
	_slots[si] = out
	return {"ok": true, "error": ""}
