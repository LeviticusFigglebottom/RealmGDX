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
	return AiData.load_doc(DOC)


static func rule(key: String) -> Variant:
	return (cfg()["rules"] as Dictionary)[key]


static func _pair(key: String) -> Array:
	return rule(key) as Array


static func word(key: String) -> String:
	return String((cfg()["words"] as Dictionary).get(key, ""))


static func trade(key: String) -> String:
	return String((cfg()["trades"] as Dictionary).get(key, "of Belorgard"))


# ------------------------------------------------------------------ the town as it opens

## `people`: rows {key, name, speaker, home, sex, age_band} of everyone with a post (ValleyDeeds.lives_people).
static func begin(day: int, seed: int, people: Array) -> Dictionary:
	var st := {"v": 1, "day": day, "n": 0, "rev": 0, "born": {}, "base": {}, "posts": {}, "empty": {}, "elders": {},
		"due": {}, "last_cast": -9999, "last_town": -9999, "last_key": "", "year": [], "funerals": [], "graves": [],
		"expect": [], "babies": [], "kids": [], "grown": [], "used": {}, "news": [], "seen": {}, "said": {}, "spare": [],
		"heads": [day, 0, 0]}
	var phase: Dictionary = rule("phase_pm")
	for k: String in ["cast", "town", "birth"]:
		var p: Array = phase[k]
		(st["due"] as Dictionary)[k] = UNIT / 1000 * _draw(seed, "phase_" + k, 0, 0, int(p[0]), int(p[1]))
	var ages: Dictionary = cfg()["ages"]
	for r_v: Variant in people:
		var r := r_v as Dictionary
		var key := String(r["key"])
		(st["base"] as Dictionary)[key] = r.duplicate()
		(st["born"] as Dictionary)[key] = day - int(ages.get(key, 35)) * YEAR - _draw(seed, key, 1, 0, 0, YEAR - 1)
	return st


## The people with posts as TownLives.begin wants them, from a ResidentScheduleTable's rows.
static func rows_of(table_people: Array) -> Array:
	var out: Array = []
	for p: Dictionary in table_people:
		if String(p["key"]).begins_with("family_"):          # a child of the player's own house is his household's to tell of (ValleyHousehold)
			continue
		var was: Dictionary = p.get("was", p)            # an heir's row, of a journey left for this one
		var lk: Dictionary = was.get("look", {})
		out.append({"key": String(p["key"]), "name": String(was["name"]), "speaker": String(was["speaker"]), "home": String(p.get("home", "")),
			"sex": String(lk.get("sex", "m")), "age_band": String(lk.get("age_band", "adult"))})
	return out


## People of the town who are drawn and scheduled elsewhere (the stable's keeper): they join these lives with their death, so that
## they are buried and somebody takes their post like any other. A town where nobody touched them stays as it was.
static func admit_dead(st: Dictionary, store: Object, day: int) -> void:
	var rows: Dictionary = (cfg()["outside"] as Dictionary)["people"]
	for key: String in rows:
		var id := int(store.person_by_key(StringName(key)))
		if id == 0 or (st["base"] as Dictionary).has(key) or (int(store.persons[id].flags) & E.P_ALIVE) != 0:
			continue
		var r: Dictionary = (rows[key] as Dictionary).duplicate()
		var age := int(r["age"])
		r.erase("age")
		r["key"] = key
		(st["base"] as Dictionary)[key] = r
		(st["born"] as Dictionary)[key] = day - age * YEAR


## The first holder of `key` is dead: nobody has the post, or somebody else.
static func first_gone(store: Object, key: String) -> bool:
	if store == null:
		return false
	if ((store.lives as Dictionary).get("posts", {}) as Dictionary).has(key) or ((store.lives as Dictionary).get("empty", {}) as Dictionary).has(key):
		return true
	var id := int(store.person_by_key(StringName(key)))
	return id != 0 and (int(store.persons[id].flags) & E.P_ALIVE) == 0


static func _draw(seed: int, what: String, day: int, n: int, lo: int, hi: int) -> int:
	return RealmRng.draw_int_range(seed, AiData.key_id("lives:" + what), RealmRng.STREAM_DEM_DEATH, day, n, lo, hi)


static func age_of(st: Dictionary, key: String, day: int) -> int:
	return (day - int((st["born"] as Dictionary).get(key, day - 35 * YEAR))) / YEAR


static func death_pm(age: int) -> int:
	for b: Variant in _pair("death_pm"):
		if age < int((b as Array)[0]):
			return int((b as Array)[1])
	return 400


## Hunger and plague as the Chronicle counts them: a thousandth of the common toll. `ctx`: food_pm, plague.
static func toll_pm(ctx: Dictionary) -> int:
	var m := 1000 + 4 * maxi(0, 500 - int(ctx.get("food_pm", 600)))
	return (m * 4 if bool(ctx.get("plague", false)) else m) * planted_toll


# ------------------------------------------------------------------ who they are now

