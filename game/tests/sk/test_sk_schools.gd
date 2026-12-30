extends SceneTree
## Cloud SK, the schools of the country's places, the rules alone (docs/cloud/sk/reach/schools.md; no valley, seconds):
##   SC1  by size: a hamlet has at most one teacher, a village two, a town seven, a city twelve, and one more who teaches by night; each keeps a
##        house the place truly has, and no skill is taught twice in one place
##   SC2  two towns are not the same school; the same place is the same on every run; every one of the twenty skills is taught somewhere
##   SC3  a step moves the very number the game reads, by enough to be felt, once, and nobody else's number
##   SC4  a lesson at a place's price; one a day of a teacher, two a day with Belorgard's counted in; never past what they know; a lesson is
##        less than two thirds of an hour of doing the thing
##   SC5  no step before two lessons, and none twice; a drill counts down to it
##   SC6  saves: pupil, step and drill come back, nonsense is thrown out, and a book no teacher wrote in keeps its bytes
##   SC7  forbidden arts by night only, dearer, and for one who is wanted too
##   SC8  both themes have every word, with the same places to fill
##   SC9  whatever a house of a town sells as a lesson teaches a skill
## Planted: SK_SCHOOL_FAULT=<path>=<json> ("" takes it out) changes data/progression/schools.json; "hollow" takes the skill out of a lesson.
## Run: godot --headless --path game --script res://tests/sk/test_sk_schools.gd

const THEMES: Array[String] = ["fantasy", "prehistoric"]
const TIERS: Array[String] = ["hamlet", "village", "town", "city"]
const SEEDS := 40

var checks := 0
var fails := 0


