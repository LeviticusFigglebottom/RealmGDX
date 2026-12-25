extends SceneTree
## TownLives, the rules alone (docs/cloud/x/lives.md): Belorgard's PersonStore and residents' table without a scene, lived
## a day at a time as ValleyDeeds.live_on does. Seconds. The way there in play is test_life_births_deaths.
##   LR1  ten years, eight towns: walked deaths and births inside the band, the cast as big at the end as at the start
##   LR2  every empty post is filled within heir_days; no two living people share a first name on any day
##   LR3  the spared never go, never two keepers in a row, never two within gap_days nor more than year_max a year
##   LR4  the first season has a funeral and a birth in most towns, and a year has one in all
##   LR5  the same seed gives the same people, lived day by day or slept through in one; another seed, others
##   LR6  next_death() names the day and the person, and changes nothing by asking
##   LR7  a year away is caught up in one call in under 0.1 s
##   LR8  the store's snapshot and the save's codec carry it; a snapshot from before loads with no lives begun
##   LR9  the heir has the key, the trade and the house, half the late keeper's opinion of the player and what they knew
##   LR10 hunger and plague take more, and stay inside year_max
##   LR11 PLANTED: heirs who never come, a toll six times over and a town that spares nobody each turn a check red
##   LR12 a regular of the Flagon who has died in the valley does not sit at their table there
##   godot --headless --path game --script res://tests/life/test_lives_rules.gd

const E := preload("res://people/people_enums.gd")
const Names := preload("res://people/valley_names.gd")
const People := preload("res://people/valley_people.gd")
const START := 1440 * 400
const YEAR := 360
var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func _town(seed: int) -> Object:
	var s: Object = People.build(seed, START)
	s.lives = TownLives.begin(START / 1440, seed, TownLives.rows_of(ResidentScheduleTable.new(seed).people))
	return s


func _ctx(seed: int, more := {}) -> Dictionary:
	var c := {"seed": seed, "pop": 93, "food_pm": 600, "plague": false, "fell": {}, "spared": func() -> Dictionary: return {"dain_copper": true}}
	c.merge(more, true)
	return c


## Lives `days` one by one: {deaths: [[day, key]], births, funerals, worst_empty, twins, posts_end, year_worst}.
func _live(s: Object, ctx: Dictionary, days: int) -> Dictionary:
	var out := {"deaths": [], "births": 0, "funerals": 0, "worst_empty": 0, "twins": [], "first_f": -1, "first_b": -1, "cast": 0, "least": 99, "sum_empty": 0}
	var st: Dictionary = s.lives
	var d0 := int(st["day"])
	var since := {}
	var seen_f := {}
	var seen_b := {}
	for i in range(1, days + 1):
		TownLives.advance(st, s, ctx, d0 + i)
		for f: Dictionary in st["funerals"]:
			if not seen_f.has(f["n"]):
				seen_f[f["n"]] = true
				if out["first_f"] < 0:
					out["first_f"] = i
				if String(f["key"]) != "":
					(out["deaths"] as Array).append([i, f["key"], f["age"]])
		for b: Dictionary in st["babies"]:
			if not seen_b.has(b["n"]):
				seen_b[b["n"]] = true
				if out["first_b"] < 0:
					out["first_b"] = i
		for key: String in since.keys():
			if not (st["empty"] as Dictionary).has(key):
				since.erase(key)
		for key: String in st["empty"]:
			since[key] = int(since.get(key, 0)) + 1
			out["worst_empty"] = maxi(out["worst_empty"], since[key])
			out["sum_empty"] += 1
		var firsts := {}
		var posts := 0
		for key: String in st["base"]:
			if (st["empty"] as Dictionary).has(key):
				continue
			posts += 1
			var f := String(TownLives.holder(st, key)["first"])
			if firsts.has(f):
				(out["twins"] as Array).append("%s day %d" % [f, i])
			firsts[f] = true
		out["least"] = mini(out["least"], posts)
	out["births"] = seen_b.size()
	out["funerals"] = seen_f.size()
	for key: String in st["base"]:
		var id := int(s.person_by_key(StringName(key)))
		if id != 0 and int(s.persons[id].flags) & E.P_ALIVE:
			out["cast"] += 1
	return out