## Whoever holds `key` now: {name, first, sex, age_band, heir} (the resident of the town's first day when nobody died).
static func holder(st: Dictionary, key: String) -> Dictionary:
	if (st["posts"] as Dictionary).has(key):
		return (st["posts"] as Dictionary)[key]
	var b: Dictionary = (st["base"] as Dictionary).get(key, {})
	var sp := String(b.get("speaker", ""))
	return {"name": String(b.get("name", "")), "speaker": sp, "first": ValleyNames.first_of(sp), "sex": String(b.get("sex", "m")),
		"home": String(b.get("home", ""))}


static func _surname(name: String) -> String:
	var w := name.split(" ", false)
	return "" if w.size() < 2 or " of " in name else w[w.size() - 1]


## The family name of `who` ({name, speaker}). A theme may call them otherwise than the name their post is written under: then it is
## the name they are spoken to by that has it, or has none.
static func _family(who: Dictionary) -> String:
	var s := _surname(String(who["name"]))
	var sp := String(who.get("speaker", ""))
	if s == "" or sp == "" or s in sp:
		return s
	return "" if _surname(sp) == ValleyNames.first_of(sp) else _surname(sp)      # ("Old Ukko" has a first name and no other)


## First names spoken for: everybody living here, and with `dead` those who lie in the burying ground or lived here once.
static func _taken(st: Dictionary, store: Object, dead: bool) -> Dictionary:
	var t := {}
	for key: String in st["base"]:
		t[String(holder(st, key)["first"])] = true
		if dead:
			t[ValleyNames.first_of(String((st["base"][key] as Dictionary).get("speaker", "")))] = true
	for list: String in ["babies", "kids", "grown"] + (["graves", "funerals"] if dead else []):
		for r: Dictionary in st[list]:
			t[String(r["first"])] = true
	for r: Dictionary in st["expect"]:
		t[ValleyNames.first_of(String(r["parent"]))] = true
	if store != null:
		for id: int in store.names:
			if dead or (int(store.persons.get(id, {"flags": 0}).flags) & E.P_ALIVE) != 0:
				t[ValleyNames.first_of(String((store.names[id] as Dictionary).get("name", "")))] = true
	return t


## A name nobody has or had; when the town has used them all, one that nobody living has.
static func _pick_name(st: Dictionary, store: Object, seed: int, sex: String, day: int, n: int) -> String:
	var pool: Array = HomeCast.name_pool(sex) if HomeCast.on() else (cfg()["names"] as Dictionary)[sex]
	var start := _draw(seed, "name", day, n, 0, pool.size() - 1)
	var taken := _taken(st, store, true)
	if pool.all(func(nm: String) -> bool: return taken.has(nm)):
		taken = _taken(st, store, false)
	return ValleyNames.pick(pool, start, taken)


# ------------------------------------------------------------------ the days

## Brings the town from the last day it lived to `to_day`. `ctx`: seed, pop, food_pm, plague, fell (key -> cause: who
## died by another's hand, with the levy or a blade), spared (Callable() -> Dictionary of keys nobody may take now). `store` null: a dry run on a copy.
## Returns the keys whose posts were filled again.
static func advance(st: Dictionary, store: Object, ctx: Dictionary, to_day: int) -> Array:
	var filled: Array = []
	for day in range(int(st["day"]) + 1, to_day + 1):
		filled.append_array(_live_day(st, store, ctx, day))
		st["day"] = day
	return filled


static func _live_day(st: Dictionary, store: Object, ctx: Dictionary, day: int) -> Array:
	var seed := int(ctx.get("seed", 1))
	_expire(st, day)
	_heads(st, ctx, day)
	var filled: Array = []
	for f: Dictionary in st["funerals"]:
		if int(f["day"]) == day:
			_bury(st, f)
	var empty: Dictionary = st["empty"]
	var ks := empty.keys()
	ks.sort()
	for key: String in ks:
		if day >= int(empty[key]) and not planted_no_heirs:
			_take_post(st, store, seed, key, day)
			filled.append(key)
	var fell: Dictionary = ctx.get("fell", {})
	for key: String in filled:
		fell.erase(key)
	for key: String in fell.keys():
		if (st["base"] as Dictionary).has(key) and not empty.has(key):
			_die(st, store, seed, key, day, String(fell[key]))
	_children(st, store, seed, day)
	_births(st, store, seed, ctx, day)
	_deaths(st, store, seed, ctx, day)
	return filled


