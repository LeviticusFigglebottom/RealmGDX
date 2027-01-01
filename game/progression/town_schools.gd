class_name TownSchools
extends RefCounted
## Cloud SK (docs/cloud/sk/reach/schools.md): the rules of who teaches what in a place of the country, by its size and by the houses it
## truly has: the one person of a hamlet who knows one thing well, a trade or two in a village, a town's yard, temple and guild, a city's
## mages. He is taken on once (coin, work, goods or a proof), pays by the lesson, and after lessons_for_step of them is shown one step: a
## value on an effect key of the skill trees, his for good (SkillBook.give_step). Rules: data/progression/schools.json; words: the theme's
## file of that name. The scene's half is ValleySchools; Belorgard's own teachers are SkillTeachers'. Pure and static.
##
## A teacher (plan): {id ("s12:barracks", "s12:p:<resident>"), sid, school, who (name), key (resident, a hamlet's), bid, house, building_id,
##   skills [..], magic [..], level, price (x100), ask {..}, dark}.
## What a slot's skill book keeps: `schools` {teacher id: {who, in, n {skill: lessons}, last}}, `drill` {at, what "proof"|"step", skill, do,
## left}, `steps` [skill ..].

const REL := "progression/schools.json"
const KEPT_MAX := 48
const SALT := 0x5C40

## Tests plant a fault in it: {} = read from the data.
static var _rules: Dictionary = {}


static func rules() -> Dictionary:
	if _rules.is_empty():
		var d: Variant = DataPacks.load_json(REL)
		_rules = d if d is Dictionary else {}
	return _rules


static func words() -> Dictionary:
	var d: Variant = DataPacks.theme_json(REL)
	return d if d is Dictionary else {}


static func word(path: String, fill: Dictionary = {}) -> String:
	var cur: Variant = words()
	for part: String in path.split("."):
		cur = (cur as Dictionary).get(part, "") if cur is Dictionary else ""
	return String(cur).format(fill) if cur is String else ""


## "the sword, the axe and the mace": what is taught, in a sentence.
static func list_words(ids: Array) -> String:
	var ws := ids.map(func(s: String) -> String: return word("what." + s))
	if ws.size() < 2:
		return "".join(PackedStringArray(ws))
	return ", ".join(PackedStringArray(ws.slice(0, -1))) + word("and") + String(ws[-1])


# ------------------------------------------------------------------ who teaches in a place

## The teachers of a whole country, by place: {sid: plan}. `places`: [{town, businesses, residents}]. The small places first, and each takes
## before all what no other place has yet: the next village teaches something else.
## `day`: where the travelling master is depends on it (_on_the_road).
static func plan_all(seed: int, places: Array, mine: Dictionary = {}, day := 0) -> Dictionary:
	var order := places.map(func(e: Dictionary) -> Array: return [TownCatalog.tier_index(String(e["town"]["tier"])), int(e["town"].get("entity", 0)), e])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var out := {}
	var near := {}
	for row: Array in order:
		var e: Dictionary = row[2]
		var p := plan(seed, e["town"], e["businesses"], e["residents"], near, mine)
		out[String(e["town"]["sid"])] = p
		for t: Dictionary in p:
			for s: String in t["skills"]:
				near[s] = true
	var far := _on_the_road(seed, order.map(func(row: Array) -> Dictionary: return row[2]), out, day)
	if not far.is_empty():
		out[String(far["sid"])] = [far] + (out[String(far["sid"])] as Array)
	return out


const ROAD_ID := "road:mages"
static var planted_no_road := false      # tests: nobody travels, as until 30 December


## The week of `day`, as the travelling master counts it.
static func road_week(day: int) -> int:
	return int(floorf(float(day) / float(maxi(1, int((rules().get("road", {}) as Dictionary).get("days", 7))))))


