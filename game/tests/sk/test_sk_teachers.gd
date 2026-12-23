extends SceneTree
## Cloud SK teachers and books, the rules alone (docs/cloud/sk/reach/teachers.md; no valley, seconds):
##   TR1  every lesson names a skill of the book, people of the town, and has all its words in both themes, with the same
##        places to fill; so has every book, and each book is a thing of the pack
##   TR2  a lesson does what the card said it would (lesson_would), at every level, and never brings him past the teacher
##        or past his own learning limit
##   TR3  the price follows the regard and his level; disliked, wanted, a stranger to one who asks more, no coin: refused,
##        and gathered goods stand in for the coin
##   TR4  one lesson a day of one person, two in all; the day turns at dawn
##   TR5  the balance: a lesson is at most a third of a day's doing (two hours of the thing), the two best lessons of a day
##        at most about a third of the leanest path's day, and doing the thing for as long always gives more
##   TR6  saves: the day's teachers come back; a slot nobody taught keeps its bytes; a swollen save is cut
##   TR7  a book is read once, asks its attribute, and is not spent on one who can learn no more
##   TR8  a book lies on a stall or in a deep chest now and then, never in a shallow one; the rest of the boards and the
##        chests is what it was without it; magic.lore_density 0 leaves it there
##   TR9  when the teacher is dead the next one teaches; in another town the holder of the same post
## Planted: SK_TEACH_FAULT (sk_teach_fault.gd); each check's fault is in the page's table.
## Run: godot --headless --path game --script res://tests/sk/test_sk_teachers.gd