func _initialize() -> void:
	plant()
	_sizes()
	_steps()
	_lessons()
	_drill()
	_saves()
	_dark()
	_road()
	_words()
	_hollow()
	print("SK schools: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 or checks < 10 else 0)


static func plant() -> void:
	for f: String in OS.get_environment("SK_SCHOOL_FAULT").split(";", false):
		if f == "hollow":
			continue
		var kv := f.split("=", true, 1)
		var cur: Variant = TownSchools.rules()
		var parts := kv[0].split(".")
		for i in parts.size() - 1:
			cur = cur[int(parts[i]) if cur is Array else parts[i]]
		if kv.size() > 1 and kv[1] != "":
			cur[int(parts[-1]) if cur is Array else parts[-1]] = JSON.parse_string(kv[1])
		else:
			(cur as Dictionary).erase(parts[-1])
		print("planted fault: %s" % f)


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


func _book() -> SkillBook:
	var b := SkillBook.new()
	b.load_data()
	b.steps = (TownSchools.rules()["steps"] as Dictionary).duplicate(true)
	b.register_slot(0)
	return b


static func _folk(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append({"id": "p%d" % i, "name": "Person %d" % i, "age_band": ["adult", "elder", "child", "youth"][i % 4], "role": "commoner", "home": "b%d" % i, "person": 0})
	return out


static func _place(seed: int, tier: String, i: int) -> Dictionary:
	var rec := TownSizes.synth(seed, tier, i)
	var town := TownSizes.from_record(rec, TownSizes.synth_chronicle(seed, rec))
	town["own_people"] = true
	return {"town": town, "businesses": TownModel.plan_town(seed, town)}


func _sizes() -> void:
	var bad: Array = []
	var most := {}
	var taught := {}
	var looks := {}
	var dark := 0
	for tier: String in TIERS:
		for sd in SEEDS:
			var e := _place(sd + 1, tier, sd)
			var folk := _folk(12)
			var plan := TownSchools.plan(sd + 1, e["town"], e["businesses"], folk)
			if str(plan) != str(TownSchools.plan(sd + 1, e["town"], e["businesses"], folk)):
				bad.append("%s %d: not the same twice" % [tier, sd])
			var by_day := 0
			var seen := {}
			var bids: Array = (e["businesses"] as Array).map(func(b: Dictionary) -> String: return String(b["bid"]))
			for t: Dictionary in plan:
				by_day += int(not bool(t["dark"]))
				dark += int(bool(t["dark"]))
				if tier == "hamlet" and folk.filter(func(r: Dictionary) -> bool: return r["id"] == t["key"] and r["age_band"] == "elder").is_empty() or tier != "hamlet" and not t["bid"] in bids:
					bad.append("%s %d: %s keeps no house here" % [tier, sd, t["id"]])
				for s: String in t["skills"]:
					if seen.has(s):
						bad.append("%s %d: %s twice" % [tier, sd, s])
					seen[s] = true
					taught[s] = tier if not taught.has(s) else taught[s]
				if (t["skills"] as Array).is_empty() and (t["magic"] as Array).is_empty():
					bad.append("%s %d: %s teaches nothing" % [tier, sd, t["id"]])
			most[tier] = maxi(int(most.get(tier, 0)), by_day)
			if tier == "town":
				looks[str(plan.map(func(t: Dictionary) -> String: return String(t["school"])))] = true
	var lim := {"hamlet": 1, "village": 2, "town": 7, "city": 12}
	_gate("SC1", bad.is_empty() and TIERS.all(func(t: String) -> bool: return int(most[t]) >= 1 and int(most[t]) <= int(lim[t])) and dark > 0,
		"each size of place has its teachers, in houses that stand there", [most, "by night", dark, bad.slice(0, 5)])
	var b := _book()
	var none := b.skill_order.filter(func(s: String) -> bool: return not taught.has(s))
	var twins := 0
	var yards := 0
	for sd2 in SEEDS:
		var trio: Array = range(3).map(func(k: int) -> Dictionary: return _place(sd2 + 1, "village" if k < 2 else "town", sd2 * 3 + k).merged({"residents": []}))
		var all := TownSchools.plan_all(sd2 + 1, trio)
		var a: Array = all[trio[0]["town"]["sid"]].map(func(t: Dictionary) -> String: return String(t["school"]))
		var c: Array = all[trio[1]["town"]["sid"]].map(func(t: Dictionary) -> String: return String(t["school"]))
		a.sort()
		c.sort()
		twins += int(a == c and not a.is_empty())
		yards += int(all[trio[2]["town"]["sid"]].any(func(t: Dictionary) -> bool: return t["school"] == "yard"))
	var gone := 0                                  # who has taken him on teaches on, whatever another place opens
	for sd3 in SEEDS:
		var e3 := _place(sd3 + 1, "village", sd3)
		var skills3 := {}
		for t3: Dictionary in TownSchools.plan(sd3 + 1, e3["town"], e3["businesses"], []):
			for s3: String in t3["skills"]:
				skills3[s3] = true
			gone += int(not TownSchools.plan(sd3 + 1, e3["town"], e3["businesses"], [], skills3, {t3["id"]: {}}).any(func(x: Dictionary) -> bool: return x["id"] == t3["id"]))
	_gate("SC2", gone == 0 and looks.size() >= SEEDS / 3 and none.is_empty() and twins <= 2 and yards >= SEEDS - 4, "towns differ, neighbours too, every town has its yard, and every skill is taught somewhere", ["lost to his pupil", gone, "villages alike", twins, "yards", yards, "different among %d towns" % SEEDS, looks.size(), "untaught", none, taught])


func _steps() -> void:
	var bad: Array = []
	for s: String in _book().skill_order:
		var b := _book()
		var sr: Dictionary = b.steps.get(s, {})
		if sr.is_empty() or not b.effect_keys.has(String(sr.get("key", ""))):
			bad.append("%s has no step" % s)
			continue
		var key := String(sr["key"])
		var reg: Dictionary = b.effect_keys[key]
		var was := b.fx(0, key)
		var others := b.effect_keys.keys().filter(func(k: String) -> bool: return k != key).map(func(k: String) -> float: return b.fx(0, k))
		var got := b.give_step(0, s)
		var now := b.fx(0, key)
		var least := float(reg["min_step"]) if reg.get("min_step") != null else 0.05
		if not got or absf(now - was) < least - 0.0001 or b.give_step(0, s) or absf(b.fx(0, key) - now) > 0.0001 or b.fx(0, key, "band") != b.key_identity(key):
			bad.append("%s: %s %.3f to %.3f, felt from %.3f" % [s, key, was, now, least])
		if others != b.effect_keys.keys().filter(func(k: String) -> bool: return k != key).map(func(k: String) -> float: return b.fx(0, k)):
			bad.append("%s moves another number" % s)
	_gate("SC3", bad.is_empty(), "each step moves its own number by enough to be felt, once", bad)


static func _teacher(over: Dictionary = {}) -> Dictionary:
	var t := {"id": "s1:barracks", "sid": "s1", "school": "yard", "who": "Somebody", "key": "", "bid": "s1:barracks", "house": "", "building_id": "", "skills": ["blade", "heavy"], "magic": [], "level": 90, "price": 110, "ask": {}, "dark": false}
	t.merge(over, true)
	return t


static func _p(over: Dictionary = {}) -> Dictionary:
	var p := {"regard": 0, "wanted": false, "day": 5, "coin": 5000, "goods": 0}
	p.merge(over, true)
	return p


func _lessons() -> void:
	var b := _book()
	var t := _teacher()
	var dear := int(TownSchools.check(b, 0, _teacher({"price": 140}), "blade", _p())["price_cp"])
	var c := TownSchools.check(b, 0, t, "blade", _p())
	var ok := bool(c["ok"]) and dear > int(c["price_cp"]) and String(TownSchools.check(b, 0, t, "blade", _p({"coin": 1}))["reason"]) == "broke" and String(TownSchools.check(b, 0, t, "blade", _p({"wanted": true}))["reason"]) == "wanted"
	TownSchools.take_on(b, 0, t, 5)
	TownSchools.give(b, 0, t, "blade", 5)
	ok = ok and b.level(0, "blade") == int(c["after"]) and b.level(0, "blade") > 0 and String(TownSchools.check(b, 0, t, "heavy", _p())["reason"]) == "today"
	b.note_taught(0, 5, "orin_forge")
	ok = ok and String(TownSchools.check(b, 0, _teacher({"id": "s1:bowyer", "skills": ["ranged"]}), "ranged", _p())["reason"]) == "full" and bool(TownSchools.check(b, 0, t, "blade", _p({"day": 6}))["ok"])
	var little := _teacher({"level": 5})
	var d := 10
	while bool(TownSchools.check(b, 0, little, "heavy", _p({"day": d}))["ok"]) and d < 40:
		TownSchools.give(b, 0, little, "heavy", d)
		d += 1
	ok = ok and b.level(0, "heavy") == 5
	var hour: Dictionary = (DataPacks.load_json("progression/skill_trees/bots.json") as Dictionary)["xp_per_hour"]
	var rich := b.skill_order.filter(func(s: String) -> bool: return TownSchools.lesson_row(s).is_empty() or float(TownSchools.lesson_row(s)["xp"]) > 0.61 * float(hour[s]))
	_gate("SC4", ok and rich.is_empty(), "price, coin, the day's bound, the teacher's own level, and less than doing it", [c, "dear", dear, "heavy", b.level(0, "heavy"), "too rich", rich])


func _drill() -> void:
	var b := _book()
	var t := _teacher()
	TownSchools.take_on(b, 0, t, 5)
	var why := [TownSchools.step_why(b, 0, t, "blade"), TownSchools.step_why(b, 0, t, "ranged")]
	TownSchools.give(b, 0, t, "blade", 5)
	why.append(TownSchools.step_why(b, 0, t, "blade"))
	TownSchools.give(b, 0, t, "blade", 6)
	why.append(TownSchools.step_why(b, 0, t, "blade"))
	TownSchools.begin_drill(b, 0, t, "step", "blade", "blows")
	var left := [TownSchools.count(b, 0), TownSchools.count(b, 0), TownSchools.count(b, 0)]
	TownSchools.end_drill(b, 0)
	b.give_step(0, "blade")
	why.append(TownSchools.step_why(b, 0, t, "blade"))
	var able := _book()
	able.seed_slot(0, {"levels": {"blade": 95}})
	TownSchools.take_on(able, 0, t, 5)
	why.append(TownSchools.step_why(able, 0, t, "blade"))       # he knows as much as they do: shown at once
	var lost := b.steps.keys().filter(func(s: String) -> bool: return TownSchools.drill(String((b.steps[s] as Dictionary)["drill"])).is_empty())
	_gate("SC5", why == ["lessons", "none", "lessons", "", "had", ""] and left == [2, 1, 0] and TownSchools.count(b, 0) == -1 and lost.is_empty(), "a step after two lessons, once, by a drill that counts down", [why, left, lost])


func _saves() -> void:
	var b := _book()
	var plain := JSON.stringify(b.to_dict(0))
	var c := _book()
	c.from_dict(0, JSON.parse_string(plain))
	var same := JSON.stringify(c.to_dict(0)) == plain and not plain.contains("schools") and not plain.contains("steps")
	var t := _teacher()
	TownSchools.take_on(b, 0, t, 5)
	TownSchools.give(b, 0, t, "blade", 5)
	b.give_step(0, "blade")
	TownSchools.begin_drill(b, 0, t, "step", "heavy", "blows")
	TownSchools.count(b, 0)
	var d: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict(0)))
	c.from_dict(0, d)
	var back := c.has_step(0, "blade") and TownSchools.lessons_had(c, 0, t["id"]) == 1 and int(TownSchools.at_drill(c, 0)["left"]) == 2 and absf(c.fx(0, "blade.stamina_mult") - b.fx(0, "blade.stamina_mult")) < 0.0001
	d["steps"] = ["blade", "blade", "nothing"]
	d["schools"]["x"] = 4
	d["schools"]["y"] = {"who": "Y", "n": {"nothing": 3}}
	d["drill"] = {"at": "s1:barracks", "what": "step", "skill": "blade", "do": "nothing", "left": 900}
	c.from_dict(0, d)
	var clean := (c.state(0)["steps"] as Array) == ["blade"] and not (c.state(0)["schools"] as Dictionary).has("x") and ((c.state(0)["schools"]["y"] as Dictionary)["n"] as Dictionary).is_empty() and TownSchools.at_drill(c, 0).is_empty()
	for i in 80:
		TownSchools.take_on(c, 0, _teacher({"id": "s%d:temple" % (i + 2)}), 10 + i)
	var kept := (c.state(0)["schools"] as Dictionary).size() == TownSchools.KEPT_MAX and (c.state(0)["schools"] as Dictionary).has("s81:temple")
	_gate("SC6", same and back and clean and kept, "a book keeps its teachers, and an older one its bytes", [same, back, clean, kept])