## The schools of the mages' house are taught in every journey (the lead, 25 December): while no place of the country has one, a master
## travels, a week at the inn of each place in turn, under one name and one id wherever that is, so his pupil stays his pupil. {} else.
static func _on_the_road(seed: int, places: Array, plans: Dictionary, day: int) -> Dictionary:
	var r: Dictionary = rules().get("road", {})
	if r.is_empty() or planted_no_road:
		return {}
	for p: Array in plans.values():
		for t: Dictionary in p:
			if (r["magic"] as Array).all(func(m: String) -> bool: return (t["magic"] as Array).has(m)):
				return {}
	var stops: Array = []
	for e: Dictionary in places:
		var town: Dictionary = e["town"]
		var taken: Array = (plans.get(String(town["sid"]), []) as Array).map(func(t: Dictionary) -> String: return String(t["bid"]))
		var used := {}
		for bid: String in taken:
			used[bid] = true
		var b := _house_of(r, e["businesses"], used)
		if not b.is_empty() and bool(town.get("own_people", false)):
			stops.append([town, b])
	if stops.is_empty():
		return {}
	var at: Array = stops[posmod(RealmRng.draw_int_range(seed, 0, RealmRng.STREAM_TWN_LIFE, SALT + 95, 0, 0, stops.size() - 1) + road_week(day), stops.size())]
	var names: Array = words().get("road_who", [])
	return {"id": ROAD_ID, "sid": String(at[0]["sid"]), "school": "road", "who": String(names[RealmRng.draw_int_range(seed, 0, RealmRng.STREAM_TWN_LIFE, SALT + 96, 0, 0, names.size() - 1)]) if not names.is_empty() else "",
		"key": "", "bid": String(at[1]["bid"]), "house": String(at[1]["name"]), "building_id": String(at[1]["building_id"]), "town": String(at[0].get("name", "")),
		"skills": r["skills"], "magic": r["magic"], "level": int(r["level"]), "price": int(r["price"]), "ask": r["ask"], "dark": false}


## Every teacher of `town` (TownLife.towns: the town, its businesses), its people in `residents` (a cast's); `near`: {skill: true} taught in
## another place already; `mine`: {teacher id: ..} who have taken him on: as long as their house stands they teach, whatever burns or opens
## elsewhere. The same on every run of this world.
static func plan(seed: int, town: Dictionary, businesses: Array, residents: Array, near: Dictionary = {}, mine: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tier := String(town.get("tier", ""))
	var t: Dictionary = (rules().get("tiers", {}) as Dictionary).get(tier, {})
	if t.is_empty() or not bool(town.get("own_people", false)):
		return out
	if tier == "hamlet":
		var one := _one_of(seed, town, residents, t, near)
		if not one.is_empty():
			out.append(one)
		return out
	var ent := int(town.get("entity", 0))
	var lots: Array = []
	var dark: Array = []
	var used := {}
	var i := 0
	for s: Dictionary in rules().get("schools", []):
		i += 1
		if TownCatalog.tier_index(tier) < TownCatalog.tier_index(String(s["from"])):
			continue
		var b := _house_of(s, businesses, used)
		if b.is_empty():
			continue
		used[String(b["bid"])] = true
		var lot := RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT + i, 0)
		if (t.get("always", []) as Array).has(String(s["id"])):
			lot -= 2.0
		if mine.has(String(b["bid"])):
			lot -= 4.0
		if (s["skills"] as Array).all(func(k: String) -> bool: return near.has(k)):
			lot += 1.0
		(dark if bool(s.get("dark", false)) else lots).append([lot, i, s, b])
	lots.sort()
	dark.sort()
	var taught := {}
	var busy := {}                       # one person, one school
	var left := {false: int(t["most"]), true: int(rules().get("most_dark", 1))}
	for row: Array in lots + dark:
		var s2: Dictionary = row[2]
		var b2: Dictionary = row[3]
		var night := bool(s2.get("dark", false))
		if int(left[night]) <= 0 or busy.has(String(b2["keeper"])):
			continue
		left[night] = int(left[night]) - 1
		busy[String(b2["keeper"])] = true
		var skills: Array = (s2["skills"] as Array).filter(func(k: String) -> bool: return not taught.has(k))
		for k2: String in skills:
			taught[k2] = true
		out.append({"id": String(b2["bid"]), "sid": String(town["sid"]), "school": String(s2["id"]), "who": String(b2["keeper"]), "key": "", "bid": String(b2["bid"]),
			"house": String(b2["name"]), "building_id": String(b2["building_id"]), "skills": skills, "magic": s2.get("magic", []), "level": int(t["level"]),
			"price": int(t["price"]) * (int((rules()["dark"] as Dictionary)["price"]) if bool(s2.get("dark", false)) else 100) / 100, "ask": s2["ask"], "dark": bool(s2.get("dark", false))})
	return out


static func _house_of(s: Dictionary, businesses: Array, used: Dictionary) -> Dictionary:
	for kind: String in s["at"]:
		for b: Dictionary in businesses:
			if String(b["kind"]) == kind and not used.has(String(b["bid"])):
				return b
	return {}