func _run() -> void:
	_ten_years()
	_same()
	_ask()
	_save()
	_heir()
	_hard_times()
	_planted()
	_flagon()
	print("[lives rules] %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _whys(r: Dictionary) -> Array:
	var keepers: Array = (TownLives.cfg()["keepers"] as Dictionary)["keys"]
	var bad: Array = []
	var ds: Array = r["deaths"]
	for i in ds.size():
		if String(ds[i][1]) in ["marta_quillfeather", "ser_aldric", "dain_copper"]:
			bad.append("%s was to be spared" % ds[i][1])
		if i > 0:
			if int(ds[i][0]) - int(ds[i - 1][0]) < int(TownLives.rule("gap_days")):
				bad.append("two within %d days" % (int(ds[i][0]) - int(ds[i - 1][0])))
			if String(ds[i][1]) in keepers and String(ds[i - 1][1]) in keepers:
				bad.append("%s after %s" % [ds[i][1], ds[i - 1][1]])
	return bad


func _ten_years() -> void:
	var deaths := 0
	var births := 0
	var funerals := 0
	var worst := 0
	var twins: Array = []
	var bad: Array = []
	var cast_ok := true
	var least := 99
	var season_f := 0
	var season_b := 0
	var year := 0
	var ages := 0
	var spread: Array = []
	for sd in 8:
		var s := _town(1000 + sd * 77)
		var r := _live(s, _ctx(1000 + sd * 77), 10 * YEAR)
		var n := (r["deaths"] as Array).size()
		spread.append(n)
		deaths += n
		for d: Array in r["deaths"]:
			ages += int(d[2])
		births += int(r["births"])
		funerals += int(r["funerals"])
		worst = maxi(worst, int(r["worst_empty"]))
		twins.append_array(r["twins"])
		bad.append_array(_whys(r))
		cast_ok = cast_ok and int(r["cast"]) + (s.lives["empty"] as Dictionary).size() == 15
		least = mini(least, int(r["least"]))
		season_f += 1 if int(r["first_f"]) in range(0, 91) else 0
		season_b += 1 if int(r["first_b"]) in range(0, 91) else 0
		year += 1 if int(r["first_f"]) in range(0, 361) and int(r["first_b"]) in range(0, 361) else 0
		if sd == 0:
			print("  town 0: ", r["deaths"], " births ", r["births"], " funerals ", r["funerals"], " graves ", (s.lives["graves"] as Array).size())
	_gate("LR1", deaths >= 16 and deaths <= 64 and spread.min() >= 1 and spread.max() <= 10 and births >= 80 and births <= 320 and cast_ok and least >= 18,
		"ten years in eight towns: the walked die and are born inside the band, and the cast stays as big",
		"walked deaths %d (%s), mean age %d, all funerals %d, births %d, least posts kept %d of 19" % [deaths, spread, ages / maxi(1, deaths), funerals, births, least])
	_gate("LR2", worst <= int((TownLives.rule("heir_days") as Array)[1]) and twins.is_empty(), "every post is taken again within days, and no two living share a first name",
		"longest empty %d, twins %s" % [worst, str(twins.slice(0, 4))])
	_gate("LR3", bad.is_empty(), "the spared are spared, keepers do not go in a row, deaths do not crowd", str(bad.slice(0, 5)))
	_gate("LR4", season_f >= 5 and season_b >= 5 and year == 8, "a funeral and a birth within the first season in most towns, within the year in all",
		"funeral %d, birth %d, both in a year %d of 8" % [season_f, season_b, year])


func _same() -> void:
	var a := _town(5)
	var b := _town(5)
	var c := _town(6)
	_live(a, _ctx(5), 900)
	var t := Time.get_ticks_usec()
	TownLives.advance(b.lives, b, _ctx(5), int(b.lives["day"]) + 900)
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	_live(c, _ctx(6), 900)
	_gate("LR5", var_to_str(a.lives) == var_to_str(b.lives) and a.state_hash() == b.state_hash() and var_to_str(a.lives) != var_to_str(c.lives),
		"day by day or slept through, the same seed has the same people; another seed has others")
	var d := _town(7)
	t = Time.get_ticks_usec()
	TownLives.advance(d.lives, d, _ctx(7), int(d.lives["day"]) + 365)
	var ms2 := (Time.get_ticks_usec() - t) / 1000.0
	_gate("LR7", ms2 < 100.0, "a year away is caught up in one call in under 0.1 s", "%.1f ms (900 days %.1f ms)" % [ms2, ms])


func _ask() -> void:
	var s := _town(21)
	var was := var_to_str(s.lives)
	var nx := TownLives.next_death(s.lives, _ctx(21))
	var clean := var_to_str(s.lives) == was
	var before := _live(s, _ctx(21), int(nx.get("day", 0)) - int(s.lives["day"]) - 1)
	var none := (before["deaths"] as Array).is_empty()
	var r := _live(s, _ctx(21), 1)
	_gate("LR6", clean and none and (r["deaths"] as Array).size() == 1 and String(r["deaths"][0][1]) == String(nx["key"]),
		"the question names the day and the person, and asking changes nothing", str(nx))


func _save() -> void:
	var s := _town(33)
	_live(s, _ctx(33), 700)
	var t: Object = _town(34)
	t.load_snapshot(s.snapshot())
	var cap := ValleyPeopleSave.capture(s, ValleyPeopleSave.STORE_SKIP)
	var u: Object = _town(35)
	ValleyPeopleSave.restore(u, RealmRng.parse_json_safe(RealmRng.canonical_json(cap["v"], true))["value"])
	_live(t, _ctx(33), 300)
	_live(u, _ctx(33), 300)
	_live(s, _ctx(33), 300)
	var old: Dictionary = bytes_to_var(s.snapshot())
	(old["meta"] as Dictionary).erase("lives")
	var o: Object = _town(36)
	o.load_snapshot(var_to_bytes(old))
	_gate("LR8", var_to_str(s.lives) == var_to_str(t.lives) and var_to_str(s.lives) == var_to_str(u.lives) and (o.lives as Dictionary).is_empty(),
		"saved and loaded, the town lives on as it would have; an old snapshot begins afresh")


func _heir() -> void:
	var s := _town(21)
	var pid: int = s.player_join(0, "Asher Vale", {"location": s.venue})
	var nx := TownLives.next_death(s.lives, _ctx(21))
	var key := String(nx["key"])
	var old := int(s.person_by_key(StringName(key)))
	s.set_rel(old, pid, 400, 120, 0)
	s.submit_deed({"kind": "Rescue", "agent": pid, "targets": [old], "place": s.venue, "magnitude": 1.0, "witnesses": [], "slot": 0, "bubble_seq": 1})
	s.advance_ticks(0)
	var op := int(s.opinion(old, pid))
	TownLives.advance(s.lives, s, _ctx(21), int(nx["day"]) + 5)
	var now := int(s.person_by_key(StringName(key)))
	var h := TownLives.holder(s.lives, key)
	_gate("LR9", now != old and now != 0 and s.display_name(now) == String(h["name"]) and s.extra[now]["job"] == s.extra[old]["job"] and s.extra[now]["home"] == s.extra[old]["home"]
		and int(s.opinion(now, pid)) == op / 2 and not s.info_of(now).is_empty() and (int(s.persons[old].flags) & E.P_ALIVE) == 0,
		"the heir has the post, the trade, the house, half the opinion and the story", "%s for %s: %d of %d" % [h["name"], h["late"], int(s.opinion(now, pid)), op])


func _hard_times() -> void:
	var easy := 0
	var hard := 0
	var crowded := false
	for sd in 4:
		var a := _town(50 + sd)
		easy += int(_live(a, _ctx(50 + sd), 3 * YEAR)["funerals"])
		var b := _town(50 + sd)
		var r := _live(b, _ctx(50 + sd, {"food_pm": 200, "plague": true}), 3 * YEAR)
		hard += int(r["funerals"])
		var ds: Array = r["deaths"]
		for i in range(3, ds.size()):
			crowded = crowded or int(ds[i][0]) - int(ds[i - 3][0]) < YEAR
	var big := 0
	for sd in 4:
		big += int(_live(_town(50 + sd), _ctx(50 + sd, {"pop": 1277}), 3 * YEAR)["funerals"])
	_gate("LR10b", absi(big - easy) <= easy / 5 + 1, "a town of over a thousand does not bury at the walked people's door every week", "%d against %d" % [big, easy])
	_gate("LR10", hard > easy * 2 and not crowded, "hunger and plague fill the burying ground, and never more than three of the walked in a year", "%d against %d" % [hard, easy])


func _planted() -> void:
	TownLives.planted_no_heirs = true
	var a := _live(_town(9), _ctx(9), 4 * YEAR)
	TownLives.planted_no_heirs = false
	TownLives.planted_toll = 6
	var b := _live(_town(9), _ctx(9), 10 * YEAR)
	TownLives.planted_toll = 1
	TownLives.planted_no_spare = true
	var bad: Array = []
	for sd in 8:
		bad.append_array(_whys(_live(_town(1000 + sd * 77), _ctx(1000 + sd * 77), 10 * YEAR)))
	TownLives.planted_no_spare = false
	_gate("LR11", int(a["worst_empty"]) > 30 and (b["deaths"] as Array).size() > 10 and bad.any(func(t: String) -> bool: return "spared" in t),
		"PLANTED: no heirs, a toll six times over and a town that spares nobody are all caught", "empty %d days, %d deaths, %s" % [int(a["worst_empty"]), (b["deaths"] as Array).size(), str(bad.slice(0, 2))])


func _flagon() -> void:
	var inn: Object = InnSeed.build()
	var at := func() -> bool: return (InnPresenter.patrons(inn) as Array).any(func(r: Dictionary) -> bool: return inn.display_name(int(r.person)) == "Old Wendel Marsh")
	var before: bool = at.call()
	var jp := InnJourneyPurse.new()
	jp.store = inn
	jp._leave_empty(TownLives.gone_names({"empty": {}, "base": {"wendel_marsh": {"name": "Old Wendel Marsh"}}, "posts": {"wendel_marsh": {"late": "Wendel"}}}), null)
	jp.free()
	inn.advance_ticks(180)
	_gate("LR12", before and not at.call(), "a regular who has died is not at the Flagon's table")