## SC10: in a country without a city a master of Frost and Earth travels: always one, a week in each place that has an inn, the same person;
## none where a city has its mages' house. PLANTED (planted_no_road): nobody teaches them.
func _road() -> void:
	var bad: Array = []
	var stops := {}
	for sd in SEEDS:
		var trio: Array = range(3).map(func(k: int) -> Dictionary: return _place(sd + 1, "village" if k < 2 else "town", sd * 3 + k).merged({"residents": []}))
		var inns := trio.filter(func(e: Dictionary) -> bool: return (e["businesses"] as Array).any(func(b: Dictionary) -> bool: return b["kind"] in ["inn", "tavern"])).size()
		var seen := {}
		var who := {}
		for week in 3:
			var on: Array = []
			var all := TownSchools.plan_all(sd + 1, trio, {}, week * 7 + 3)
			for p: Array in all.values():
				on.append_array(p.filter(func(t: Dictionary) -> bool: return t["id"] == TownSchools.ROAD_ID))
			if on.size() != int(inns > 0) or on.any(func(t: Dictionary) -> bool: return t["magic"] != ["cold", "earth"] or t["who"] == "" or t["house"] == ""):
				bad.append([sd, week, on.size(), inns])
			for t: Dictionary in on:
				seen[t["sid"]] = true
				who[t["who"]] = true
		stops[sd] = seen.size()
		if inns >= 2 and seen.size() < 2 or who.size() > 1:
			bad.append([sd, "stays", seen.size(), who.size()])
	var with_mages := 0
	for sd2 in SEEDS:
		var mages := false
		var road := false
		for p: Array in TownSchools.plan_all(sd2 + 1, [_place(sd2 + 1, "city", 1).merged({"residents": []}), _place(sd2 + 1, "village", 2).merged({"residents": []})]).values():
			mages = mages or p.any(func(t: Dictionary) -> bool: return t["school"] == "mages")
			road = road or p.any(func(t: Dictionary) -> bool: return t["id"] == TownSchools.ROAD_ID)
		with_mages += int(mages)
		if road == mages:
			bad.append([sd2, "city's mages", mages, "road", road])
	TownSchools.planted_no_road = true
	var trio2: Array = range(3).map(func(k: int) -> Dictionary: return _place(1, "village", k).merged({"residents": []}))
	var none := not TownSchools.plan_all(1, trio2).values().any(func(p: Array) -> bool: return p.any(func(t: Dictionary) -> bool: return (t["magic"] as Array).has("cold")))
	TownSchools.planted_no_road = false
	_gate("SC10", bad.is_empty() and with_mages > 0 and with_mages < SEEDS and none, "Frost and Earth are taught in every country: by a city's mages, else by a master who travels", [bad.slice(0, 4), stops, "cities with mages, of %d" % SEEDS, with_mages, "planted", none])