## The one person of a hamlet: an elder before a grown one, none who keeps a house open; and what they know, by what the place lives by.
static func _one_of(seed: int, town: Dictionary, residents: Array, t: Dictionary, near: Dictionary) -> Dictionary:
	var folk := residents.filter(func(r: Dictionary) -> bool:
		return String(r.get("age_band", "")) in ["adult", "elder"] and String(r.get("role", "")) != "innkeep" and int(r.get("person", 0)) == 0 and not r.has("visitor") and not r.has("watch"))
	var old := folk.filter(func(r: Dictionary) -> bool: return String(r["age_band"]) == "elder")
	folk = old if not old.is_empty() else folk
	var trades: Array = town.get("trades", [])
	var rows: Array = (rules().get("hamlet", []) as Array).filter(func(h: Dictionary) -> bool:
		return not h.has("trades") or (h["trades"] as Array).any(func(x: String) -> bool: return x in trades))
	if folk.is_empty() or rows.is_empty():
		return {}
	var fresh := rows.filter(func(h: Dictionary) -> bool: return not (h["skills"] as Array).any(func(s: String) -> bool: return near.has(s)))
	rows = fresh if not fresh.is_empty() else rows
	var ent := int(town.get("entity", 0))
	var h: Dictionary = rows[RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT + 90, 0, 0, rows.size() - 1)]
	var r: Dictionary = folk[RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT + 91, 0, 0, folk.size() - 1)]
	return {"id": "%s:p:%s" % [town["sid"], r["id"]], "sid": String(town["sid"]), "school": String(h["id"]), "who": String(r["name"]).replace("~", "").replace("  ", " ").strip_edges(), "key": String(r["id"]),
		"bid": "", "house": "", "building_id": String(r.get("home", "")), "skills": h["skills"], "magic": [], "level": int(t["level"]), "price": int(t["price"]), "ask": h["ask"], "dark": false}


# ------------------------------------------------------------------ on what terms

## The lesson of `skill` as SkillTeachers.check asks it: its own row's price, hours and practice, without the favour and the regard asked there.
static func lesson_row(skill: String) -> Dictionary:
	var own: Dictionary = (rules().get("lessons", {}) as Dictionary).get(skill, {})
	var r := own if not own.is_empty() else SkillTeachers.row_of(skill)
	return {} if r.is_empty() else {"skill": skill, "price_cp": r["price_cp"], "minutes": r["minutes"], "xp": r["xp"]}


## Whether `t` would teach him `skill` now: SkillTeachers.check, at this place's price. `p` as there (its `level` and `key` are filled in here).
static func check(b: SkillBook, slot: int, t: Dictionary, skill: String, p: Dictionary) -> Dictionary:
	var row := lesson_row(skill)
	if row.is_empty() or not skill in (t["skills"] as Array) or not b.skills.has(skill):
		return {"ok": false, "reason": "outgrown", "price_cp": 0, "minutes": 0, "now": 0, "after": 0, "top": 0}
	var q := p.merged({"key": t["id"], "level": t["level"], "wanted": bool(p.get("wanted", false)) and not bool(t["dark"])}, true)
	var c := SkillTeachers.check(b, slot, row, q)
	c["price_cp"] = ceili(float(c["price_cp"]) * float(t["price"]) / 100.0)
	if String(c["reason"]) in ["", "broke"]:
		c["ok"] = int(p.get("coin", 0)) >= int(c["price_cp"])
		c["reason"] = "" if bool(c["ok"]) else "broke"
	return c


## The hours a dark teacher keeps.
static func by_night(hour: float) -> bool:
	var d: Dictionary = rules().get("dark", {})
	return hour >= float(d.get("from", 20)) or hour < float(d.get("to", 5))


static func drill(id: String) -> Dictionary:
	return (rules().get("drills", {}) as Dictionary).get(id, {})


# ------------------------------------------------------------------ what a pupil's book keeps

## What teacher `id` has of `slot`: {who, in, n, last}; empty when he has never been taken on.
static func pupil(b: SkillBook, slot: int, id: String) -> Dictionary:
	return (b.state(slot).get("schools", {}) as Dictionary).get(id, {}) if b != null else {}


static func _write(b: SkillBook, slot: int, id: String, row: Dictionary) -> void:
	var st := b.state(slot)
	if st.is_empty():
		return
	var all: Dictionary = (st.get("schools", {}) as Dictionary).duplicate()
	all[id] = row
	while all.size() > KEPT_MAX:             # whoever saw him last the longest ago has forgotten him
		var old := ""
		for k: String in all:
			if k != id and (old == "" or int(all[k]["last"]) < int(all[old]["last"])):
				old = k
		all.erase(old)
	st["schools"] = all