static func _expire(st: Dictionary, day: int) -> void:
	var talk := int(rule("talk_days"))
	st["funerals"] = (st["funerals"] as Array).filter(func(f: Dictionary) -> bool: return day - int(f["died"]) <= talk)
	st["year"] = (st["year"] as Array).filter(func(d: int) -> bool: return day - d < YEAR)
	var cradle := int(rule("cradle_days"))
	for b: Dictionary in st["babies"]:
		if day - int(b["born"]) > cradle:
			(st["kids"] as Array).append({"first": b["first"], "name": b["name"], "sex": b["sex"], "born": b["born"]})
	st["babies"] = (st["babies"] as Array).filter(func(b: Dictionary) -> bool: return day - int(b["born"]) <= cradle)
	while (st["kids"] as Array).size() > 12:
		(st["kids"] as Array).pop_front()
	# What was said of a matter is forgotten with it.
	var live := {}
	for list: String in ["funerals", "babies", "expect"]:
		for r: Dictionary in st[list]:
			live[int(r["n"])] = true
	for key: String in st["posts"]:
		live[int((st["posts"][key] as Dictionary)["n"])] = true
	var said: Dictionary = st["said"]
	for k: String in said.keys():
		if not live.has(int(k.get_slice(":", 0))):
			said.erase(k)


## Of the town's heads, those the walked people know (rules.street).
static func _street(ctx: Dictionary) -> int:
	return mini(int(ctx.get("pop", 90)), int(rule("street")))


## The Chronicle's own head count, once a year: what the town grew by.
static func _heads(st: Dictionary, ctx: Dictionary, day: int) -> void:
	var h: Array = st["heads"]
	var pop := int(ctx.get("pop", 90))
	if int(h[1]) == 0:
		st["heads"] = [day, pop, 0]
	elif day - int(h[0]) >= YEAR:
		st["heads"] = [day, pop, pop - int(h[1])]


# ------------------------------------------------------------------ deaths

static func _deaths(st: Dictionary, store: Object, seed: int, ctx: Dictionary, day: int) -> void:
	var due: Dictionary = st["due"]
	var toll := toll_pm(ctx)
	var hazard := 0
	var ks := (st["born"] as Dictionary).keys()
	ks.sort()
	for key: String in ks:
		if not key.begins_with("children_"):
			hazard += death_pm(age_of(st, key, day))
	due["cast"] = mini(int(due["cast"]) + hazard * toll * (UNIT / 1_000_000) / YEAR, 2 * UNIT)
	var others := maxi(0, _street(ctx) - ks.size())
	due["town"] = mini(int(due["town"]) + others * int(rule("town_death_pm")) * toll * (UNIT / 1_000_000) / YEAR, 2 * UNIT)
	if (st["funerals"] as Array).any(func(f: Dictionary) -> bool: return int(f["day"]) >= day):
		return                                   # one burial at a time
	if int(due["cast"]) >= UNIT and day - int(st["last_cast"]) >= int(rule("gap_days")) * (1 if planted_toll == 1 else 0) \
			and (st["year"] as Array).size() < int(rule("year_max")) * planted_toll and (st["empty"] as Dictionary).is_empty():
		var key := _whom(st, seed, ctx, day)
		if key != "":
			due["cast"] = int(due["cast"]) - UNIT
			(st["year"] as Array).append(day)
			_die(st, store, seed, key, day, _cause(st, seed, ctx, key, day))
			return
	if int(due["town"]) >= UNIT and day - int(st["last_town"]) >= int(rule("town_gap_days")):
		due["town"] = int(due["town"]) - UNIT
		st["last_town"] = day
		_town_death(st, store, seed, ctx, day)


## Whom it takes: by age, never one who is spared, nor two keepers one after another. "" when nobody may be taken.
static func _whom(st: Dictionary, seed: int, ctx: Dictionary, day: int) -> String:
	var spared: Dictionary = {}
	if not planted_no_spare:
		for k: Variant in (cfg()["spare"] as Dictionary)["always"]:
			spared[String(k)] = true
		for k: Variant in st["spare"]:
			spared[String(k)] = true
		var f: Callable = ctx.get("spared", Callable())
		if f.is_valid():
			spared.merge(f.call() as Dictionary)
	var keepers: Array = (cfg()["keepers"] as Dictionary)["keys"]
	var keys: Array = []
	var weights: Array = []
	var ks := (st["born"] as Dictionary).keys()
	ks.sort()
	for key: String in ks:
		if key.begins_with("children_") or spared.has(key) or (st["empty"] as Dictionary).has(key):
			continue
		if key in keepers and String(st["last_key"]) in keepers:
			continue
		keys.append(key)
		weights.append(float(death_pm(age_of(st, key, day))))
	if keys.is_empty():
		return ""
	return String(keys[maxi(0, RealmRng.pick_weighted(weights, seed, AiData.key_id("lives:whom"), RealmRng.STREAM_DEM_DEATH, day))])


static func _cause(st: Dictionary, seed: int, ctx: Dictionary, key: String, day: int) -> String:
	if bool(ctx.get("plague", false)):
		return "plague"
	if int(ctx.get("food_pm", 600)) < 250:
		return "hunger"
	var old := key == "" or age_of(st, key, day) >= int(rule("elder_age"))
	if old and posmod(day, YEAR) >= 270 and _draw(seed, "cause", day, 1, 0, 1) == 0:
		return "winter"
	if old:
		return "age"
	return "sickness" if _draw(seed, "cause", day, 2, 0, 2) < 2 else "hurt"


