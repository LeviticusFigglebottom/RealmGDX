class_name TownLives
extends RefCounted
## People with lives (docs/cloud/x/lives.md, ledger V129): the births and deaths of Belorgard's walked people. Pure
## rules on one Dictionary, `PersonStore.lives`, saved with the store; no scene, no singletons.
##
##   - The Chronicle keeps a head count and hunger, winter and plague for the town; its yearly toll by age
##     (rules.death_pm, the table of chronicle/src/sys_people.cpp) falls here on the walked people by their own ages,
##     and on the households behind the other doors by the head count. Births are what the head count needs to stand
##     where the Chronicle has it. Each adds up day by day and falls due at one, so the mean is held and nothing clusters.
##   - The dead leave a post empty for a few days, then an heir of the house (or a sworn hand) takes post, house and the
##     resident's KEY: every rule that asks for "orin_forge" finds whoever keeps the forge now.
##   - The burial is the next day at noon by the shrine; the grave stays. A child is spoken of beforehand, its parent
##     keeps to the house for a week and somebody minds the post.
##
## advance() walks the days one by one in order, whatever was slept or travelled; every draw is RealmRng by day and
## purpose, so the same seed and the same days give the same people. next_death() asks the same rules on a copy.

const E := preload("res://people/people_enums.gd")
const ValleyNames := preload("res://people/valley_names.gd")
const DOC := "town_lives"
const YEAR := 360
const DAY := 1440
## One death or birth, in the units the daily shares add up in.
const UNIT := 1_000_000_000
const NEWS_KEEP := 24
const LATE := "late_"

## Tests only, the planted faults: heirs never come; the toll runs six times over; any post may fall.
static var planted_no_heirs := false
static var planted_toll := 1
static var planted_no_spare := false


static func cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return AiData.load_doc(DOC)