static func take_on(b: SkillBook, slot: int, t: Dictionary, day: int) -> void:
	var row := pupil(b, slot, t["id"]).duplicate(true)
	row.merge({"who": t["who"], "in": true, "n": {}, "last": day}, true)
	_write(b, slot, t["id"], row)


## The lesson itself; the caller has asked `check` and takes the coin and the hours. SkillBook.lesson's own result.
static func give(b: SkillBook, slot: int, t: Dictionary, skill: String, day: int) -> Dictionary:
	var res := b.lesson(slot, skill, int(t["level"]), float(lesson_row(skill)["xp"]))
	b.note_taught(slot, day, t["id"])
	var row := pupil(b, slot, t["id"]).duplicate(true)
	row["n"][skill] = int((row["n"] as Dictionary).get(skill, 0)) + 1
	row["last"] = day
	_write(b, slot, t["id"], row)
	return res


static func lessons_had(b: SkillBook, slot: int, id: String) -> int:
	var n := 0
	for v: Variant in (pupil(b, slot, id).get("n", {}) as Dictionary).values():
		n += int(v)
	return n


## "" when `t` would show him the step of `skill` now (whom no lesson of theirs can teach anything is shown it at once); "had" (he has it) | "lessons" (too few) | "none".
static func step_why(b: SkillBook, slot: int, t: Dictionary, skill: String) -> String:
	if not b.steps.has(skill) or not skill in (t["skills"] as Array):
		return "none"
	if b.has_step(slot, skill):
		return "had"
	if int((pupil(b, slot, t["id"]).get("n", {}) as Dictionary).get(skill, 0)) >= int(rules().get("lessons_for_step", 2)):
		return ""
	return "" if float(b.lesson_would(slot, skill, int(t["level"]), 100.0)["gained"]) <= 0.0 else "lessons"


## The drill he is at: {at, what, skill, do, left}; {} without one. Another one begun is the one he is at.
static func at_drill(b: SkillBook, slot: int) -> Dictionary:
	return b.state(slot).get("drill", {}) if b != null else {}


static func begin_drill(b: SkillBook, slot: int, t: Dictionary, what: String, skill: String, do: String) -> void:
	if b.has_slot(slot) and not drill(do).is_empty():
		b.state(slot)["drill"] = {"at": String(t["id"]), "what": what, "skill": skill, "do": do, "left": int(drill(do)["n"])}


static func end_drill(b: SkillBook, slot: int) -> void:
	b.state(slot).erase("drill")


## One repetition of the drill he is at (`n` of them): what is left; -1 without a drill.
static func count(b: SkillBook, slot: int, n := 1) -> int:
	var d := at_drill(b, slot)
	if d.is_empty():
		return -1
	d["left"] = maxi(0, int(d["left"]) - n)
	return int(d["left"])


## SkillBook.from_dict: the schools' part of a saved book `dd`, checked, into `st`. A save without it stays without.
static func kept(dd: Dictionary, st: Dictionary, steps: Dictionary) -> void:
	if dd.get("steps") is Array:
		var got: Array = []
		for s: Variant in dd["steps"]:
			if steps.has(String(s)) and not got.has(String(s)):
				got.append(String(s))
		if not got.is_empty():
			st["steps"] = got
	if dd.get("schools") is Dictionary:
		var all := {}
		for k: Variant in dd["schools"]:
			var r: Variant = dd["schools"][k]
			if not (r is Dictionary) or all.size() >= KEPT_MAX:
				continue
			var n := {}
			if (r as Dictionary).get("n") is Dictionary:
				for sk: Variant in r["n"]:
					if (st["level"] as Dictionary).has(String(sk)):
						n[String(sk)] = maxi(0, int(r["n"][sk]))
			all[String(k)] = {"who": String(r.get("who", "")), "in": bool(r.get("in", false)), "n": n, "last": int(r.get("last", 0))}
		if not all.is_empty():
			st["schools"] = all
	var d: Variant = dd.get("drill")
	if d is Dictionary and String(d.get("what", "")) in ["proof", "step"] and not drill(String(d.get("do", ""))).is_empty():
		st["drill"] = {"at": String(d.get("at", "")), "what": String(d["what"]), "skill": String(d.get("skill", "")), "do": String(d["do"]),
			"left": clampi(int(d.get("left", 1)), 1, int(drill(String(d["do"]))["n"]))}