func _dark() -> void:
	var b := _book()
	var t := _teacher({"id": "s1:pawnbroker", "skills": ["roguery"], "dark": true})
	var night := TownSchools.by_night(22.0) and TownSchools.by_night(2.0) and not TownSchools.by_night(12.0) and not TownSchools.by_night(6.0)
	var prices := {}
	for sd in SEEDS:
		var e := _place(sd + 1, "town", sd)
		for x: Dictionary in TownSchools.plan(sd + 1, e["town"], e["businesses"], []):
			prices[bool(x["dark"])] = int(x["price"])
	_gate("SC7", night and bool(TownSchools.check(b, 0, t, "roguery", _p({"wanted": true}))["ok"]) and int(prices.get(true, 0)) > int(prices.get(false, 999)), "by night, dearer, and for the wanted too", prices)


static func _holes(v: Variant, path: String, out: Dictionary) -> void:
	if v is Dictionary:
		for k: String in v:
			_holes(v[k], path + "." + k, out)
	elif v is String:
		var re := RegEx.create_from_string("\\{(\\w+)\\}")
		var got := re.search_all(v).map(func(m: RegExMatch) -> String: return m.get_string(1))
		got.sort()
		out[path] = str(got) if String(v) != "" else "EMPTY"


func _words() -> void:
	var bad: Array = []
	var all: Array = []
	for th: String in THEMES:
		var h := {}
		_holes(DataPacks.load_json("themes/%s/progression/schools.json" % th), "", h)
		all.append(h)
	for k: String in all[0]:
		if k != ".theme" and String((all[1] as Dictionary).get(k, "missing")) != String(all[0][k]) or String(all[0][k]) == "EMPTY":
			bad.append("%s: %s, %s" % [k, all[0][k], (all[1] as Dictionary).get(k, "missing")])
	var w := TownSchools.words()
	for s: Dictionary in (TownSchools.rules()["schools"] as Array) + (TownSchools.rules()["hamlet"] as Array) + [TownSchools.rules()["road"]]:
		if not (w["schools"] as Dictionary).has(String(s["id"])):
			bad.append("no words for %s" % s["id"])
		for k2: String in (s["skills"] as Array) + (s.get("magic", []) as Array):
			if TownSchools.word("what." + k2) == "":
				bad.append("no word for %s" % k2)
		for kind: String in s.get("at", []):
			if TownCatalog.kind(kind).is_empty():
				bad.append("no such house: %s" % kind)
	for s2: String in TownSchools.rules()["steps"]:
		if TownSchools.word("steps.%s.doc" % s2) == "" or TownSchools.word("drill." + String(TownSchools.rules()["steps"][s2]["drill"])) == "":
			bad.append("no words for the step of %s" % s2)
	_gate("SC8", bad.is_empty() and (all[0] as Dictionary).size() > 150, "every word in both themes", [(all[0] as Dictionary).size(), bad.slice(0, 6)])


func _hollow() -> void:
	var bad: Array = []
	var n := 0
	for kid: String in TownCatalog.kind_ids():
		var k := TownCatalog.kind(kid)
		for a: Dictionary in (k.get("acts", []) as Array) + ["friend", "lord", "thief"].filter(func(r: String) -> bool: return k.get(r) is Dictionary).map(func(r: String) -> Dictionary: return k[r]):
			var effs: Array = (a.get("effects", []) as Array) + ((a.get("chance", {}) as Dictionary).get("win", []) as Array)
			if not effs.any(func(e: Dictionary) -> bool: return e.has("buff") and String((e["buff"] as Dictionary).get("label", "")).begins_with("Lesson")):
				continue
			n += 1
			if not effs.any(func(e: Dictionary) -> bool: return e.has("skill")) or OS.get_environment("SK_SCHOOL_FAULT") == "hollow" and kid == "academy":
				bad.append("%s:%s" % [kid, a["id"]])
	_gate("SC9", n >= 8 and bad.is_empty(), "whatever is sold as a lesson teaches", [n, bad])