const Fault := preload("res://tests/sk/sk_teach_fault.gd")
const DAY_HOURS := 2.0                 # what a path gives its main skill in a day (skill_trees/bots.json hours)
const THEMES: Array[String] = ["fantasy", "prehistoric"]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("SK teachers: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 or checks < 9 else 0)


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


func _book() -> SkillBook:
	var b := SkillBook.new()
	b.load_data()
	b.rules = b.rules.duplicate(true)
	Fault.plant(b.rules)
	b.register_slot(0)
	return b


func _terms(over: Dictionary = {}) -> Dictionary:
	var p := {"key": "a", "level": 60, "regard": 0, "wanted": false, "day": 5, "coin": 1000, "goods": 0}
	p.merge(over, true)
	return p


func _run() -> void:
	Fault.plant({})
	_data()
	_would()
	_terms_of()
	_days()
	_balance()
	_saves()
	_books()
	_finds()
	_heirs()


static func _slots_in(s: String) -> Array:
	var out := {}
	for m: RegExMatch in RegEx.create_from_string("\\{(\\w+)\\}").search_all(s):
		out[m.get_string(1)] = true
	return out.keys()


## Every text of `a` that `b` lacks, or fills in other places.
func _apart(a: Variant, b: Variant, at: String) -> Array:
	var out: Array = []
	if a is Dictionary:
		for k: String in a:
			out.append_array(_apart(a[k], (b as Dictionary).get(k) if b is Dictionary else null, at + "." + k))
	elif a is Array:
		if not (b is Array) or (b as Array).size() != (a as Array).size():
			out.append(at)
	elif at != ".theme":
		var x := _slots_in(String(a))
		var y := _slots_in(String(b)) if b is String else []
		x.sort()
		y.sort()
		if not (b is String) or String(b) == "" or x != y:
			out.append(at)
	return out


func _data() -> void:
	var b := _book()
	var wrong: Array = []
	var people := [ValleyMounts.MASTER_KEY]
	for r: Dictionary in (DataPacks.load_json("ai/belorgard_residents.json") as Dictionary)["residents"]:
		people.append(String(r["key"]))
	var w: Array = THEMES.map(func(t: String) -> Variant: return DataPacks.load_json("themes/%s/%s" % [t, SkillTeachers.REL]))
	wrong.append_array(_apart(w[0], w[1], "") + _apart(w[1], w[0], ""))
	var seen := {}
	for r: Dictionary in SkillTeachers.rules()["lessons"]:
		var sk := String(r["skill"])
		if not b.skills.has(sk) or seen.has(sk) or WeaponSkills.CANONICAL_FAMILIES.has(sk) and sk != "unarmed":
			wrong.append("skill " + sk)
		seen[sk] = true
		for who: Array in r["who"]:
			if not people.has(String(who[0])) or int(who[1]) <= 0 or int(who[1]) > b.level_cap():
				wrong.append("who %s" % [who])
		for f: String in ["ask", "says", "dislike", "wanted", "today", "done"]:
			if String((w[0]["skills"].get(sk, {}) as Dictionary).get(f, "")) == "":
				wrong.append("words %s.%s" % [sk, f])
		if r.has("favour") and not (w[0]["goods"] as Dictionary).has(String(r["favour"]["flora"])):
			wrong.append("goods " + sk)
	var ids := (b.rules["books"] as Dictionary).keys().filter(func(k: String) -> bool: return b.rules["books"][k] is Dictionary)
	for id: String in ids:
		if SkillTeachers.book_of("kit.book_" + id) != id or String(w[0]["book"]["pages"].get(id, "")) == "" or String(w[0]["book"]["names"].get(id, "")) == "" \
				or not GearIcon.BY_THING.has("book_" + id):
			wrong.append("book " + id)
	for site: String in (SkillTeachers.rules()["shelves"] as Dictionary):
		for id: String in SkillTeachers.shelf(site):
			if not ids.has(id):
				wrong.append("shelf " + id)
	var none := b.skill_order.filter(func(s: String) -> bool: return not seen.has(s) and not WeaponSkills.CANONICAL_FAMILIES.has(s) and not s in ["elements", "mysteries"])
	_gate("TR1", wrong.is_empty() and none == ["engineering"] and ids.size() == 6, "every lesson and book has its people, its words in both themes and its thing; only building has nobody",
		"wrong %s; nobody teaches %s" % [wrong, none])


func _would() -> void:
	var bad: Array = []
	var n := 0
	for r: Dictionary in SkillTeachers.rules()["lessons"]:
		var sk := String(r["skill"])
		var top := int(r["who"][0][1])
		for lv in range(0, top + 3, 4):
			for foc: int in [0, 2]:
				var b := _book()
				b.seed_slot(0, {"levels": {sk: lv}, "focus": {sk: foc}})
				var would := b.lesson_would(0, sk, top, float(r["xp"]))
				var did := SkillTeachers.give(b, 0, r, _terms({"level": top}))
				n += 1
				if int(would["level"]) != b.level(0, sk) or absf(float(would["gained"]) - float(did.get("gained", 0.0))) > 0.01 \
						or b.level(0, sk) > maxi(lv, mini(top, b.limit(0, sk))) or (float(would["gained"]) > 0.0) != (lv < mini(top, b.limit(0, sk))):
					bad.append([sk, lv, foc, would, b.level(0, sk)])
	_gate("TR2", bad.is_empty() and n > 200, "a lesson does what the card says and stops at the teacher's level and at his own limit", "%d lessons, wrong %s" % [n, bad.slice(0, 4)])


func _terms_of() -> void:
	var b := _book()
	b.seed_slot(0, {"levels": {"medicine": 20, "roguery": 20}})
	var med := SkillTeachers.row_of("medicine")
	var said := {}
	for t: Array in [["bad", {"regard": -100}], ["stranger", {}], ["liked", {"regard": 150}], ["friend", {"regard": 300}], ["hated", {"regard": -121}],
			["wanted", {"wanted": true, "regard": 300}], ["poor", {"coin": 54}], ["herbs", {"coin": 0, "goods": 4}], ["few", {"coin": 0, "goods": 3}]]:
		said[t[0]] = SkillTeachers.check(b, 0, med, _terms(t[1]))
	var shady := SkillTeachers.row_of("roguery")
	var no := SkillTeachers.check(b, 0, shady, _terms({"regard": 39}))
	var yes := SkillTeachers.check(b, 0, shady, _terms({"regard": 40}))
	var prices := ["bad", "stranger", "liked", "friend"].map(func(k: String) -> int: return int(said[k]["price_cp"]))
	var whys := ["bad", "hated", "wanted", "poor", "herbs", "few"].map(func(k: String) -> String: return "%s%s%s" % [said[k]["reason"], "+" if said[k]["ok"] else "", "g" if said[k]["in_kind"] else ""])
	_gate("TR3", prices == [83, 55, 42, 28] and whys == ["+", "dislike", "wanted", "broke", "brokeg", "broke"] and String(no["reason"]) == "regard" and bool(yes["ok"]),
		"the price follows the regard; the disliked, the wanted, the stranger and the poor are refused; herbs stand in for coin", "%s %s %s %s" % [prices, whys, no["reason"], yes["ok"]])


func _days() -> void:
	var b := _book()
	var one := SkillTeachers.row_of("trade")
	var why := func(key: String, tick: int, r: Dictionary) -> String: return String(SkillTeachers.check(b, 0, r, _terms({"key": key, "day": SkillTeachers.day_of(tick)}))["reason"])
	var give := func(key: String, tick: int, r: Dictionary) -> void: SkillTeachers.give(b, 0, r, _terms({"key": key, "day": SkillTeachers.day_of(tick)}))
	var noon := 3 * 1440 + 720
	var trail: Array = [why.call("a", noon, one)]
	give.call("a", noon, one)
	trail.append(why.call("a", noon + 60, one))
	trail.append(why.call("b", noon + 60, SkillTeachers.row_of("charm")))
	give.call("b", noon + 60, SkillTeachers.row_of("charm"))
	trail.append(why.call("c", noon + 120, SkillTeachers.row_of("riding")))
	trail.append(why.call("a", 4 * 1440 + 120, one))          # two in the night: the same day still
	trail.append(why.call("a", 4 * 1440 + 400, one))
	_gate("TR4", trail == ["", "today", "", "full", "today", ""], "one lesson a day of one person, two in all, until dawn", trail)


func _balance() -> void:
	var b := _book()
	var bots: Dictionary = DataPacks.load_json("progression/skill_trees/bots.json")
	var per: Dictionary = bots["xp_per_hour"]
	var least := INF
	for p: String in bots["paths"]:
		var day := 0.0
		for sk: String in bots["paths"][p]["hours"]:
			day += float(bots["paths"][p]["hours"][sk]) * float(per[sk])
		least = minf(least, day)
	var bad: Array = []
	var xps: Array = []
	for r: Dictionary in SkillTeachers.rules()["lessons"]:
		var sk := String(r["skill"])
		var share := float(r["xp"]) / (DAY_HOURS * float(per[sk]))
		var slower := float(r["xp"]) / float(r["minutes"]) * 60.0 < float(per[sk])
		xps.append(float(r["xp"]))
		if share > 1.0 / 3.0 + 0.001 or share < 0.2 or not slower:
			bad.append([sk, snappedf(share, 0.01), slower])
		var top := int(r["who"][0][1])
		var learned: Array = []
		for days: int in [1, 7]:
			for how: String in ["taught", "done"]:
				var c := _book()
				var cost := 0
				for d in days:
					if how == "taught":
						cost += SkillTeachers.price_cp(r, c.level(0, sk), 0) if float(c.lesson_would(0, sk, top, float(r["xp"]))["gained"]) > 0.0 else 0
						c.lesson(0, sk, top, float(r["xp"]))
					else:
						for _h in 8:
							c.practise(0, sk, float(per[sk]) * DAY_HOURS / 8.0)
				learned.append("%d%s" % [c.level(0, sk), " (%d cp)" % cost if how == "taught" else ""])
		print("TABLE %s | %s | to %d | %d min | %d cp | xp %d, %.0f%% of 2 h | day: taught %s, done %s | week: taught %s, done %s" % [sk, r["who"][0][0], top, int(r["minutes"]), int(r["price_cp"]), int(r["xp"]), share * 100.0, learned[0], learned[1], learned[2], learned[3]])
	xps.sort()
	var best := 0.0
	for i in int(SkillTeachers.rules()["per_day"]):
		best += float(xps[xps.size() - 1 - i])
	_gate("TR5", bad.is_empty() and best / least <= 0.36, "a lesson is a third of a day's doing at most, and slower than doing it", "outside %s; the %d best lessons %.0f xp of the leanest path's day %.0f: %.0f%%" % [bad, int(SkillTeachers.rules()["per_day"]), best, least, best / least * 100.0])


func _saves() -> void:
	var b := _book()
	var blank := JSON.stringify(b.to_dict(0))
	SkillTeachers.give(b, 0, SkillTeachers.row_of("trade"), _terms({"key": "maelis_coin", "day": 9}))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict(0)))
	var c := _book()
	var ok := bool(c.from_dict(0, saved)["ok"])
	var swollen := saved.duplicate(true)
	for i in 500:
		(swollen["taught"]["by"] as Array).append("x%d" % i)
	var e := _book()
	e.from_dict(0, swollen)
	_gate("TR6", ok and not blank.contains("taught") and c.taught_on(0, 9) == ["maelis_coin"] and c.taught_on(0, 10).is_empty() and c.slot_hash(0) == b.slot_hash(0) and e.taught_on(0, 9).size() == SkillBook.TAUGHT_MAX,
		"the day's teachers are saved, an untaught slot keeps its bytes, a swollen list is cut", "%s %s %d" % [c.taught_on(0, 9), c.slot_hash(0) == b.slot_hash(0), e.taught_on(0, 9).size()])


