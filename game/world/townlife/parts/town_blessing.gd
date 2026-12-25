class_name TownBlessing
extends RefCounted
## Cloud CT part "blessing" (row A48: "praying gives words only"): a prayer gives one small blessing by the shrine's
## kind (data/themes/<theme>/towns/blessings.json), with an end that is named, once a day for each player slot whichever
## shrine it was. The next day's replaces what is left of the last.
##
## It adds to a number the player already lives by: `stamina_bp` to how fast the wind comes back (ValleyNeeds reads
## `stamina_mult`), `price_bp` to what the towns' keepers ask (this part's price_bp, which TownLife adds up).
## Kept in TownLifeLog: the timed buff BUFF (label, until), and part "blessing" {day, kind}. No RNG.
## Asked by: a temple's act (effect `bless`), ValleyPlaces' prayer, WaysideLife's pilgrims.

const _ThemeData = preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/blessings.json"
const PART := "blessing"
const BUFF := "day_blessing"
const EFFECTS: Array[String] = ["stamina_bp", "price_bp"]     # every number a kind may carry has its reader
const BP := 10000.0


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _ThemeData.table(DATA_SUB)


static func row(kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (doc().get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


## What is wrong with a blessings document (empty: nothing): a kind without a name, hours or words, one that carries no
## number, or a number nothing reads.
static func faults(d: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "town_blessing.gd faults:36")
	for id: String in (d.get("kinds", {}) as Dictionary).keys():
		var r: Dictionary = d["kinds"][id]
		if String(r.get("name", "")) == "" or String(r.get("said", "")) == "" or int(r.get("hours", 0)) < 1 or int(r.get("hours", 0)) > 24:
			out.append("%s: name, said and hours 1..24" % id)
		var n := 0
		for k: String in r.keys():
			if k.ends_with("_bp"):
				n += int(k in EFFECTS and int(r[k]) != 0)
				if not (k in EFFECTS):
					out.append("%s: nothing reads %s" % [id, k])
		if n == 0:
			out.append("%s: changes nothing" % id)
	zzt = LoadTrace.zz(zzt, "town_blessing.gd faults:48")
	return out


# ------------------------------------------------------------------ the record (pure: a log, a slot, a minute)

## Whether the slot has had its blessing on the day of `now` (valley minutes).
static func had_today(log: TownLifeLog, slot: int, now: float) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(log.part(slot, PART).get("day", -1)) == floori(now / 1440.0)


## The slot kneels at a shrine of `kind` at `now`. {ok, kind, until, text} or {ok: false, refused: "today" | "unknown", text}.
static func give(log: TownLifeLog, slot: int, kind: String, now: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := row(kind)
	zzt = LoadTrace.zz(zzt, "town_blessing.gd give:61")
	if r.is_empty():
		return {"ok": false, "refused": "unknown", "text": ""}
	zzt = LoadTrace.zz(zzt, "town_blessing.gd give:63")
	if had_today(log, slot, now):
		return {"ok": false, "refused": "today", "text": word("refused")}
	zzt = LoadTrace.zz(zzt, "town_blessing.gd give:65")
	var until := now + float(int(r["hours"])) * 60.0
	zzt = LoadTrace.zz(zzt, "town_blessing.gd give:66")
	log.add_buff(slot, BUFF, String(r["name"]), until)
	zzt = LoadTrace.zz(zzt, "town_blessing.gd give:67")
	var p := log.part(slot, PART)
	zzt = LoadTrace.zz(zzt, "town_blessing.gd give:68")
	p["day"] = floori(now / 1440.0)
	zzt = LoadTrace.zz(zzt, "town_blessing.gd give:69")
	p["kind"] = kind
	zzt = LoadTrace.zz(zzt, "town_blessing.gd give:70")
	var pct := 0
	zzt = LoadTrace.zz(zzt, "town_blessing.gd give:71")
	for k: String in EFFECTS:
		pct = maxi(pct, absi(int(r.get(k, 0))) / 100)
	zzt = LoadTrace.zz(zzt, "town_blessing.gd give:73")
	return {"ok": true, "kind": kind, "until": roundi(until), "text": TownModel.fill(String(r["said"]), {"name": String(r["name"]), "pct": pct, "until": until_words(roundi(until), now)})}


## The kind of the blessing on the slot at `now`, "" when none runs.
static func running(log: TownLifeLog, slot: int, now: float) -> String:
	var zzt := Time.get_ticks_usec()
	return String(log.part(slot, PART).get("kind", "")) if BUFF in log.buffs_at(slot, now) else ""


## What the running blessing adds to the number `key` (basis points), 0 without one.
static func bp(log: TownLifeLog, slot: int, now: float, key: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int(row(running(log, slot, now)).get(key, 0))


static func until_words(until: int, now: float) -> String:
	var zzt := Time.get_ticks_usec()
	var at := "%02d:%02d" % [posmod(until, 1440) / 60, posmod(until, 60)]
	zzt = LoadTrace.zz(zzt, "town_blessing.gd until_words:88")
	return TownModel.fill(word("until_next" if floori(until / 1440.0) > floori(now / 1440.0) else "until"), {"at": at})


## The running blessing in words ("The road's breath, until 22:10"), "" when none runs.
static func line(log: TownLifeLog, slot: int, now: float) -> String:
	var zzt := Time.get_ticks_usec()
	var kind := running(log, slot, now)
	zzt = LoadTrace.zz(zzt, "town_blessing.gd line:94")
	if kind == "":
		return ""
	zzt = LoadTrace.zz(zzt, "town_blessing.gd line:96")
	var until := int(((log.slot(slot)["buffs"] as Dictionary)[BUFF] as Dictionary)["until"])
	zzt = LoadTrace.zz(zzt, "town_blessing.gd line:97")
	return TownModel.fill(word("running"), {"name": String(row(kind).get("name", "")), "until": until_words(until, now)})


# ------------------------------------------------------------------ in the walked valley

static func pray(lv: Node, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return give(TownLifeLog.of(lv.get(&"session")), TownLife._slot(lv), kind, TownLife.now_min(lv))


static func had_now(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return had_today(TownLifeLog.of(lv.get(&"session")), TownLife._slot(lv), TownLife.now_min(lv))


static func line_now(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	if lv == null or lv.get(&"session") == null:
		return ""
	zzt = LoadTrace.zz(zzt, "town_blessing.gd line_now:113")
	return line(TownLifeLog.of(lv.get(&"session")), TownLife._slot(lv), TownLife.now_min(lv))


## How much faster the slot's wind comes back now (1.0 without a blessing): ValleyNeeds multiplies the hero's pace.
static func stamina_mult(lv: Node, slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	if lv == null or lv.get(&"session") == null:
		return 1.0
	zzt = LoadTrace.zz(zzt, "town_blessing.gd stamina_mult:120")
	return maxf(1.0 + float(bp(TownLifeLog.of(lv.get(&"session")), slot, TownLife.now_min(lv), "stamina_bp")) / BP, ValleyPlaces.felt(lv, slot, "wind"))      # a stone of the wild gives wind too: the larger holds


## TownLife's part hook: what every keeper adds to or takes off his prices for this player now.
func price_bp(_tl: Object, lv: Node, _biz: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return mini(bp(TownLifeLog.of(lv.get(&"session")), TownLife._slot(lv), TownLife.now_min(lv), "price_bp"), roundi(ValleyPlaces.felt(lv, TownLife._slot(lv), "price")))