## One of the walked people dies this morning: the post falls empty, the burial is tomorrow.
static func _die(st: Dictionary, store: Object, seed: int, key: String, day: int, cause: String) -> void:
	var h := holder(st, key)
	(st.get("fallen", {}) as Dictionary).erase(key)        # taken up from where they lay
	st["n"] = int(st["n"]) + 1
	st["last_cast"] = day
	st["last_key"] = key
	var wait: Array = _pair("heir_days")
	(st["empty"] as Dictionary)[key] = day + _draw(seed, "heir_days", day, 0, int(wait[0]), int(wait[1]))
	var pid := int(store.person_by_key(StringName(key))) if store != null else 0
	var f := {"n": int(st["n"]), "key": key, "name": String(h["name"]), "first": String(h["first"]), "sex": String(h["sex"]),
		"age": age_of(st, key, day), "died": day, "day": day + 1, "cause": cause, "rel": "", "kin": [], "with": [], "came": [],
		"grave": -1, "person": pid}
	if pid != 0:
		_store_death(store, pid, key, int(st["n"]), day, cause)
		var close := _close_to(store, pid)
		f["kin"] = close[0]
		f["with"] = _mourners(st, close[1] as Array, key)
	else:
		f["with"] = _mourners(st, [], key)
	(st["funerals"] as Array).append(f)
	st["rev"] = int(st["rev"]) + 1
	_news(st, day, "death", {"n": f["n"]})


static func _store_death(store: Object, pid: int, key: String, n: int, day: int, cause: String) -> void:
	var p: Dictionary = store.persons[pid]
	p.flags = int(p.flags) & ~E.P_ALIVE
	p.death_tick = day * DAY
	store.extra[pid]["key"] = StringName("%s%d_%s" % [LATE, n, key])
	store.goals.erase(pid)
	store.schedule.erase(pid)
	for t: String in ["persons", "goals", "schedule"]:
		store._touch(t, pid)
	var ev: int = store.emit_event(&"Death", [[pid, E.R_VICTIM]], int(store.settlement_id), E.FX_ONE, StringName(cause),
		[0, 0], [0, 0], 0, E.O_CHRONICLE, 0, day * DAY)
	var ids: Array = store.persons.keys()
	ids.sort()
	for id: int in ids:
		if id != pid and _townsman(store, id) and (int(store.rel(id, pid).get("familiarity", 0)) >= 200 or int(store.bonds(id, pid)) & E.B_KIN):
			store.add_info(id, ev, 0, 255, 0, 0, 200, day * DAY)


## `pid` was taken for dead and is not (InnDeedsBridge.living_wins): their flag, and when the town has mourned them since, their post,
## the grave and the word of it are taken back. False when they were alive all along, or an heir has the post.
static func never_died(store: Object, pid: int) -> bool:
	if not store.persons.has(pid) or (int(store.persons[pid].flags) & E.P_ALIVE) != 0:
		return false
	var st: Dictionary = store.lives
	var key := String(store.extra[pid].get("key", ""))
	if key.begins_with(LATE):
		key = key.substr(key.find("_", LATE.length()) + 1)
		if not (st.get("empty", {}) as Dictionary).has(key):
			return false
		(st["empty"] as Dictionary).erase(key)
		var gone := {}
		for f: Dictionary in st["funerals"]:
			if int(f["person"]) == pid:
				gone[int(f["n"])] = true
		for list: String in ["funerals", "graves", "news"]:
			st[list] = (st[list] as Array).filter(func(r: Dictionary) -> bool: return not gone.has(int(r.get("n", -1))))
		st["rev"] = int(st["rev"]) + 1
		store.extra[pid]["key"] = StringName(key)
		store._touch("extra", pid)
		var word := E.event_kind(&"Death")
		for ev: int in store.events.keys():
			if int(store.events[ev].kind) == word and int(store.events[ev].actors[0][0]) == pid:
				for who: int in store.info:
					var rows: Array = store.info[who]
					var kept := rows.filter(func(r: Dictionary) -> bool: return int(r.event) != ev)
					if kept.size() != rows.size():
						store.info[who] = kept
						store._touch("info", who)
				store.events.erase(ev)
				store._touch("events", ev)
	store.persons[pid].flags = int(store.persons[pid].flags) | E.P_ALIVE
	store.persons[pid].death_tick = -1
	store._touch("persons", pid)
	return true


static func _townsman(store: Object, id: int) -> bool:
	var fl := int(store.persons[id].flags)
	return (fl & E.P_ALIVE) != 0 and (fl & (E.P_PLAYER | E.P_OUTLAW | E.P_CAPTIVE)) == 0 and not store.is_visitor(id)


## [kin keys, everybody by how near they stood to `pid`], living townsfolk.
static func _close_to(store: Object, pid: int) -> Array:
	var kin: Array = []
	var near: Array = []
	var ids: Array = store.persons.keys()
	ids.sort()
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
	near.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	return [kin, near.map(func(a: Array) -> String: return a[1])]