func _books() -> void:
	var b := _book()
	b.seed_slot(0, {"attrs": {"lore": 2}})
	var hard := b.read_book(0, "estate_rolls")
	b.seed_slot(0, {"attrs": {"lore": 3}})
	var first := b.read_book(0, "estate_rolls")
	var again := b.read_book(0, "estate_rolls")
	b.seed_slot(0, {"levels": {"medicine": b.limit(0, "medicine")}})
	var full := b.read_book(0, "herbal")
	_gate("TR7", String(hard.get("reason", "")) == "too_hard" and float(first.get("gained", 0.0)) > 0.0 and String(again.get("reason", "")) == "read_before" and String(full.get("reason", "")) == "at_limit"
		and not (b.state(0)["read"] as Array).has("herbal") and int(b.check_book(0, "rune_primer")["minutes"]) >= 60 and String(b.check_book(0, "doc")["reason"]) == "unknown",
		"read once, by a head it suits, and not spent on one who can learn no more", [hard.get("reason"), first.get("gained"), again.get("reason"), full.get("reason")])


func _finds() -> void:
	var src := ItemSources.doc()
	var is_book := func(e: Dictionary) -> bool: return SkillTeachers.book_of(String(e["base"])) != ""
	var seen := {}
	var weeks := 0
	var chests := 0
	var shallow := 0
	var same := true
	var stall: Dictionary = src["keepers"]["market"]
	for n in 400:
		var with := ItemSources.shop_plan("market", 7, n, 11, 400, "", "", 0.0)
		var deep: Array = ItemSources.chest_plan(3, n, 11)["plan"]
		shallow += 1 if (ItemSources.chest_plan(1, n, 11)["plan"] as Array).any(is_book) else 0
		weeks += 1 if with.any(is_book) else 0
		chests += 1 if deep.any(is_book) else 0
		for e: Dictionary in with + deep:
			if is_book.call(e):
				seen[e["base"]] = true
		if n < 40:
			var f: Dictionary = stall["finds"]
			var g: Dictionary = src["chests"]["finds"]
			stall.erase("finds")
			src["chests"].erase("finds")
			same = same and with.filter(func(e: Dictionary) -> bool: return not is_book.call(e)) == ItemSources.shop_plan("market", 7, n, 11, 400, "", "", 0.0) \
				and deep.filter(func(e: Dictionary) -> bool: return not is_book.call(e)) == ItemSources.chest_plan(3, n, 11)["plan"]
			stall["finds"] = f
			src["chests"]["finds"] = g
	_gate("TR8", weeks >= 30 and weeks <= 80 and chests >= 25 and chests <= 75 and shallow == 0 and seen.size() == 6 and same,
		"a stall has such a book in about one week of seven, a deep chest in one of eight, and nothing else has changed", "of 400: weeks %d, deep chests %d, shallow %d, kinds %d, the rest the same %s" % [weeks, chests, shallow, seen.size(), same])


func _heirs() -> void:
	var dead: Array = []
	var alive := func(k: String) -> bool: return not dead.has(k)
	var says := func(k: String) -> Array: return SkillTeachers.taught_by(k, alive).map(func(t: Dictionary) -> String: return "%s %d" % [t["row"]["skill"], t["level"]])
	var before: Array = [says.call("edyth_barrow"), says.call("odile_vane")]
	var there: Array = [says.call(AwayTown.key_in(4, "edyth_barrow")), says.call(AwayTown.key_in(4, "odile_vane"))]
	dead.append("edyth_barrow")
	var after: Array = says.call("odile_vane")
	var still: Array = says.call(AwayTown.key_in(4, "odile_vane"))
	_gate("TR9", before == [["medicine 75"], []] and there == before and after == ["medicine 45"] and still.is_empty() and says.call("wendel_marsh") == [] and says.call("") == [],
		"the next one teaches when the first is dead; another town's holder of the post teaches there", [before, there, after, still])
