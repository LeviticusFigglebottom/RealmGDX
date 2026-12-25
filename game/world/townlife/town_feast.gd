class_name TownFeast
extends RefCounted
## The walked town's feast days, kept as its year has been (cloud PR, spec ledger S01). The days are the culture's own
## calendar holidays that feast (TownRhythm.feast_of); this says how one is kept:
##   rich    the stores are full: cheaper seats, longer tables
##   plain   as in any year
##   none    hunger, a siege or a fire: no feast is held, and people say so (the lean name, where the culture has one);
##           nor where the nights are hungry (TownWorld's rules, never a preset's name): a fire in the square is seen from the
##           trees, so the day is kept behind barred doors, however full the barn
## The harvest feast (the Chronicle's kFeastDay) is the Chronicle's own: what its history recorded for this town on that
## day is what the player finds. Any other feast, and one still to come, is read from the town as it stands, by the same
## rule (chronicle/src/sys_people.cpp intent_feast). Pure reads: no draw, nothing stored, so a load finds the same day.

const JK := preload("res://core/journey_knobs.gd")
const TICKS_PER_DAY := 1440
const DAYS_PER_YEAR := 360
## chronicle/src/pipeline.h kFeastDay, kFeastFood, kFeastPlenty.
const HARVEST_DAY := 198
const FOOD_LEAST := 0.35
const PLENTY_DAYS := 75.0
const PLENTY_PROSPERITY := 0.6
## How many days before a feast the town speaks of it.
const SOON := 3
const RECORD := "FEAST "                       # how the Chronicle's log begins its line (theme.cpp)
const GRADES := {1: "plain", 2: "rich"}
const IN_DAYS := ["today", "tomorrow", "in two days", "in three days"]


## The feast the town keeps on `day` or looks forward to within SOON days: {id, name, near (today | soon), days, said
## ("tomorrow"), kept (rich | plain | none), why (hunger | siege | fire, "" when it is held), first (its first day)};
## {} when there is none. `day` -1: the Chronicle's day.
static func at(session: Object, day := -1) -> Dictionary:
	var ch := _chronicle(session)
	if ch == null:
		return {}
	var now := floori(float(int(ch.call(&"get_tick"))) / TICKS_PER_DAY)
	if day < 0:
		day = now
	var cid := String(session.call(&"settlement_culture")) if session.has_method(&"settlement_culture") else ""
	for ahead in SOON + 1:
		var f := _on(cid, day + ahead)
		if f.is_empty() or (ahead > 0 and int(f.first) < day + ahead):
			continue
		var row := _town(session, ch)
		var v := _kept(ch, row, int(f.first), now)
		if String(v.kept) != "none" and TownWorld.is_hungry(JK.overrides_of(session)):
			v = {"kept": "none", "why": "dark"}
		return {"id": String(f.id), "name": String(f.lean) if String(v.why) in ["hunger", "dark"] and String(f.lean) != "" else String(f.name),
			"near": "today" if ahead == 0 else "soon", "days": ahead, "said": IN_DAYS[ahead], "kept": String(v.kept), "why": String(v.why), "first": int(f.first)}
	return {}


## The calendar feast that covers `day` for a culture: {id, name, lean, first} or {}.
static func _on(cid: String, day: int) -> Dictionary:
	var f := TownRhythm.holiday_on(cid, posmod(day, DAYS_PER_YEAR) + 1)
	if f.is_empty():
		return {}
	f["first"] = day - int(f.nth)
	return f


static func _kept(ch: Object, row: Dictionary, first: int, now: int) -> Dictionary:
	var why := trouble(row)
	if posmod(first, DAYS_PER_YEAR) == HARVEST_DAY and first <= now:
		var g := recorded(ch, int(row.get("id", 0)), first)
		if g >= 0:                          # the Chronicle held its feasts that day: this town's is among them, or it had none
			return {"kept": String(GRADES.get(g, "none")), "why": "" if g > 0 else (why if why != "" else "hunger")}
	if why != "":
		return {"kept": "none", "why": why}
	return {"kept": "rich" if plenty(row) else "plain", "why": ""}


## What keeps a town from feasting: siege, fire, hunger, or "".
static func trouble(row: Dictionary) -> String:
	if bool(row.get("besieged", false)):
		return "siege"
	if bool(row.get("fire", false)):
		return "fire"
	if bool(row.get("famine", false)) or float(row.get("food_security", 1.0)) < FOOD_LEAST:
		return "hunger"
	return ""


static func plenty(row: Dictionary) -> bool:
	return float(row.get("food_days", 0.0)) >= PLENTY_DAYS and float(row.get("prosperity", 0.0)) >= PLENTY_PROSPERITY


## What the Chronicle wrote of town `sid`'s harvest feast on day `first`: 1 plain, 2 rich, 0 none here though others
## feasted, -1 when it wrote of no feast at all that day (an older history, or a Chronicle without them).
static func recorded(ch: Object, sid: int, first: int) -> int:
	if not ch.has_method(&"event_count") or not ch.has_method(&"events_since"):
		return -1
	var n := int(ch.call(&"event_count"))
	var from := n
	var step := 64
	var rows: Array = []
	while from > 0:                                 # back from the log's end to that day's midnight
		from = maxi(0, from - step)
		step *= 2
		rows = ch.call(&"events_since", from, 0.0, false)
		if not rows.is_empty() and int((rows[0] as Dictionary).get("tick", 0)) < first * TICKS_PER_DAY:
			break
	var out := -1
	for ev: Dictionary in rows:
		var d := floori(float(int(ev.get("tick", 0))) / TICKS_PER_DAY)
		if d > first:
			break
		if d == first and String(ev.get("text", "")).begins_with(RECORD):
			if int(ev.get("place", 0)) == sid:
				return int(ev.get("subkind", 1))
			out = 0
	return out


## The feast as the notice board has it: {k: its name, v: when and how it is kept}, {} when none is near.
static func notice(session: Object) -> Dictionary:
	var f := at(session)
	if f.is_empty():
		return {}
	var fd: Dictionary = TownRhythm.doc().get("feast", {}) as Dictionary
	var what := "none.%s" % String(f.why) if f.kept == "none" else ("soon" if f.near == "soon" else String(f.kept))
	var said := String(f.said)
	return {"k": String(f.name).left(1).to_upper() + String(f.name).substr(1), "v": TownModel.fill(String((fd.get("board", {}) as Dictionary).get(what, "")), {"Said": said.left(1).to_upper() + said.substr(1),
		"cost": int((fd.get("act", {}) as Dictionary).get("cost", 0)), "money": String(TownCatalog.top().get("money_word", ""))})}


static func _chronicle(session: Object) -> Object:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	return ch as Object if ch is Object and is_instance_valid(ch) and (ch as Object).has_method(&"get_tick") and (ch as Object).has_method(&"get_settlements") else null


static func _town(session: Object, ch: Object) -> Dictionary:
	var sid := int(session.get(&"active_settlement_id")) if session.get(&"active_settlement_id") != null else 0
	for s: Variant in ch.call(&"get_settlements"):
		if s is Dictionary and int((s as Dictionary).get("id", 0)) == sid:
			return ValleySiegeLook.row_for(session, s)
	return {}