## The living townsfolk (ids) who stood near `pid`, the nearest first: kin before friends.
static func close_to(store: Object, pid: int) -> Array:
	return (_close_to(store, pid)[1] as Array).map(func(k: String) -> int: return int(store.person_by_key(StringName(k)))).filter(func(id: int) -> bool: return id != 0)


## Who stands at the graveside: the nearest, the priest, and neighbours to make six. The night watch sleeps.
static func _mourners(st: Dictionary, near: Array, dead: String) -> Array:
	var out: Array = []
	for k: Variant in ["odile_vane"] + near + ["wendel_marsh", "edyth_barrow", "vela_loom", "rowan_ash", "maelis_coin", "dain_copper", "tessa_road"]:
		var key := String(k)
		if key == dead or key in out or key in ["lyra_fenwick", "night_watch"] or not (st["base"] as Dictionary).has(key) or (st["empty"] as Dictionary).has(key):
			continue
		out.append(key)
		if out.size() >= 6:
			break
	return out


## One of the households behind the other doors: somebody's mother, uncle, cousin.
static func _town_death(st: Dictionary, store: Object, seed: int, ctx: Dictionary, day: int) -> void:
	var ks := (st["base"] as Dictionary).keys()
	ks.sort()
	ks = ks.filter(func(k: String) -> bool: return not k.begins_with("children_") and not (st["empty"] as Dictionary).has(k) and _surname(String(holder(st, k)["name"])) != "")
	if ks.is_empty():
		return
	var key := String(ks[_draw(seed, "town_kin", day, 0, 0, ks.size() - 1)])
	var rels: Array = (cfg()["relations"] as Array).filter(func(r: Dictionary) -> bool:
		return not (st["used"] as Dictionary).has("%s:%s" % [holder(st, key)["name"], r["id"]]) and age_of(st, key, day) < int(r.get("under", 200)))
	var rel: Dictionary = rels[_draw(seed, "town_rel", day, 0, 0, rels.size() - 1)]
	if bool(rel.get("once", false)):
		(st["used"] as Dictionary)["%s:%s" % [holder(st, key)["name"], rel["id"]]] = true
	st["n"] = int(st["n"]) + 1
	var first := _pick_name(st, store, seed, String(rel["sex"]), day, 1)
	var a: Array = rel["age"]
	var kin_h := holder(st, key)
	(st["funerals"] as Array).append({"n": int(st["n"]), "key": "", "name": "%s %s" % [first, _surname(String(kin_h["name"]))], "first": first,
		"sex": String(rel["sex"]), "age": mini(94, age_of(st, key, day) + _draw(seed, "town_age", day, 0, int(a[0]), int(a[1]))), "died": day,
		"day": day + 1, "cause": _cause(st, seed, ctx, "", day), "rel": String(rel["word"]), "kin": [key], "with": _mourners(st, [key], ""),
		"came": [], "grave": -1, "person": 0})
	st["rev"] = int(st["rev"]) + 1
	_news(st, day, "death", {"n": int(st["n"])})


static func _bury(st: Dictionary, f: Dictionary) -> void:
	var graves: Array = st["graves"]
	var cap := int(rule("graves_max"))
	if graves.size() >= cap:                       # the oldest plot is used again; a keeper's stone stands longest
		var old := 0
		for i in graves.size():
			if String(graves[i]["key"]) == "":
				old = i
				break
		graves.remove_at(old)
	var used := {}
	for g: Dictionary in graves:
		used[int(g["at"])] = true
	var at := 0
	while used.has(at):
		at += 1
	f["grave"] = at
	graves.append({"n": f["n"], "at": at, "key": f["key"], "name": f["name"], "first": f["first"], "sex": f["sex"], "age": f["age"], "day": f["day"],
		"rel": f["rel"], "kin": String(holder(st, String((f["kin"] as Array)[0]))["name"]) if String(f["key"]) == "" else ""})
	st["rev"] = int(st["rev"]) + 1
	_news(st, int(f["day"]), "burial", {"n": f["n"]})


# ------------------------------------------------------------------ heirs