static func rule(key: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	return (cfg()["rules"] as Dictionary)[key]


static func _pair(key: String) -> Array:
	var zzt := Time.get_ticks_usec()
	return rule(key) as Array


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((cfg()["words"] as Dictionary).get(key, ""))


static func trade(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((cfg()["trades"] as Dictionary).get(key, "of Belorgard"))


# ------------------------------------------------------------------ the town as it opens

## `people`: rows {key, name, speaker, home, sex, age_band} of everyone with a post (ValleyDeeds.lives_people).
static func begin(day: int, seed: int, people: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := {"v": 1, "day": day, "n": 0, "rev": 0, "born": {}, "base": {}, "posts": {}, "empty": {}, "elders": {},
		"due": {}, "last_cast": -9999, "last_town": -9999, "last_key": "", "year": [], "funerals": [], "graves": [],
		"expect": [], "babies": [], "kids": [], "grown": [], "used": {}, "news": [], "seen": {}, "said": {}, "spare": [],
		"heads": [day, 0, 0]}
	zzt = LoadTrace.zz(zzt, "town_lives.gd begin:62")
	var phase: Dictionary = rule("phase_pm")
	zzt = LoadTrace.zz(zzt, "town_lives.gd begin:63")
	for k: String in ["cast", "town", "birth"]:
		var p: Array = phase[k]
		(st["due"] as Dictionary)[k] = UNIT / 1000 * _draw(seed, "phase_" + k, 0, 0, int(p[0]), int(p[1]))
	zzt = LoadTrace.zz(zzt, "town_lives.gd begin:66")
	var ages: Dictionary = cfg()["ages"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd begin:67")
	for r_v: Variant in people:
		var r := r_v as Dictionary
		var key := String(r["key"])
		(st["base"] as Dictionary)[key] = r.duplicate()
		(st["born"] as Dictionary)[key] = day - int(ages.get(key, 35)) * YEAR - _draw(seed, key, 1, 0, 0, YEAR - 1)
	zzt = LoadTrace.zz(zzt, "town_lives.gd begin:72")
	return st


## The people with posts as TownLives.begin wants them, from a ResidentScheduleTable's rows.
static func rows_of(table_people: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd rows_of:78")
	for p: Dictionary in table_people:
		var was: Dictionary = p.get("was", p)            # an heir's row, of a journey left for this one
		var lk: Dictionary = was.get("look", {})
		out.append({"key": String(p["key"]), "name": String(was["name"]), "speaker": String(was["speaker"]), "home": String(p.get("home", "")),
			"sex": String(lk.get("sex", "m")), "age_band": String(lk.get("age_band", "adult"))})
	zzt = LoadTrace.zz(zzt, "town_lives.gd rows_of:83")
	return out


static func _draw(seed: int, what: String, day: int, n: int, lo: int, hi: int) -> int:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_int_range(seed, AiData.key_id("lives:" + what), RealmRng.STREAM_DEM_DEATH, day, n, lo, hi)


static func age_of(st: Dictionary, key: String, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	return (day - int((st["born"] as Dictionary).get(key, day - 35 * YEAR))) / YEAR


static func death_pm(age: int) -> int:
	var zzt := Time.get_ticks_usec()
	for b: Variant in _pair("death_pm"):
		if age < int((b as Array)[0]):
			return int((b as Array)[1])
	zzt = LoadTrace.zz(zzt, "town_lives.gd death_pm:98")
	return 400


## Hunger and plague as the Chronicle counts them: a thousandth of the common toll. `ctx`: food_pm, plague.
static func toll_pm(ctx: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var m := 1000 + 4 * maxi(0, 500 - int(ctx.get("food_pm", 600)))
	zzt = LoadTrace.zz(zzt, "town_lives.gd toll_pm:104")
	return (m * 4 if bool(ctx.get("plague", false)) else m) * planted_toll


# ------------------------------------------------------------------ who they are now

## Whoever holds `key` now: {name, first, sex, age_band, heir} (the resident of the town's first day when nobody died).
static func holder(st: Dictionary, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if (st["posts"] as Dictionary).has(key):
		return (st["posts"] as Dictionary)[key]
	zzt = LoadTrace.zz(zzt, "town_lives.gd holder:113")
	var b: Dictionary = (st["base"] as Dictionary).get(key, {})
	zzt = LoadTrace.zz(zzt, "town_lives.gd holder:114")
	var sp := String(b.get("speaker", ""))
	zzt = LoadTrace.zz(zzt, "town_lives.gd holder:115")
	return {"name": String(b.get("name", "")), "speaker": sp, "first": ValleyNames.first_of(sp), "sex": String(b.get("sex", "m")),
		"home": String(b.get("home", ""))}


static func _surname(name: String) -> String:
	var zzt := Time.get_ticks_usec()
	var w := name.split(" ", false)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _surname:121")
	return "" if w.size() < 2 or " of " in name else w[w.size() - 1]


## First names spoken for: everybody living here, and with `dead` those who lie in the burying ground or lived here once.
static func _taken(st: Dictionary, store: Object, dead: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := {}
	zzt = LoadTrace.zz(zzt, "town_lives.gd _taken:127")
	for key: String in st["base"]:
		t[String(holder(st, key)["first"])] = true
		if dead:
			t[ValleyNames.first_of(String((st["base"][key] as Dictionary).get("speaker", "")))] = true
	zzt = LoadTrace.zz(zzt, "town_lives.gd _taken:131")
	for list: String in ["babies", "kids", "grown"] + (["graves", "funerals"] if dead else []):
		for r: Dictionary in st[list]:
			t[String(r["first"])] = true
	zzt = LoadTrace.zz(zzt, "town_lives.gd _taken:134")
	for r: Dictionary in st["expect"]:
		t[ValleyNames.first_of(String(r["parent"]))] = true
	zzt = LoadTrace.zz(zzt, "town_lives.gd _taken:136")
	if store != null:
		for id: int in store.names:
			if dead or (int(store.persons.get(id, {"flags": 0}).flags) & E.P_ALIVE) != 0:
				t[ValleyNames.first_of(String((store.names[id] as Dictionary).get("name", "")))] = true
	zzt = LoadTrace.zz(zzt, "town_lives.gd _taken:140")
	return t


## A name nobody has or had; when the town has used them all, one that nobody living has.
static func _pick_name(st: Dictionary, store: Object, seed: int, sex: String, day: int, n: int) -> String:
	var zzt := Time.get_ticks_usec()
	var pool: Array = (cfg()["names"] as Dictionary)[sex]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _pick_name:146")
	var start := _draw(seed, "name", day, n, 0, pool.size() - 1)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _pick_name:147")
	var taken := _taken(st, store, true)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _pick_name:148")
	if pool.all(func(nm: String) -> bool: return taken.has(nm)):
		taken = _taken(st, store, false)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _pick_name:150")
	return ValleyNames.pick(pool, start, taken)


# ------------------------------------------------------------------ the days

## Brings the town from the last day it lived to `to_day`. `ctx`: seed, pop, food_pm, plague, fell (key -> cause: who
## died by another's hand, with the levy or a blade), spared (Callable() -> Dictionary of keys nobody may take now). `store` null: a dry run on a copy.
## Returns the keys whose posts were filled again.
static func advance(st: Dictionary, store: Object, ctx: Dictionary, to_day: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var filled: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd advance:160")
	for day in range(int(st["day"]) + 1, to_day + 1):
		filled.append_array(_live_day(st, store, ctx, day))
		st["day"] = day
	zzt = LoadTrace.zz(zzt, "town_lives.gd advance:163")
	return filled


static func _live_day(st: Dictionary, store: Object, ctx: Dictionary, day: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var seed := int(ctx.get("seed", 1))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:168")
	_expire(st, day)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:169")
	_heads(st, ctx, day)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:170")
	var filled: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:171")
	for f: Dictionary in st["funerals"]:
		if int(f["day"]) == day:
			_bury(st, f)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:174")
	var empty: Dictionary = st["empty"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:175")
	var ks := empty.keys()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:176")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:177")
	for key: String in ks:
		if day >= int(empty[key]) and not planted_no_heirs:
			_take_post(st, store, seed, key, day)
			filled.append(key)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:181")
	var fell: Dictionary = ctx.get("fell", {})
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:182")
	for key: String in filled:
		fell.erase(key)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:184")
	for key: String in fell.keys():
		if (st["base"] as Dictionary).has(key) and not empty.has(key):
			_die(st, store, seed, key, day, String(fell[key]))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:187")
	_children(st, store, seed, day)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:188")
	_births(st, store, seed, ctx, day)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:189")
	_deaths(st, store, seed, ctx, day)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _live_day:190")
	return filled


static func _expire(st: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var talk := int(rule("talk_days"))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:195")
	st["funerals"] = (st["funerals"] as Array).filter(func(f: Dictionary) -> bool: return day - int(f["died"]) <= talk)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:196")
	st["year"] = (st["year"] as Array).filter(func(d: int) -> bool: return day - d < YEAR)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:197")
	var cradle := int(rule("cradle_days"))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:198")
	for b: Dictionary in st["babies"]:
		if day - int(b["born"]) > cradle:
			(st["kids"] as Array).append({"first": b["first"], "name": b["name"], "sex": b["sex"], "born": b["born"]})
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:201")
	st["babies"] = (st["babies"] as Array).filter(func(b: Dictionary) -> bool: return day - int(b["born"]) <= cradle)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:202")
	while (st["kids"] as Array).size() > 12:
		(st["kids"] as Array).pop_front()
	# What was said of a matter is forgotten with it.
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:205")
	var live := {}
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:206")
	for list: String in ["funerals", "babies", "expect"]:
		for r: Dictionary in st[list]:
			live[int(r["n"])] = true
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:209")
	for key: String in st["posts"]:
		live[int((st["posts"][key] as Dictionary)["n"])] = true
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:211")
	var said: Dictionary = st["said"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _expire:212")
	for k: String in said.keys():
		if not live.has(int(k.get_slice(":", 0))):
			said.erase(k)


## Of the town's heads, those the walked people know (rules.street).
static func _street(ctx: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return mini(int(ctx.get("pop", 90)), int(rule("street")))


## The Chronicle's own head count, once a year: what the town grew by.
static func _heads(st: Dictionary, ctx: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var h: Array = st["heads"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _heads:225")
	var pop := int(ctx.get("pop", 90))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _heads:226")
	if int(h[1]) == 0:
		st["heads"] = [day, pop, 0]
	elif day - int(h[0]) >= YEAR:
		st["heads"] = [day, pop, pop - int(h[1])]


# ------------------------------------------------------------------ deaths

static func _deaths(st: Dictionary, store: Object, seed: int, ctx: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var due: Dictionary = st["due"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:236")
	var toll := toll_pm(ctx)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:237")
	var hazard := 0
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:238")
	var ks := (st["born"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:239")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:240")
	for key: String in ks:
		if not key.begins_with("children_"):
			hazard += death_pm(age_of(st, key, day))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:243")
	due["cast"] = mini(int(due["cast"]) + hazard * toll * (UNIT / 1_000_000) / YEAR, 2 * UNIT)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:244")
	var others := maxi(0, _street(ctx) - ks.size())
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:245")
	due["town"] = mini(int(due["town"]) + others * int(rule("town_death_pm")) * toll * (UNIT / 1_000_000) / YEAR, 2 * UNIT)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:246")
	if (st["funerals"] as Array).any(func(f: Dictionary) -> bool: return int(f["day"]) >= day):
		return                                   # one burial at a time
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:248")
	if int(due["cast"]) >= UNIT and day - int(st["last_cast"]) >= int(rule("gap_days")) * (1 if planted_toll == 1 else 0) \
			and (st["year"] as Array).size() < int(rule("year_max")) * planted_toll and (st["empty"] as Dictionary).is_empty():
		var key := _whom(st, seed, ctx, day)
		if key != "":
			due["cast"] = int(due["cast"]) - UNIT
			(st["year"] as Array).append(day)
			_die(st, store, seed, key, day, _cause(st, seed, ctx, key, day))
			return
	zzt = LoadTrace.zz(zzt, "town_lives.gd _deaths:256")
	if int(due["town"]) >= UNIT and day - int(st["last_town"]) >= int(rule("town_gap_days")):
		due["town"] = int(due["town"]) - UNIT
		st["last_town"] = day
		_town_death(st, store, seed, ctx, day)


## Whom it takes: by age, never one who is spared, nor two keepers one after another. "" when nobody may be taken.
static func _whom(st: Dictionary, seed: int, ctx: Dictionary, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	var spared: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_lives.gd _whom:265")
	if not planted_no_spare:
		for k: Variant in (cfg()["spare"] as Dictionary)["always"]:
			spared[String(k)] = true
		for k: Variant in st["spare"]:
			spared[String(k)] = true
		var f: Callable = ctx.get("spared", Callable())
		if f.is_valid():
			spared.merge(f.call() as Dictionary)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _whom:273")
	var keepers: Array = (cfg()["keepers"] as Dictionary)["keys"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _whom:274")
	var keys: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd _whom:275")
	var weights: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd _whom:276")
	var ks := (st["born"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _whom:277")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _whom:278")
	for key: String in ks:
		if key.begins_with("children_") or spared.has(key) or (st["empty"] as Dictionary).has(key):
			continue
		if key in keepers and String(st["last_key"]) in keepers:
			continue
		keys.append(key)
		weights.append(float(death_pm(age_of(st, key, day))))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _whom:285")
	if keys.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_lives.gd _whom:287")
	return String(keys[maxi(0, RealmRng.pick_weighted(weights, seed, AiData.key_id("lives:whom"), RealmRng.STREAM_DEM_DEATH, day))])


static func _cause(st: Dictionary, seed: int, ctx: Dictionary, key: String, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	if bool(ctx.get("plague", false)):
		return "plague"
	zzt = LoadTrace.zz(zzt, "town_lives.gd _cause:293")
	if int(ctx.get("food_pm", 600)) < 250:
		return "hunger"
	zzt = LoadTrace.zz(zzt, "town_lives.gd _cause:295")
	var old := key == "" or age_of(st, key, day) >= int(rule("elder_age"))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _cause:296")
	if old and posmod(day, YEAR) >= 270 and _draw(seed, "cause", day, 1, 0, 1) == 0:
		return "winter"
	zzt = LoadTrace.zz(zzt, "town_lives.gd _cause:298")
	if old:
		return "age"
	zzt = LoadTrace.zz(zzt, "town_lives.gd _cause:300")
	return "sickness" if _draw(seed, "cause", day, 2, 0, 2) < 2 else "hurt"


## One of the walked people dies this morning: the post falls empty, the burial is tomorrow.
static func _die(st: Dictionary, store: Object, seed: int, key: String, day: int, cause: String) -> void:
	var zzt := Time.get_ticks_usec()
	var h := holder(st, key)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:306")
	st["n"] = int(st["n"]) + 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:307")
	st["last_cast"] = day
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:308")
	st["last_key"] = key
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:309")
	var wait: Array = _pair("heir_days")
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:310")
	(st["empty"] as Dictionary)[key] = day + _draw(seed, "heir_days", day, 0, int(wait[0]), int(wait[1]))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:311")
	var pid := int(store.person_by_key(StringName(key))) if store != null else 0
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:312")
	var f := {"n": int(st["n"]), "key": key, "name": String(h["name"]), "first": String(h["first"]), "sex": String(h["sex"]),
		"age": age_of(st, key, day), "died": day, "day": day + 1, "cause": cause, "rel": "", "kin": [], "with": [], "came": [],
		"grave": -1, "person": pid}
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:315")
	if pid != 0:
		_store_death(store, pid, key, int(st["n"]), day, cause)
		var close := _close_to(store, pid)
		f["kin"] = close[0]
		f["with"] = _mourners(st, close[1] as Array, key)
	else:
		f["with"] = _mourners(st, [], key)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:322")
	(st["funerals"] as Array).append(f)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:323")
	st["rev"] = int(st["rev"]) + 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _die:324")
	_news(st, day, "death", {"n": f["n"]})


static func _store_death(store: Object, pid: int, key: String, n: int, day: int, cause: String) -> void:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = store.persons[pid]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_death:329")
	p.flags = int(p.flags) & ~E.P_ALIVE
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_death:330")
	p.death_tick = day * DAY
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_death:331")
	store.extra[pid]["key"] = StringName("%s%d_%s" % [LATE, n, key])
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_death:332")
	store.goals.erase(pid)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_death:333")
	store.schedule.erase(pid)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_death:334")
	for t: String in ["persons", "goals", "schedule"]:
		store._touch(t, pid)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_death:336")
	var ev: int = store.emit_event(&"Death", [[pid, E.R_VICTIM]], int(store.settlement_id), E.FX_ONE, StringName(cause),
		[0, 0], [0, 0], 0, E.O_CHRONICLE, 0, day * DAY)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_death:338")
	var ids: Array = store.persons.keys()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_death:339")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_death:340")
	for id: int in ids:
		if id != pid and _townsman(store, id) and (int(store.rel(id, pid).get("familiarity", 0)) >= 200 or int(store.bonds(id, pid)) & E.B_KIN):
			store.add_info(id, ev, 0, 255, 0, 0, 200, day * DAY)


static func _townsman(store: Object, id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var fl := int(store.persons[id].flags)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _townsman:347")
	return (fl & E.P_ALIVE) != 0 and (fl & (E.P_PLAYER | E.P_OUTLAW | E.P_CAPTIVE)) == 0 and not store.is_visitor(id)


## [kin keys, everybody by how near they stood to `pid`], living townsfolk.
static func _close_to(store: Object, pid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var kin: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd _close_to:353")
	var near: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd _close_to:354")
	var ids: Array = store.persons.keys()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _close_to:355")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _close_to:356")
	for id: int in ids:
		if id == pid or not _townsman(store, id):
			continue
		var r: Dictionary = store.rel(id, pid)
		if r.is_empty():
			continue
		var key := String(store.extra[id].get("key", ""))
		var blood := (int(r.get("bonds", 0)) & (E.B_KIN | E.B_SPOUSE)) != 0
		if blood:
			kin.append(key)
		if blood or int(r.get("opinion", 0)) > 0:
			near.append([int(r.get("opinion", 0)) + (2000 if blood else 0), key])
	zzt = LoadTrace.zz(zzt, "town_lives.gd _close_to:368")
	near.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _close_to:369")
	return [kin, near.map(func(a: Array) -> String: return a[1])]


## Who stands at the graveside: the nearest, the priest, and neighbours to make six. The night watch sleeps.
static func _mourners(st: Dictionary, near: Array, dead: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd _mourners:375")
	for k: Variant in ["odile_vane"] + near + ["wendel_marsh", "edyth_barrow", "vela_loom", "rowan_ash", "maelis_coin", "dain_copper", "tessa_road"]:
		var key := String(k)
		if key == dead or key in out or key in ["lyra_fenwick", "night_watch"] or not (st["base"] as Dictionary).has(key) or (st["empty"] as Dictionary).has(key):
			continue
		out.append(key)
		if out.size() >= 6:
			break
	zzt = LoadTrace.zz(zzt, "town_lives.gd _mourners:382")
	return out


## One of the households behind the other doors: somebody's mother, uncle, cousin.
static func _town_death(st: Dictionary, store: Object, seed: int, ctx: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var ks := (st["base"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:388")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:389")
	ks = ks.filter(func(k: String) -> bool: return not k.begins_with("children_") and not (st["empty"] as Dictionary).has(k) and _surname(String(holder(st, k)["name"])) != "")
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:390")
	if ks.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:392")
	var key := String(ks[_draw(seed, "town_kin", day, 0, 0, ks.size() - 1)])
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:393")
	var rels: Array = (cfg()["relations"] as Array).filter(func(r: Dictionary) -> bool:
		return not (st["used"] as Dictionary).has("%s:%s" % [holder(st, key)["name"], r["id"]]) and age_of(st, key, day) < int(r.get("under", 200)))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:395")
	var rel: Dictionary = rels[_draw(seed, "town_rel", day, 0, 0, rels.size() - 1)]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:396")
	if bool(rel.get("once", false)):
		(st["used"] as Dictionary)["%s:%s" % [holder(st, key)["name"], rel["id"]]] = true
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:398")
	st["n"] = int(st["n"]) + 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:399")
	var first := _pick_name(st, store, seed, String(rel["sex"]), day, 1)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:400")
	var a: Array = rel["age"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:401")
	var kin_h := holder(st, key)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:402")
	(st["funerals"] as Array).append({"n": int(st["n"]), "key": "", "name": "%s %s" % [first, _surname(String(kin_h["name"]))], "first": first,
		"sex": String(rel["sex"]), "age": mini(94, age_of(st, key, day) + _draw(seed, "town_age", day, 0, int(a[0]), int(a[1]))), "died": day,
		"day": day + 1, "cause": _cause(st, seed, ctx, "", day), "rel": String(rel["word"]), "kin": [key], "with": _mourners(st, [key], ""),
		"came": [], "grave": -1, "person": 0})
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:406")
	st["rev"] = int(st["rev"]) + 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _town_death:407")
	_news(st, day, "death", {"n": int(st["n"])})


static func _bury(st: Dictionary, f: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var graves: Array = st["graves"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _bury:412")
	var cap := int(rule("graves_max"))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _bury:413")
	if graves.size() >= cap:                       # the oldest plot is used again; a keeper's stone stands longest
		var old := 0
		for i in graves.size():
			if String(graves[i]["key"]) == "":
				old = i
				break
		graves.remove_at(old)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _bury:420")
	var used := {}
	zzt = LoadTrace.zz(zzt, "town_lives.gd _bury:421")
	for g: Dictionary in graves:
		used[int(g["at"])] = true
	zzt = LoadTrace.zz(zzt, "town_lives.gd _bury:423")
	var at := 0
	zzt = LoadTrace.zz(zzt, "town_lives.gd _bury:424")
	while used.has(at):
		at += 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _bury:426")
	f["grave"] = at
	zzt = LoadTrace.zz(zzt, "town_lives.gd _bury:427")
	graves.append({"n": f["n"], "at": at, "key": f["key"], "name": f["name"], "first": f["first"], "sex": f["sex"], "age": f["age"], "day": f["day"],
		"rel": f["rel"], "kin": String(holder(st, String((f["kin"] as Array)[0]))["name"]) if String(f["key"]) == "" else ""})
	zzt = LoadTrace.zz(zzt, "town_lives.gd _bury:429")
	st["rev"] = int(st["rev"]) + 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _bury:430")
	_news(st, int(f["day"]), "burial", {"n": f["n"]})


# ------------------------------------------------------------------ heirs

static func _take_post(st: Dictionary, store: Object, seed: int, key: String, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	(st["empty"] as Dictionary).erase(key)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:437")
	var late := holder(st, key)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:438")
	var late_age := age_of(st, key, day)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:439")
	var sworn := key in ((cfg()["sworn"] as Dictionary)["keys"] as Array)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:440")
	var kin := not sworn and _surname(String(late["name"])) != "" and _draw(seed, "heir_kin", day, 0, 0, 99) < 70
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:441")
	var sex := "f" if _draw(seed, "heir_sex", day, 0, 0, 1) == 0 else "m"
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:442")
	var age := _draw(seed, "heir_age", day, 0, 20, 33)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:443")
	var first := ""
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:444")
	var family := _surname(String(late["name"])) if kin else ""
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:445")
	var born := day - age * YEAR - _draw(seed, "heir_born", day, 0, 0, YEAR - 1)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:446")
	var grown: Array = st["grown"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:447")
	if not kin and not grown.is_empty():             # one who played at the well as a child
		var g: Dictionary = grown.pop_front()
		first = String(g["first"])
		family = _surname(String(g["name"]))
		sex = String(g["sex"])
		born = int(g["born"])
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:453")
	if first == "":
		first = _pick_name(st, store, seed, sex, day, 2)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:455")
	if family == "":
		var fam: Array = cfg()["surnames"]
		family = String(fam[_draw(seed, "heir_family", day, 0, 0, fam.size() - 1)])
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:458")
	var gap := late_age - (day - born) / YEAR
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:459")
	var rel := ""
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:460")
	if kin:
		rel = ("granddaughter" if sex == "f" else "grandson") if gap >= 40 else (("daughter" if sex == "f" else "son") if gap >= 17 else ("sister" if sex == "f" else "brother"))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:462")
	var title := String(((cfg()["titles"] as Dictionary).get(key, {}) as Dictionary).get(sex, ""))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:463")
	var speaker := "%s %s" % [first, family]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:464")
	st["n"] = int(st["n"]) + 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:465")
	(st["posts"] as Dictionary)[key] = {"n": int(st["n"]), "name": (title + " " + speaker).strip_edges(), "speaker": speaker, "first": first,
		"sex": sex, "home": String(late.get("home", "")), "since": day, "late": String(late["first"]), "rel": rel, "sworn": sworn,
		"was": (late.get("was", []) as Array) + [String(late["name"])]}
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:468")
	(st["born"] as Dictionary)[key] = born
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:469")
	(st["elders"] as Dictionary).erase(key)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:470")
	st["rev"] = int(st["rev"]) + 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:471")
	if store != null:
		_store_heir(st, store, seed, key, day)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _take_post:473")
	_news(st, day, "heir", {"key": key, "post": (st["posts"] as Dictionary)[key]})


## The heir as a Person under the post's key: the late keeper's trade, house and part of their nature and friends, and
## what they told at table of the player.
static func _store_heir(st: Dictionary, store: Object, seed: int, key: String, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var old := 0
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:480")
	var ids: Array = store.extra.keys()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:481")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:482")
	for id: int in ids:
		var k := String(store.extra[id].get("key", ""))
		if k.begins_with(LATE) and k.substr(k.find("_", LATE.length()) + 1) == key:
			old = id
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:486")
	if old == 0:
		return                                       # they joined the town's people on first talk, or never
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:488")
	var h: Dictionary = (st["posts"] as Dictionary)[key]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:489")
	var o: Dictionary = store.persons[old]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:490")
	var ox: Dictionary = store.extra[old]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:491")
	var kin := String(h["rel"]) != ""
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:492")
	var traits: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:493")
	for i in 8:
		var own := _draw(seed, "heir_traits", day, i, -40, 60)
		traits.append((int(o.traits[i]) + own) / 2 if kin else own)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:496")
	var quirks: Array = ["whistles", "hums_while_working", "curious", "whittles", "counts_everything", "fears_dark"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:497")
	var id: int = store.add_person({"key": key, "name": h["name"], "first": h["first"], "sex": h["sex"], "age_band": "adult",
		"role": store.token(int(o.role)), "job": ox.get("job", ""), "traits": traits, "quirks": [quirks[_draw(seed, "heir_quirk", day, 0, 0, quirks.size() - 1)]],
		"attributes": o.attributes, "wealth": maxi(20, int(o.wealth) / E.FX_ONE / 2), "faith": store.token(int(o.faith)),
		"table": ox.get("table", ""), "home": int(ox.get("home", 0)), "location": int(ox.get("home", 0))})
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:501")
	var p: Dictionary = store.persons[id]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:502")
	p.birth_tick = int((st["born"] as Dictionary)[key]) * DAY
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:503")
	p.parent = old if String(h["rel"]) in ["daughter", "son"] else 0
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:504")
	for r: Dictionary in store.info_of(old):       # what the late keeper knew of a player's deeds, at second hand
		var ev: Dictionary = store.event(int(r.event))
		if ev.is_empty() or (int(ev.flags) & E.E_PLAYER_INVOLVED) == 0 or (store.info.get(id, []) as Array).size() >= 3:
			continue
		store.add_info(id, int(r.event), int(r.hops) + 1, maxi(60, int(r.confidence) - 35), int(r.distortion), old, 120, day * DAY)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:509")
	var keep := E.B_KIN if kin else 0
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:510")
	for r: Dictionary in store.relationships(old):
		if (int(store.persons.get(int(r.to), {"flags": 0}).flags) & E.P_ALIVE) != 0:
			store.set_rel(id, int(r.to), int(r.opinion) / 2, int(r.familiarity) * 7 / 10 if not store.is_player(int(r.to)) else 0, int(r.bonds) & keep)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _store_heir:513")
	for from: int in ids:
		var r2: Dictionary = store.rel(from, old)
		if from != old and not r2.is_empty() and _townsman(store, from):
			store.set_rel(from, id, int(r2.opinion) / 2, int(r2.familiarity) * 7 / 10, int(r2.bonds) & keep)


# ------------------------------------------------------------------ children

static func _births(st: Dictionary, store: Object, seed: int, ctx: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	for x: Dictionary in st["expect"]:
		if int(x["day"]) <= day:
			_birth(st, store, seed, x, day)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:525")
	st["expect"] = (st["expect"] as Array).filter(func(x: Dictionary) -> bool: return int(x["day"]) > day)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:526")
	var due: Dictionary = st["due"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:527")
	var heads := _street(ctx)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:528")
	var pop := maxi(1, int(ctx.get("pop", 90)))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:529")
	var grew_pm := clampi(int((st["heads"] as Array)[2]) * 1000 / pop, -20, 20)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:530")
	due["birth"] = mini(int(due["birth"]) + heads * (int(rule("town_birth_pm")) + grew_pm) * (UNIT / 1000) / YEAR, 2 * UNIT)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:531")
	if int(due["birth"]) < UNIT or not (st["expect"] as Array).is_empty() or not (st["babies"] as Array).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:533")
	due["birth"] = int(due["birth"]) - UNIT
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:534")
	st["n"] = int(st["n"]) + 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:535")
	var x := {"n": int(st["n"]), "day": day + int(rule("foretell_days")), "key": "", "parent": "", "lot": "", "kin": ""}
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:536")
	var ks := _may_bear(st, seed, ctx, day)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:537")
	if not ks.is_empty() and _draw(seed, "birth_cast", day, 0, 0, 999) < int(rule("cast_birth_pm")):
		var key := String(ks[_draw(seed, "birth_whose", day, 0, 0, ks.size() - 1)])
		x["key"] = key
		x["parent"] = String(holder(st, key)["speaker"])
		x["lot"] = String(holder(st, key).get("home", ""))
	else:
		var near := (st["base"] as Dictionary).keys().filter(func(k: String) -> bool: return _surname(String(holder(st, k)["name"])) != "" and not k.begins_with("children_"))
		near.sort()
		var of := String(near[_draw(seed, "birth_kin", day, 0, 0, near.size() - 1)])
		x["kin"] = of
		x["parent"] = "%s %s" % [_pick_name(st, store, seed, "f", day, 3), _surname(String(holder(st, of)["name"]))]
		x["lot"] = String(holder(st, of).get("home", ""))
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:549")
	(st["expect"] as Array).append(x)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _births:550")
	st["rev"] = int(st["rev"]) + 1


static func _may_bear(st: Dictionary, _seed: int, ctx: Dictionary, day: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var ages: Array = _pair("birth_ages")
	zzt = LoadTrace.zz(zzt, "town_lives.gd _may_bear:555")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd _may_bear:556")
	var ks := (st["base"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _may_bear:557")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "town_lives.gd _may_bear:558")
	var f: Callable = ctx.get("spared", Callable())
	zzt = LoadTrace.zz(zzt, "town_lives.gd _may_bear:559")
	var spared: Dictionary = f.call() if f.is_valid() else {}
	zzt = LoadTrace.zz(zzt, "town_lives.gd _may_bear:560")
	for key: String in ks:
		var a := age_of(st, key, day)
		if key.begins_with("children_") or key in (cfg()["no_child"] as Array) or a < int(ages[0]) or a > int(ages[1]) \
				or (st["empty"] as Dictionary).has(key) or key in (st["spare"] as Array) or spared.has(key) \
				or day < int((st["used"] as Dictionary).get("child:" + String(holder(st, key)["name"]), -9999)) + int(rule("birth_rest_days")):
			continue
		out.append(key)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _may_bear:567")
	return out


static func _birth(st: Dictionary, store: Object, seed: int, x: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var key := String(x["key"])
	zzt = LoadTrace.zz(zzt, "town_lives.gd _birth:572")
	if key != "" and ((st["empty"] as Dictionary).has(key) or String(holder(st, key)["speaker"]) != String(x["parent"])):
		key = ""                                     # the parent did not live to see it: the house brings the child up
	zzt = LoadTrace.zz(zzt, "town_lives.gd _birth:574")
	var sex := "f" if _draw(seed, "birth_sex", day, 0, 0, 1) == 0 else "m"
	zzt = LoadTrace.zz(zzt, "town_lives.gd _birth:575")
	var first := _pick_name(st, store, seed, sex, day, 4)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _birth:576")
	(st["babies"] as Array).append({"n": x["n"], "first": first, "name": "%s %s" % [first, _surname(String(x["parent"]))], "sex": sex, "key": key,
		"parent": x["parent"], "kin": x["kin"], "lot": x["lot"], "born": day, "minds": _stand_in(st, key), "gifts": []})
	zzt = LoadTrace.zz(zzt, "town_lives.gd _birth:578")
	if key != "":
		(st["used"] as Dictionary)["child:" + String(holder(st, key)["name"])] = day
	zzt = LoadTrace.zz(zzt, "town_lives.gd _birth:580")
	st["rev"] = int(st["rev"]) + 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _birth:581")
	_news(st, day, "birth", {"n": x["n"]})


static func _stand_in(st: Dictionary, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	if key == "":
		return ""
	zzt = LoadTrace.zz(zzt, "town_lives.gd _stand_in:587")
	for k: Variant in (cfg()["stand_in"] as Dictionary)["keys"]:
		if String(k) != key and not (st["empty"] as Dictionary).has(String(k)) and not (st.get("away", {}) as Dictionary).has(String(k)):
			return String(k)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _stand_in:590")
	return ""


## The two at the well grow up: at fourteen one leaves the games for work, and the next child of the town (or a
## neighbour's) plays there. The old grow old.
static func _children(st: Dictionary, store: Object, seed: int, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	if posmod(day, 30) != 0:
		return
	zzt = LoadTrace.zz(zzt, "town_lives.gd _children:598")
	for i in 2:
		var key := "children_%d" % i
		if not (st["base"] as Dictionary).has(key) or age_of(st, key, day) < int(rule("grown_age")):
			continue
		var was := holder(st, key)
		var grown: Array = st["grown"]
		grown.append({"first": was["first"], "name": was["speaker"], "sex": was["sex"], "born": st["born"][key]})
		if grown.size() > 4:
			grown.pop_front()
		var next := {}
		for k: Dictionary in st["kids"]:
			if (day - int(k["born"])) / YEAR >= int(rule("play_age")):
				next = k
				break
		if next.is_empty():
			var sex := "f" if _draw(seed, "child_sex", day, i, 0, 1) == 0 else "m"
			var fam: Array = cfg()["surnames"]
			var first := _pick_name(st, store, seed, sex, day, 5 + i)
			next = {"first": first, "name": "%s %s" % [first, fam[_draw(seed, "child_family", day, i, 0, fam.size() - 1)]], "sex": sex,
				"born": day - _draw(seed, "child_age", day, i, 5 * YEAR, 8 * YEAR)}
		else:
			(st["kids"] as Array).erase(next)
		st["n"] = int(st["n"]) + 1
		(st["posts"] as Dictionary)[key] = {"n": int(st["n"]), "name": next["name"], "speaker": next["name"], "first": next["first"], "sex": next["sex"],
			"home": String(was.get("home", "")), "since": day, "late": "", "rel": "", "sworn": false, "was": []}
		st["born"][key] = int(next["born"])
		if store != null:
			var pid := int(store.person_by_key(StringName(key)))
			if pid != 0:
				store.extra[pid]["key"] = StringName("%s%d_%s" % ["grown_", int(st["n"]), key])
				store.extra[pid]["age_band"] = &"youth"
		st["rev"] = int(st["rev"]) + 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _children:630")
	for key: String in st["base"]:
		if not key.begins_with("children_") and not (st["elders"] as Dictionary).has(key) and age_of(st, key, day) >= int(rule("elder_age")):
			(st["elders"] as Dictionary)[key] = true
			if store != null:
				var pid := int(store.person_by_key(StringName(key)))
				if pid != 0:
					store.extra[pid]["age_band"] = &"elder"
			st["rev"] = int(st["rev"]) + 1


# ------------------------------------------------------------------ what is asked of it

static func _news(st: Dictionary, day: int, kind: String, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var list: Array = st["news"]
	zzt = LoadTrace.zz(zzt, "town_lives.gd _news:644")
	var row := d.duplicate(true)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _news:645")
	row["id"] = int((list.back() as Dictionary)["id"]) + 1 if not list.is_empty() else 1
	zzt = LoadTrace.zz(zzt, "town_lives.gd _news:646")
	row["day"] = day
	zzt = LoadTrace.zz(zzt, "town_lives.gd _news:647")
	row["kind"] = kind
	zzt = LoadTrace.zz(zzt, "town_lives.gd _news:648")
	list.append(row)
	zzt = LoadTrace.zz(zzt, "town_lives.gd _news:649")
	if list.size() > NEWS_KEEP:
		list.pop_front()


## The full names of the town's first people who are no more.
static func gone_names(st: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_lives.gd gone_names:656")
	for key: String in st.get("empty", {}):
		out.append(String(holder(st, key)["name"]))
	zzt = LoadTrace.zz(zzt, "town_lives.gd gone_names:658")
	for key: String in st.get("posts", {}):
		if String((st["posts"][key] as Dictionary)["late"]) != "":
			out.append(String((st["base"][key] as Dictionary)["name"]))
	zzt = LoadTrace.zz(zzt, "town_lives.gd gone_names:661")
	return out


static func funeral(st: Dictionary, n: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for f: Dictionary in st.get("funerals", []):
		if int(f["n"]) == n:
			return f
	zzt = LoadTrace.zz(zzt, "town_lives.gd funeral:668")
	return {}


static func baby(st: Dictionary, n: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for b: Dictionary in st.get("babies", []):
		if int(b["n"]) == n:
			return b
	zzt = LoadTrace.zz(zzt, "town_lives.gd baby:675")
	return {}


## The next of the walked people the rules will take, as things stand: {day, key} or {} within `days`. Asked of a copy;
## nothing happens. (Tests ask which day it is; the day itself must still be lived.)
static func next_death(st: Dictionary, ctx: Dictionary, days: int = 3 * YEAR) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := st.duplicate(true)
	zzt = LoadTrace.zz(zzt, "town_lives.gd next_death:682")
	var had := (c["funerals"] as Array).size()
	zzt = LoadTrace.zz(zzt, "town_lives.gd next_death:683")
	for day in range(int(c["day"]) + 1, int(c["day"]) + days + 1):
		_live_day(c, null, ctx, day)
		c["day"] = day
		for f: Dictionary in c["funerals"]:
			if String(f["key"]) != "" and int(f["died"]) == day:
				return {"day": day, "key": f["key"], "had": had}
	zzt = LoadTrace.zz(zzt, "town_lives.gd next_death:689")
	return {}


## Where `key` is instead of at the day's own work: {} (their own day), {zone, activity[, grave]}, or {as: post} (mind
## that post while its keeper is at home).
static func plan(st: Dictionary, key: String, day: int, minute: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if st.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "town_lives.gd plan:697")
	if (st["empty"] as Dictionary).has(key):
		return {"zone": "homes", "activity": "asleep", "source": "lives:empty"}
	zzt = LoadTrace.zz(zzt, "town_lives.gd plan:699")
	var gone: Dictionary = st.get("away", {})          # out on the road with a player (ValleyFriends); somebody may mind the post
	zzt = LoadTrace.zz(zzt, "town_lives.gd plan:700")
	if gone.has(key):
		return {"zone": "homes", "activity": "asleep", "source": "lives:away"}
	zzt = LoadTrace.zz(zzt, "town_lives.gd plan:702")
	for f: Dictionary in st["funerals"]:
		if int(f["day"]) == day and key in (f["with"] as Array) \
				and AiData.in_window(minute, AiData.parse_hm(String(rule("gather"))), AiData.parse_hm(String(_pair("burial")[1]))):
			return {"zone": "burying", "activity": "mourning", "source": "lives:burial", "grave": int(f["grave"])}
	zzt = LoadTrace.zz(zzt, "town_lives.gd plan:706")
	for b: Dictionary in st["babies"]:
		if day - int(b["born"]) >= int(rule("home_days")):
			continue
		if String(b["key"]) == key:
			var h: Array = _pair("home_hours")
			var out := AiData.in_window(minute, AiData.parse_hm(String(h[0])), AiData.parse_hm(String(h[1])))
			return {"zone": "homes", "activity": "seated_home_door" if out else "asleep", "source": "lives:child"}
		if String(b["minds"]) == key:
			return {"as": String(b["key"])}
	zzt = LoadTrace.zz(zzt, "town_lives.gd plan:715")
	for k: String in gone:
		if String((gone[k] as Dictionary).get("minds", "")) == key:
			return {"as": k}
	zzt = LoadTrace.zz(zzt, "town_lives.gd plan:718")
	return {}


## Dresses a resident row ({name, speaker, look, ...}, ResidentScheduleTable.people) as whoever holds the post now. True
## when that changed them.
static func dress(st: Dictionary, row: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if st.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:726")
	var key := String(row["key"])
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:727")
	var h: Dictionary = (st["posts"] as Dictionary).get(key, {})
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:728")
	var elder: bool = (st["elders"] as Dictionary).has(key)
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:729")
	var gen := int(h.get("n", 0)) * 2 + (1 if elder else 0)
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:730")
	if int(row.get("gen", 0)) == gen:
		return false
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:732")
	row["gen"] = gen
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:733")
	if not row.has("was"):
		row["was"] = {"name": row["name"], "speaker": row["speaker"], "look": row["look"]}
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:735")
	var was: Dictionary = row["was"]                 # a load may bring the first keeper back
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:736")
	row["name"] = String(was["name"])
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:737")
	row["speaker"] = String(was["speaker"])
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:738")
	var look: Dictionary = (was["look"] as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:739")
	if not h.is_empty():
		row["name"] = String(h["name"])
		row["speaker"] = String(h["speaker"])
		look["sex"] = String(h["sex"])
		if not key.begins_with("children_"):
			look["age_band"] = "adult"
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:745")
	if elder:
		look["age_band"] = "elder"
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:747")
	row["look"] = look
	zzt = LoadTrace.zz(zzt, "town_lives.gd dress:748")
	return true


## `text` with the names of the town's first keepers put right: "Matron Edyth Barrow" is said of whoever is healer now.
static func renamed(st: Dictionary, key: String, text: String) -> String:
	var zzt := Time.get_ticks_usec()
	if st.is_empty() or not (st["posts"] as Dictionary).has(key):
		return text
	zzt = LoadTrace.zz(zzt, "town_lives.gd renamed:755")
	var was: Dictionary = (st["base"] as Dictionary)[key]
	zzt = LoadTrace.zz(zzt, "town_lives.gd renamed:756")
	var now: Dictionary = (st["posts"] as Dictionary)[key]
	zzt = LoadTrace.zz(zzt, "town_lives.gd renamed:757")
	var speaker := String(was["speaker"])
	zzt = LoadTrace.zz(zzt, "town_lives.gd renamed:758")
	var first := ValleyNames.first_of(speaker)
	zzt = LoadTrace.zz(zzt, "town_lives.gd renamed:759")
	var title := String(was["name"]).trim_suffix(speaker).strip_edges()
	zzt = LoadTrace.zz(zzt, "town_lives.gd renamed:760")
	var out := text.replace(String(was["name"]), String(now["name"])).replace(speaker, String(now["speaker"]))
	zzt = LoadTrace.zz(zzt, "town_lives.gd renamed:761")
	if title != "":
		var t2 := String(now["name"]).trim_suffix(String(now["speaker"])).strip_edges()
		out = out.replace("%s %s" % [title, first], ("%s %s" % [t2, String(now["first"])]).strip_edges())
	zzt = LoadTrace.zz(zzt, "town_lives.gd renamed:764")
	return out.replace(first, String(now["first"]))