static func _take_post(st: Dictionary, store: Object, seed: int, key: String, day: int) -> void:
	(st["empty"] as Dictionary).erase(key)
	var late := holder(st, key)
	var late_age := age_of(st, key, day)
	var sworn := key in ((cfg()["sworn"] as Dictionary)["keys"] as Array)
	var kin := not sworn and _family(late) != "" and _draw(seed, "heir_kin", day, 0, 0, 99) < 70
	var sex := "f" if _draw(seed, "heir_sex", day, 0, 0, 1) == 0 else "m"
	var age := _draw(seed, "heir_age", day, 0, 20, 33)
	var first := ""
	var family := _family(late) if kin else ""
	var born := day - age * YEAR - _draw(seed, "heir_born", day, 0, 0, YEAR - 1)
	var grown: Array = st["grown"]
	if not kin and not grown.is_empty():             # one who played at the well as a child
		var g: Dictionary = grown.pop_front()
		first = String(g["first"])
		family = _surname(String(g["name"]))
		sex = String(g["sex"])
		born = int(g["born"])
	if (cfg()["outside"] as Dictionary)["people"].has(key) and sex != String(late["sex"]):      # her yard is spoken of as a woman's
		sex = String(late["sex"])
		first = ""
	if first == "":
		first = _pick_name(st, store, seed, sex, day, 2)
	if family == "":
		var fam: Array = HomeCast.name_pool("family") if HomeCast.on() else cfg()["surnames"]
		family = String(fam[_draw(seed, "heir_family", day, 0, 0, fam.size() - 1)])
	var gap := late_age - (day - born) / YEAR
	var rel := ""
	if kin:
		rel = ("granddaughter" if sex == "f" else "grandson") if gap >= 40 else (("daughter" if sex == "f" else "son") if gap >= 17 else ("sister" if sex == "f" else "brother"))
	var title := String(((cfg()["titles"] as Dictionary).get(key, {}) as Dictionary).get(sex, ""))
	var speaker := "%s %s" % [first, family]
	st["n"] = int(st["n"]) + 1
	(st["posts"] as Dictionary)[key] = {"n": int(st["n"]), "name": (title + " " + speaker).strip_edges(), "speaker": speaker, "first": first,
		"sex": sex, "home": String(late.get("home", "")), "since": day, "late": String(late["first"]), "rel": rel, "sworn": sworn,
		"was": (late.get("was", []) as Array) + [String(late["name"])]}
	(st["born"] as Dictionary)[key] = born
	(st["elders"] as Dictionary).erase(key)
	st["rev"] = int(st["rev"]) + 1
	if store != null:
		_store_heir(st, store, seed, key, day)
	_news(st, day, "heir", {"key": key, "post": (st["posts"] as Dictionary)[key]})


## The heir as a Person under the post's key: the late keeper's trade, house and part of their nature and friends, and
## what they told at table of the player.
static func _store_heir(st: Dictionary, store: Object, seed: int, key: String, day: int) -> void:
	var old := 0
	var ids: Array = store.extra.keys()
	ids.sort()
	for id: int in ids:
		var k := String(store.extra[id].get("key", ""))
		if k.begins_with(LATE) and k.substr(k.find("_", LATE.length()) + 1) == key:
			old = id
	if old == 0:
		return                                       # they joined the town's people on first talk, or never
	var h: Dictionary = (st["posts"] as Dictionary)[key]
	var o: Dictionary = store.persons[old]
	var ox: Dictionary = store.extra[old]
	var kin := String(h["rel"]) != ""
	var traits: Array = []
	for i in 8:
		var own := _draw(seed, "heir_traits", day, i, -40, 60)
		traits.append((int(o.traits[i]) + own) / 2 if kin else own)
	var quirks: Array = ["whistles", "hums_while_working", "curious", "whittles", "counts_everything", "fears_dark"]
	var id: int = store.add_person({"key": key, "name": h["name"], "first": h["first"], "sex": h["sex"], "age_band": "adult",
		"role": store.token(int(o.role)), "job": ox.get("job", ""), "traits": traits, "quirks": [quirks[_draw(seed, "heir_quirk", day, 0, 0, quirks.size() - 1)]],
		"attributes": o.attributes, "wealth": maxi(20, int(o.wealth) / E.FX_ONE / 2), "faith": store.token(int(o.faith)),
		"table": ox.get("table", ""), "home": int(ox.get("home", 0)), "location": int(ox.get("home", 0))})
	var p: Dictionary = store.persons[id]
	p.birth_tick = int((st["born"] as Dictionary)[key]) * DAY
	p.parent = old if String(h["rel"]) in ["daughter", "son"] else 0
	for r: Dictionary in store.info_of(old):       # what the late keeper knew of a player's deeds, at second hand
		var ev: Dictionary = store.event(int(r.event))
		if ev.is_empty() or (int(ev.flags) & E.E_PLAYER_INVOLVED) == 0 or (store.info.get(id, []) as Array).size() >= 3:
			continue
		store.add_info(id, int(r.event), int(r.hops) + 1, maxi(60, int(r.confidence) - 35), int(r.distortion), old, 120, day * DAY)
	var keep := E.B_KIN if kin else 0
	for r: Dictionary in store.relationships(old):
		if (int(store.persons.get(int(r.to), {"flags": 0}).flags) & E.P_ALIVE) != 0:
			store.set_rel(id, int(r.to), int(r.opinion) / 2, int(r.familiarity) * 7 / 10 if not store.is_player(int(r.to)) else 0, int(r.bonds) & keep)
	for from: int in ids:
		var r2: Dictionary = store.rel(from, old)
		if from != old and not r2.is_empty() and _townsman(store, from):
			store.set_rel(from, id, int(r2.opinion) / 2, int(r2.familiarity) * 7 / 10, int(r2.bonds) & keep)


# ------------------------------------------------------------------ children

static func _births(st: Dictionary, store: Object, seed: int, ctx: Dictionary, day: int) -> void:
	for x: Dictionary in st["expect"]:
		if int(x["day"]) <= day:
			_birth(st, store, seed, x, day)
	st["expect"] = (st["expect"] as Array).filter(func(x: Dictionary) -> bool: return int(x["day"]) > day)
	var due: Dictionary = st["due"]
	var heads := _street(ctx)
	var pop := maxi(1, int(ctx.get("pop", 90)))
	var grew_pm := clampi(int((st["heads"] as Array)[2]) * 1000 / pop, -20, 20)
	due["birth"] = mini(int(due["birth"]) + heads * (int(rule("town_birth_pm")) + grew_pm) * (UNIT / 1000) / YEAR, 2 * UNIT)
	if int(due["birth"]) < UNIT or not (st["expect"] as Array).is_empty() or not (st["babies"] as Array).is_empty():
		return
	due["birth"] = int(due["birth"]) - UNIT
	st["n"] = int(st["n"]) + 1
	var x := {"n": int(st["n"]), "day": day + int(rule("foretell_days")), "key": "", "parent": "", "lot": "", "kin": ""}
	var ks := _may_bear(st, seed, ctx, day)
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
	(st["expect"] as Array).append(x)
	st["rev"] = int(st["rev"]) + 1


static func _may_bear(st: Dictionary, _seed: int, ctx: Dictionary, day: int) -> Array:
	var ages: Array = _pair("birth_ages")
	var out: Array = []
	var ks := (st["base"] as Dictionary).keys()
	ks.sort()
	var f: Callable = ctx.get("spared", Callable())
	var spared: Dictionary = f.call() if f.is_valid() else {}
	for key: String in ks:
		var a := age_of(st, key, day)
		if key.begins_with("children_") or key in (cfg()["no_child"] as Array) or a < int(ages[0]) or a > int(ages[1]) \
				or (st["empty"] as Dictionary).has(key) or key in (st["spare"] as Array) or spared.has(key) \
				or day < int((st["used"] as Dictionary).get("child:" + String(holder(st, key)["name"]), -9999)) + int(rule("birth_rest_days")):
			continue
		out.append(key)
	return out


static func _birth(st: Dictionary, store: Object, seed: int, x: Dictionary, day: int) -> void:
	var key := String(x["key"])
	if key != "" and ((st["empty"] as Dictionary).has(key) or String(holder(st, key)["speaker"]) != String(x["parent"])):
		key = ""                                     # the parent did not live to see it: the house brings the child up
	var sex := "f" if _draw(seed, "birth_sex", day, 0, 0, 1) == 0 else "m"
	var first := _pick_name(st, store, seed, sex, day, 4)
	(st["babies"] as Array).append({"n": x["n"], "first": first, "name": "%s %s" % [first, _surname(String(x["parent"]))], "sex": sex, "key": key,
		"parent": x["parent"], "kin": x["kin"], "lot": x["lot"], "born": day, "minds": _stand_in(st, key), "gifts": []})
	if key != "":
		(st["used"] as Dictionary)["child:" + String(holder(st, key)["name"])] = day
	st["rev"] = int(st["rev"]) + 1
	_news(st, day, "birth", {"n": x["n"]})


static func _stand_in(st: Dictionary, key: String) -> String:
	if key == "":
		return ""
	for k: Variant in (cfg()["stand_in"] as Dictionary)["keys"]:
		if String(k) != key and not (st["empty"] as Dictionary).has(String(k)) and not (st.get("away", {}) as Dictionary).has(String(k)):
			return String(k)
	return ""


## The two at the well grow up: at fourteen one leaves the games for work, and the next child of the town (or a
## neighbour's) plays there. The old grow old.
static func _children(st: Dictionary, store: Object, seed: int, day: int) -> void:
	if posmod(day, 30) != 0:
		return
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
			var fam: Array = HomeCast.name_pool("family") if HomeCast.on() else cfg()["surnames"]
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
	var list: Array = st["news"]
	var row := d.duplicate(true)
	row["id"] = int((list.back() as Dictionary)["id"]) + 1 if not list.is_empty() else 1
	row["day"] = day
	row["kind"] = kind
	list.append(row)
	if list.size() > NEWS_KEEP:
		list.pop_front()


## The full names of the town's first people who are no more.
static func gone_names(st: Dictionary) -> Array:
	var out: Array = []
	for key: String in st.get("empty", {}):
		out.append(String(holder(st, key)["name"]))
	for key: String in st.get("posts", {}):
		if String((st["posts"][key] as Dictionary)["late"]) != "":
			out.append(String((st["base"][key] as Dictionary)["name"]))
	return out


static func funeral(st: Dictionary, n: int) -> Dictionary:
	for f: Dictionary in st.get("funerals", []):
		if int(f["n"]) == n:
			return f
	return {}


static func baby(st: Dictionary, n: int) -> Dictionary:
	for b: Dictionary in st.get("babies", []):
		if int(b["n"]) == n:
			return b
	return {}


## The next of the walked people the rules will take, as things stand: {day, key} or {} within `days`. Asked of a copy;
## nothing happens. (Tests ask which day it is; the day itself must still be lived.)
static func next_death(st: Dictionary, ctx: Dictionary, days: int = 3 * YEAR) -> Dictionary:
	var c := st.duplicate(true)
	var had := (c["funerals"] as Array).size()
	for day in range(int(c["day"]) + 1, int(c["day"]) + days + 1):
		_live_day(c, null, ctx, day)
		c["day"] = day
		for f: Dictionary in c["funerals"]:
			if String(f["key"]) != "" and int(f["died"]) == day:
				return {"day": day, "key": f["key"], "had": had}
	return {}


## Where `key` is instead of at the day's own work: {} (their own day), {zone, activity[, grave]}, or {as: post} (mind
## that post while its keeper is at home).
static func plan(st: Dictionary, key: String, day: int, minute: int) -> Dictionary:
	if st.is_empty():
		return {}
	if (st["empty"] as Dictionary).has(key):
		return {"zone": "homes", "activity": "asleep", "source": "lives:empty"}
	if (st.get("fallen", {}) as Dictionary).has(key):      # killed today (TownDead): the post is empty from that hour
		return {"zone": "homes", "activity": "asleep", "source": "lives:fallen"}
	var gone: Dictionary = st.get("away", {})          # out on the road with a player (ValleyFriends); somebody may mind the post
	if gone.has(key):
		return {"zone": "homes", "activity": "asleep", "source": "lives:away"}
	for f: Dictionary in st["funerals"]:
		if int(f["day"]) == day and key in (f["with"] as Array) \
				and AiData.in_window(minute, AiData.parse_hm(String(rule("gather"))), AiData.parse_hm(String(_pair("burial")[1]))):
			return {"zone": "burying", "activity": "mourning", "source": "lives:burial", "grave": int(f["grave"])}
	for b: Dictionary in st["babies"]:
		if day - int(b["born"]) >= int(rule("home_days")):
			continue
		if String(b["key"]) == key:
			var h: Array = _pair("home_hours")
			var out := AiData.in_window(minute, AiData.parse_hm(String(h[0])), AiData.parse_hm(String(h[1])))
			return {"zone": "homes", "activity": "seated_home_door" if out else "asleep", "source": "lives:child"}
		if String(b["minds"]) == key:
			return {"as": String(b["key"])}
	for k: String in gone:
		if String((gone[k] as Dictionary).get("minds", "")) == key:
			return {"as": k}
	return {}


## Dresses a resident row ({name, speaker, look, ...}, ResidentScheduleTable.people) as whoever holds the post now. True
## when that changed them.
static func dress(st: Dictionary, row: Dictionary) -> bool:
	if st.is_empty():
		return false
	var key := String(row["key"])
	var h: Dictionary = (st["posts"] as Dictionary).get(key, {})
	var elder: bool = (st["elders"] as Dictionary).has(key)
	var gen := int(h.get("n", 0)) * 2 + (1 if elder else 0)
	if int(row.get("gen", 0)) == gen:
		return false
	row["gen"] = gen
	if not row.has("was"):
		row["was"] = {"name": row["name"], "speaker": row["speaker"], "look": row["look"]}
	var was: Dictionary = row["was"]                 # a load may bring the first keeper back
	row["name"] = String(was["name"])
	row["speaker"] = String(was["speaker"])
	var look: Dictionary = (was["look"] as Dictionary).duplicate()
	if not h.is_empty():
		row["name"] = String(h["name"])
		row["speaker"] = String(h["speaker"])
		look["sex"] = String(h["sex"])
		if not key.begins_with("children_"):
			look["age_band"] = "adult"
	if elder:
		look["age_band"] = "elder"
	row["look"] = look
	return true


## `text` with the names of the town's first keepers put right: "Matron Edyth Barrow" is said of whoever is healer now.
static func renamed(st: Dictionary, key: String, text: String) -> String:
	if st.is_empty() or not (st["posts"] as Dictionary).has(key):
		return text
	var was: Dictionary = (st["base"] as Dictionary)[key]
	var now: Dictionary = (st["posts"] as Dictionary)[key]
	var speaker := String(was["speaker"])
	var first := ValleyNames.first_of(speaker)
	var title := String(was["name"]).trim_suffix(speaker).strip_edges()
	var out := text.replace(String(was["name"]), String(now["name"])).replace(speaker, String(now["speaker"]))
	if title != "":
		var t2 := String(now["name"]).trim_suffix(String(now["speaker"])).strip_edges()
		out = out.replace("%s %s" % [title, first], ("%s %s" % [t2, String(now["first"])]).strip_edges())
	return out.replace(first, String(now["first"]))
