class_name VillageDay
extends RefCounted
## Lane N, the villages by the hour (docs/cloud/n/VILLAGE_LIFE.md). A village is no small city: it has no watch, no crier and no
## shops with hours; it has fields, one well and, if it is lucky, one tavern, and everybody knows who has died. The day of its people
## in each hour of one day, in CityDay's shape, so that the crowd, the doors and the quest marks ask one question for both.
##
##   context(rec, cast, seed)        what does not change: who works the land, who fetches the water, where the place mourns
##   hours_of_day(r, ri, ctx, st)    24 places [kind, id]. Kinds beside the schedule's: "field" (id: which of rec.fields), "mourn" (id: the
##                                   house it stands before, "" the green), "meal" (id: the field by whose edge it is eaten), "beasts", "yard" (id: which
##                                   of ctx.herds, of ctx.yards), "rite" (as "mourn", on the day of rest),
##                                   "abroad" (id: SettlementCrowd.abroad's key: standing in the next place, NeighbourWalk),
##                                   "lodging" (the same: in bed in the inn there)
## `st`: {season (0..3), feast, sorrow, rest, market (bools), crises, absent}. Pure, as CityDay is. Numbers: data/world/village_day.json.

const DATA_REL := "world/village_day.json"
const SALT := 0x4E80

## Planted faults for the tests: "idle" (nobody in the fields), "deaf" (no feast and no sorrow is kept), "still" (no beasts seen to, no
## hands at the trade, no meal by the field, no day of rest, no market), "green" (whoever goes to
## the inn is sent to the middle of the green, as it was), "dark" (nobody has the lantern).
static var planted := ""


static func rules() -> Dictionary:
	return SettlementPeople._data(DATA_REL)


static func _r(group: String) -> Dictionary:
	return rules().get(group, {}) as Dictionary


static func has_day(rec: Dictionary) -> bool:
	return String(rec.get("tier", "hamlet")) in (rules().get("tiers", []) as Array)


static func _f(ctx: Dictionary, ri: int, what: int) -> float:
	return RealmRng.draw_f01(int(ctx["seed"]), int(ctx["ent"]) * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + what, 0)


static func _i(ctx: Dictionary, ri: int, what: int, lo: int, hi: int) -> int:
	return RealmRng.draw_int_range(int(ctx["seed"]), int(ctx["ent"]) * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + what, 0, lo, hi)


const HOME_BY := 24.3
const NEAR_H := 0.6                # who carries the lantern is one of those nearest to the inn, by steps of this many hours on foot
const LANES := 1.3                 # so much longer than the straight line is the way through the lanes, where nobody has measured it (`more.ways`)
const LONG_H := 1.6                # whoever lives farther from the inn than this many hours on foot goes home by day's end, or stays at home


## `more`: {core: {rec, cast} (the village this hamlet belongs to), land (SettlementAnimals.land_of), mpm (metres walked in a minute of the clock)}, for QuarterDay.
static func context(rec: Dictionary, cast: Dictionary, seed: int, more := {}) -> Dictionary:
	var ctx := {"village": true, "seed": seed, "ent": RealmRng.hash_string(String(rec["id"])) % 100000, "fields": (rec.get("fields", []) as Array).size(), "tap": tap_of(cast)}
	var pieces := {}
	for p: Dictionary in rec.get("centre_pieces", []):
		pieces[String(p["type"])] = true
	ctx["pieces"] = pieces.keys()
	ctx["blaze"] = CityDay.fire_of(ctx["pieces"])
	ctx["well"] = ""
	for w: String in _r("well").get("pieces", []):
		if String(ctx["well"]) == "" and pieces.has(w):
			ctx["well"] = w
	ctx["mourn"] = ""
	for k: String in _r("sorrow").get("kinds", []):
		for b: Dictionary in rec.get("buildings", []):
			if String(ctx["mourn"]) == "" and String(b["type"]).contains(k):
				ctx["mourn"] = String(b["id"])
	ctx["sellers"] = {}
	for s: Dictionary in cast.get("stalls", []):
		if s.has("piece_index"):
			ctx["sellers"][String(s.get("seller", ""))] = true
	ctx["shops"] = {}                  # houses somebody works in: he stands before their doors (SettlementCrowd._spot)
	for r0: Dictionary in cast.get("residents", []):
		if String(r0.get("work", "")) != "":
			ctx["shops"][String(r0["work"])] = "work"
	# One of each household fetches the water, by lot among those who can carry it.
	var lot := {}
	var residents: Array = cast.get("residents", [])
	for ri in residents.size():
		var r: Dictionary = residents[ri]
		if String(r.get("age_band", "")) in ["adult", "youth"] and String(r.get("work", "")) == "" and not r.has("visitor"):
			var u := _f(ctx, ri, 1)
			var h := String(r["household"])
			if not lot.has(h) or u < float(lot[h][0]):
				lot[h] = [u, String(r["id"])]
	ctx["water"] = {}
	for h2: String in lot:
		ctx["water"][String(lot[h2][1])] = true
	# Who works the land, in an order drawn once: the season's share of it goes out, in a place of ten people too.
	# Whoever fetches the water keeps the house: a door in a village has somebody behind it by day.
	var rank: Array = []
	for ri2 in residents.size():
		var r2: Dictionary = residents[ri2]
		if String(r2.get("work", "")) == "" and not (ctx["water"] as Dictionary).has(String(r2["id"])) and not (ctx["sellers"] as Dictionary).has(String(r2["id"])) and String(r2.get("age_band", "")) in (_r("field")["ages"] as Array):
			rank.append([_f(ctx, ri2, 2), String(r2["id"])])
	rank.sort()
	ctx["seats"] = []                  # and their places among the residents: a bench is kept for them
	ctx["sits"] = []                   # the old who are always to be found on the green, however few there are
	var old: Array = []
	for ri5 in residents.size():
		var r5: Dictionary = residents[ri5]
		if String(r5.get("age_band", "")) == "elder" and String(r5.get("work", "")) == "" and String(r5.get("role", "")) != "innkeep" and not r5.has("visitor") and not (ctx["sellers"] as Dictionary).has(String(r5["id"])):
			old.append([_f(ctx, ri5, 7), String(r5["id"]), ri5])
	old.sort()
	for o: Array in old.slice(0, int(_r("elders")["always"])):
		ctx["sits"].append(String(o[1]))
		ctx["seats"].append(int(o[2]))
	if rank.is_empty() and int(ctx["fields"]) > 0 and planted != "still":      # nobody young is free: one of the old works the field, else who keeps a house
		if old.is_empty():
			for w5: String in (ctx["water"] as Dictionary):
				rank.append([0.0, w5])
				break
		else:
			rank.append(old.back())
	# However small the place, a few are always to be found in its inn of an evening, and one of them late: those with the lowest lots.
	# In a large village the way home is long: those who live near are the regulars, and `inn_h` has everybody's hours on foot, at the pace of his years.
	var sits: Array = []
	var inn_at := Vector2.INF
	var home_at := {}
	for b3: Dictionary in rec.get("buildings", []):
		home_at[String(b3["id"])] = b3["pos"]
		if String(b3["id"]) == String(ctx["tap"]):
			inn_at = b3["pos"]
	ctx["way_h"] = {}
	for ri3 in residents.size():
		var r3: Dictionary = residents[ri3]
		if String(r3.get("age_band", "")) != "child" and String(r3.get("role", "")) != "innkeep" and not r3.has("visitor") and String(ctx["tap"]) != "":
			var far: float = float((more.get("ways", {}) as Dictionary).get(String(r3["home"]), (home_at.get(String(r3["home"]), inn_at) as Vector2).distance_to(inn_at) * LANES)) / maxf(float(more.get("mpm", 4.32)) * float((more.get("paces", {}) as Dictionary).get(String(r3.get("age_band", "adult")), 1.0)), 0.01) / 60.0 if inn_at.is_finite() else 0.0
			ctx["way_h"][String(r3["id"])] = far
			sits.append([int(far > LONG_H and planted != "last_far"), _f(ctx, ri3, 8), String(r3["id"])])
	sits.sort()
	ctx["regulars"] = sits.slice(0, int(_r("evening")["regulars"])).map(func(s2: Array) -> String: return String(s2[2]))
	_give_lantern(ctx, rec, residents)
	# The place's beasts, the great ones first, and who sees to them: those who keep the house, the nearest of them, one herd each.
	ctx["herds"] = []
	if planted != "still":
		var of: Array = _r("beasts")["herds"]
		for f: Dictionary in SettlementAnimals.plan(rec, seed):
			if String(f["species"]) in of:
				ctx["herds"].append({"species": String(f["species"]), "at": f["at"], "radius": float(f["radius_m"])})
		(ctx["herds"] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ia := of.find(a["species"])
			var ib := of.find(b["species"])
			return ia < ib or (ia == ib and (a["at"] as Vector2) < (b["at"] as Vector2)))
	var door := {}
	ctx["rests"] = {}                  # houses whose work stands still on a day of rest (their cards say shut)
	for b3: Dictionary in rec.get("buildings", []):
		door[String(b3["id"])] = b3["door"]
		if String(b3.get("role", "")) == "work" and not (_r("rest")["works_on"] as Array).has(String(b3["type"])):
			ctx["rests"][String(b3["id"])] = true
	ctx["tends"] = {}
	for k3 in (ctx["herds"] as Array).size():
		var best := ""
		var least := INF
		for r4: Dictionary in residents:
			var id4 := String(r4["id"])
			if (ctx["water"] as Dictionary).has(id4) and String(ctx["lantern"]) != id4 and not (ctx["tends"] as Dictionary).has(id4) and door.has(String(r4["home"])):
				var d4 := (door[String(r4["home"])] as Vector2).distance_to(ctx["herds"][k3]["at"])
				if d4 < least:
					least = d4
					best = id4
		if best != "":
			ctx["tends"][best] = k3
	ctx["yards"] = yards_of(rec) if planted != "still" else []
	ctx["trade"] = String(rec.get("trade", ""))
	ctx["works"] = []                  # where those without land lend a hand: the houses of the place's own trade
	for b2: Dictionary in rec.get("buildings", []):
		if String(b2.get("role", "")) == "work" and not String(b2["type"]) in (_r("hands").get("not_at", []) as Array):
			ctx["works"].append(String(b2["id"]))
	ctx["land"] = {}
	for k2 in rank.size():
		ctx["land"][String((rank[k2] as Array)[1])] = (k2 + 0.5) / rank.size()
	ctx["first"] = String((rank[0] as Array)[1]) if not rank.is_empty() else ""
	QuarterDay.context(ctx, rec, cast, more.get("core", {}), more.get("land", Callable()), float(more.get("mpm", 4.32)))
	return ctx


## Who has the lantern in a village, and the doors he looks at by night: ctx.lantern (his id, "" in a smaller place), ctx.round (building ids).
static func _give_lantern(ctx: Dictionary, rec: Dictionary, residents: Array) -> void:
	var ro := _r("round")
	ctx["lantern"] = ""
	ctx["round"] = []
	if not String(rec.get("tier", "")) in (ro["tiers"] as Array):
		return
	var doors: Array = [String(ctx["tap"])] if String(ctx["tap"]) != "" else []
	for k: String in ro["kinds"]:
		for b: Dictionary in rec.get("buildings", []):
			if String(b["type"]).contains(k) and not String(b["id"]) in doors and String(b.get("role", "")) != "ruin":
				doors.append(String(b["id"]))
	var best := INF
	for ri in residents.size():
		var r: Dictionary = residents[ri]
		if String(r.get("age_band", "")) == "adult" and String(r.get("work", "")) == "" and String(r.get("role", "")) != "innkeep" and int(r.get("person", 0)) == 0 and not r.has("visitor") \
				and not (ctx["sellers"] as Dictionary).has(String(r["id"])) and not String(r["id"]) in (ctx["regulars"] as Array) and not (ctx["water"] as Dictionary).has(String(r["id"])):
			var u := _f(ctx, ri, 21) + (floorf(float((ctx["way_h"] as Dictionary).get(String(r["id"]), 0.0)) / NEAR_H) if planted != "last_far" else 0.0)      # he goes home at two: one of those who live nearest
			if u < best:
				best = u
				ctx["lantern"] = String(r["id"])
	ctx["round"] = doors


## The house the place sits in of an evening: its first inn that stands, by building id ("" for none). (The record's own `inn` is a sort of
## inn, no house: whoever was sent to that stood on the middle of the green all evening.)
static func tap_of(cast: Dictionary) -> String:
	for s: Dictionary in cast.get("services", []):
		if String(s.get("kind", "")) == "bed":
			return String(s["building"]) if planted != "green" else "?"
	return ""


static func _season(st: Dictionary) -> int:
	return clampi(int(st.get("season", 1)), 0, 3)


## Work out of doors keeps the season's hours as far as there is light for it: [from, until) of the field, the last hour at the well.
## `st.light` [sunrise, sunset] of that day; without it the season's table alone.
static func field_hours(st: Dictionary) -> Array[int]:
	var fi := _r("field")
	var si := _season(st)
	var from := int((fi["from"] as Array)[si])
	var until := int((fi["until"] as Array)[si])
	var light: Array = st.get("light", [])
	if light.size() == 2 and planted != "clock":
		from = maxi(from, ceili(float(light[0])))
		until = mini(until, floori(float(light[1])))
	return [from, until]


static func well_latest(st: Dictionary) -> int:
	var last := int((_r("well")["evening"] as Array)[1])
	var light: Array = st.get("light", [])
	return last if light.size() != 2 or planted == "clock" else clampi(floori(float(light[1])) - 1, int(_r("noon")["until"]) + 1, last)


static func hours_of_day(r: Dictionary, ri: int, ctx: Dictionary, st: Dictionary, plain: Array, home: Array) -> Array:
	var out: Array = plain.duplicate()
	var id := String(r["id"])
	var band := String(r.get("age_band", "adult"))
	var job := String(r.get("work", "")) != ""
	var keeper := String(r.get("role", "")) == "innkeep"
	var seller := (ctx["sellers"] as Dictionary).has(id)
	var si := _season(st)
	var hard := CityDay._any(st, _r("indoors").get("crises", []) as Array)
	var fe := _r("feast")
	var feast := bool(st.get("feast", false)) and planted != "deaf" and not CityDay._any(st, fe.get("spared", []) as Array)
	var sorrow := bool(st.get("sorrow", false)) and planted != "deaf"
	var still := planted == "still"
	var green := _green(ctx, ri)
	if band == "elder" and not still and SettlementCrowd.BENCH in (ctx["pieces"] as Array):
		green = ["centre", SettlementCrowd.BENCH]
	var fi := _r("field")
	var rest := bool(st.get("rest", false)) and not still and not feast
	var share := float((ctx["land"] as Dictionary).get(id, 2.0))      # his place among those who work the land, 2 for who does not
	if not job and not seller:
		for h0 in range(6, 18):
			out[h0] = home                          # the plain day's strolls give way to what there is to do
	# ---- at home to eat
	var no := _r("noon")
	if job and not keeper and not seller:          # (whoever keeps a chapel or a churchyard has no hours of it in the plain day)
		for h11 in range(int((fi["from"] as Array)[1]) + 1, int((fi["until"] as Array)[1])):
			out[h11] = ["work", String(r["work"])]
	if job and not keeper and not seller:
		for h1 in range(int(no["from"]), int(no["until"])):
			out[h1] = home
	# ---- the land
	var ages: Array = fi["reap_ages"] if si == 2 else fi["ages"]
	if not job and not seller and int(ctx["fields"]) > 0 and (band in ages or (share < 1.0 and not band in (fi["ages"] as Array))) and planted != "idle" and float((ctx["land"] as Dictionary).get(id, 2.0 if band != "elder" else _f(ctx, ri, 2))) < float((fi["p"] as Array)[si]):
		var plot: Array = ["field", str(_i(ctx, ri, 3, 0, int(ctx["fields"]) - 1))]
		var fh := field_hours(st)
		for h2 in range(fh[0], fh[1]):
			if h2 < int(fi["noon"][0]) or h2 >= int(fi["noon"][1]):
				out[h2] = plot
			elif not still and si != 3 and _eats_out(ctx, id, share, float(fi["meal_p"])):
				out[h2] = ["meal", plot[1]]
	# ---- where no land is, or none is left: a hand at the place's own trade
	var ha := _r("hands")
	var works: Array = ctx["works"]
	if not still and not job and not seller and int(ctx["fields"]) == 0 and not works.is_empty() and share < float(((ha["p"] as Dictionary).get(ctx["trade"], ha["p"][""]) as Array)[si]):
		var at: Array = ["work", String(works[_i(ctx, ri, 40, 0, works.size() - 1)])]
		if not (ctx["yards"] as Array).is_empty() and _f(ctx, ri, 47) < float(_r("yard")["p"]):
			at = ["yard", str(_i(ctx, ri, 48, 0, (ctx["yards"] as Array).size() - 1))]
		for h12 in range(int(ha["from"]), int(ha["until"])):
			if h12 < int(fi["noon"][0]) or h12 >= int(fi["noon"][1]):
				out[h12] = at
	# ---- who has a trade in a quarter works some of the morning at its landing, its camp, its shed
	for yk in (ctx["yards"] as Array).size():
		if job and not keeper and not seller and (ctx["yards"][yk]["works"] as Array).has(String(r["work"])):
			for h20 in range(int(_r("yard")["trade"][0]), int(_r("yard")["trade"][1])):
				out[h20] = ["yard", str(yk)]
	QuarterDay.work(out, id, ctx, st, home)          # what his quarter lives by
	# ---- the well
	var we := _r("well")
	if (ctx["water"] as Dictionary).has(id) and String(ctx["well"]) != "" and not seller:
		out[_i(ctx, ri, 4, int(we["morning"][0]), int(we["morning"][1]))] = ["centre", String(ctx["well"])]
		if _f(ctx, ri, 5) < float(we["evening_p"]):
			var late := well_latest(st)
			out[late if not (ctx["herds"] as Array).is_empty() else _i(ctx, ri, 6, mini(late, int(we["evening"][0])), late)] = ["centre", String(ctx["well"])]
	# ---- the beasts, morning and evening, by whoever keeps the house; a child with the small ones before noon
	var be := _r("beasts")
	if (ctx["tends"] as Dictionary).has(id) and not still:
		var mine: Array = ["beasts", str(int(ctx["tends"][id]))]
		var m0 := int(be["morning"][0])
		var m1 := int(be["morning"][1])
		if String((out[m0] as Array)[0]) == "centre":      # the water first; two hours for the beasts, for the way there may take most of one
			m0 += 1
			m1 += 1
		elif String((out[m1] as Array)[0]) == "centre":
			out[m1 + 1] = out[m1]
		out[m0] = mine
		out[m1] = mine
		for h21 in range(int(be["evening"][int(mine[1]) % (be["evening"] as Array).size()]), int(be["evening"][1]) + 1):      # (his way there may take most of an hour)
			out[h21] = mine
	if band == "child" and not (ctx["herds"] as Array).is_empty() and not still and _f(ctx, ri, 41) < float(be["child_p"]):
		var small := range((ctx["herds"] as Array).size()).filter(func(k: int) -> bool: return String(ctx["herds"][k]["species"]) in (be["child_with"] as Array))
		if not small.is_empty():
			for h13 in range(int(be["child_from"]), int(be["child_until"])):
				out[h13] = ["beasts", str(int(small[_i(ctx, ri, 42, 0, small.size() - 1)]))]
	# ---- market day: whoever is free goes to the stalls
	var ma := _r("market")
	if bool(st.get("market", false)) and not still and not hard and not job and not seller and SettlementStall.TYPE in (ctx["pieces"] as Array) and String(ctx["first"]) != id and _f(ctx, ri, 43) < float(ma["p"]):
		var mf := _i(ctx, ri, 44, int(ma["from"][0]), int(ma["from"][1]))
		for h14 in range(mf, mf + int(ma["stay_h"])):
			if String((out[h14] as Array)[0]) in ["home", "field", "work", "centre"]:
				out[h14] = ["centre", SettlementStall.TYPE]
	# ---- the children and the old
	var some := _r("children" if band == "child" else "elders")
	if band in ["child", "elder"] and not job and not seller and not green.is_empty() and (_f(ctx, ri, 7) < float(some["p"]) or (ctx["sits"] as Array).has(id)):
		for h3 in range(int(some["from"]), int(some["until"])):
			if String((out[h3] as Array)[0]) == "home":
				out[h3] = green
	# ---- the evening
	var ta := _r("evening")
	if band != "child" and not keeper:
		var u := _f(ctx, ri, 8)
		var nth := int(st.get("lot", 0))                     # not the same people every night, but for the regulars (CityDay._tonight)
		if nth != 0:
			var u2 := RealmRng.draw_f01(int(ctx["seed"]), int(ctx["ent"]) * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + 22, nth)
			if u < float(ta["p"]) and u2 >= float(ta["wont_p"]):
				u = 1.0
			elif u >= float(ta["p"]) and u2 < float(ta["other_p"]):
				u = float(ta["p"]) * 0.99
		var regular := (ctx["regulars"] as Array).find(id)
		if regular >= 0:
			u = 0.0 if regular < 2 else minf(u, float(ta["p"]) * 0.99)
		# The last table: some of those who sit there stay on when the rest go home.
		var last := int(ta["late_until"]) if String(ctx["tap"]) != "" and u < float(ta["p"]) * float(ta["late_p"]) and not CityDay._any(st, ta["late_spared"] as Array) else int(ta["until"])
		var far_h := float((ctx["way_h"] as Dictionary).get(id, 0.0)) if planted != "last_far" else 0.0
		if far_h > LONG_H:
			last = mini(int(ta["until"]), floori(float(ta["until"]) + LONG_H - far_h))
			if float(last) < float(ta["from"]) + far_h + 1.0:
				u = 1.0                                   # he would be there for less than an hour
		elif last > int(ta["until"]):                 # the last table: each is up in time to be at home by midnight
			last = clampi(floori(HOME_BY - far_h), int(ta["until"]), last)
		if regular >= 0 and regular < 2 and u < 1.0 and not seller and String((out[int(ta["from"]) - 1] as Array)[0]) != "part":
			out[int(ta["from"]) - 1] = [CityDay.INN, String(ctx["tap"])]      # two are there before the rest, whenever he comes
		for h4 in range(int(ta["from"]), maxi(last, int(ta["until"]))):       # (the plain day's own table lasts until nine: whoever lives far is off before)
			if String((out[h4] as Array)[0]) in ["home", "centre", CityDay.INN]:
				if h4 < last and String(ctx["tap"]) != "" and u < float(ta["p"]):
					out[h4] = [CityDay.INN, String(ctx["tap"])]
				else:
					out[h4] = green if String(ctx["tap"]) == "" and u < float(ta["green_p"]) and h4 == int(ta["from"]) and not green.is_empty() else home
	if band != "child" and not job and not id in (ctx["regulars"] as Array):
		for h10: int in CityDay.at_fire(ctx, _f(ctx, ri, 13) * 0.4):      # a small place: more of it by the one fire
			out[h10] = ["centre", String(ctx["blaze"])]
	# ---- a day of rest: no work but the beasts' and the water; together before noon, then on the green or at a neighbour's
	if rest:
		var re := _r("rest")
		for h15 in range(6, 18):
			if String((out[h15] as Array)[0]) in ["field", "meal", "yard"] or (String((out[h15] as Array)[0]) == "work" and (not job or (ctx["rests"] as Dictionary).has(String((out[h15] as Array)[1])))):
				out[h15] = home
		if _f(ctx, ri, 45) < float(re["p"]) and not seller and (not keeper or String(ctx["tap"]) == ""):
			for h16 in range(int(re["from"]), int(re["until"])):
				out[h16] = ["rite", String(ctx["mourn"])]
		if not green.is_empty() and _f(ctx, ri, 46) < float(re["green_p"]):
			for h17 in range(int(re["green"][0]), int(re["green"][1])):
				if String((out[h17] as Array)[0]) == "home":
					out[h17] = green
	# ---- a sorrow
	if sorrow:
		var so := _r("sorrow")
		for h5 in range(6, 12):
			if String((out[h5] as Array)[0]) in ["field", "rite"]:
				out[h5] = home
		if band != "child" and _f(ctx, ri, 9) < float(so["p"]):
			for h6 in range(int(so["from"]), int(so["until"])):
				out[h6] = ["mourn", String(ctx["mourn"])]
			if String(ctx["tap"]) != "" and not keeper and not seller and _f(ctx, ri, 10) < 0.5:
				for h7 in range(int(so["until"]), int(so["wake_until"])):
					out[h7] = [CityDay.INN, String(ctx["tap"])]
	# ---- a feast
	if feast and not green.is_empty() and _f(ctx, ri, 11) < float(fe["p"]):
		# (the regulars go in from the green at seven: the inn is not left to its keeper on the best night of the year)
		var in_by := int(ta["feast_in"]) if not keeper and id in (ctx["regulars"] as Array) else int(fe["until"]) - (2 if band == "child" else 0)
		for h8 in range(int(fe["from"]), in_by):
			if not keeper:
				out[h8] = green
	QuarterDay.after(out, r, ri, ctx, st, home)
	# ---- the lantern's round
	var doors: Array = ctx["round"]
	if String(ctx["lantern"]) == id and not doors.is_empty() and planted != "dark":
		var ro := _r("round")
		for h12 in 24:
			if CityDay._in(h12, int(ro["from"]), int(ro["until"])):
				out[h12] = ["post", "b:" + String(doors[posmod(h12 - int(ro["from"]), 24) % doors.size()])]
			elif CityDay._in(h12, int(ro["until"]), int(ro["sleep_until"])):
				out[h12] = home
	# ---- off to the next place, and home again
	var trip: Dictionary = NeighbourWalk.gone(st).get(id, {})
	if not trip.is_empty() and not hard:
		for h18 in range(int(trip["leave"]), int(trip["until"])):
			out[h18] = home if h18 >= int(trip["back"]) else ["lodging" if h18 >= int(trip["bed_h"]) else "abroad", String(trip["key"])]
		for h19 in int(CityDay.rules()["turn_h"]):          # the day ends in the small hours
			out[h19] = home if String(trip["leg"]) != "out" else ["lodging", String(trip["key"])]
	if hard:
		for h9 in 24:
			if String((out[h9] as Array)[0]) in ["field", "meal", "yard", "centre", CityDay.INN, "mourn", "rite", "post", "part", "core"] and not (h9 == 10 and (ctx["water"] as Dictionary).has(id)):
				out[h9] = home
	return out


static func _green(ctx: Dictionary, ri: int) -> Array:
	var ps: Array = (ctx["pieces"] as Array).filter(func(p: String) -> bool: return p != SettlementStall.TYPE)
	return ["centre", String(ps[_i(ctx, ri, 12, 0, ps.size() - 1)])] if not ps.is_empty() else []


## The working things of the place's quarters (docs/cloud/QUARTERS.md): [{at, face, works: [the houses of that quarter in which people work]}];
## [] where the place is not laid by quarters.
static func yards_of(rec: Dictionary) -> Array:
	var out: Array = []
	var qs: Array = rec.get("quarters", [])
	var sp: Dictionary = rec.get("space", {})
	for q: Dictionary in qs:
		var at := QuarterDay._common(q)
		var face := QuarterDay._face(q)
		var jet: Dictionary = sp.get("jetty", {})
		var edge: Array = sp.get("edge_at", []) if sp.get("edge_at", []) is Array else []
		if qs.size() == 1 and not jet.is_empty():                       # at the landward end of the boards
			at = (jet["pos"] as Vector2) - (jet["dir"] as Vector2) * (float(jet["half_len"]) + 1.5)
			face = jet["dir"]
		elif qs.size() == 1 and edge.size() == 2:
			at = edge[0]
			face = edge[1]
		var works: Array = []
		for b: Dictionary in rec["buildings"]:
			if String(b.get("quarter", "")) == String(q["id"]) and String(b.get("role", "")) == "work" and not (_r("rest")["works_on"] as Array).has(String(b["type"])):
				works.append(String(b["id"]))
		out.append({"at": at, "face": face, "works": works, "water": not jet.is_empty() and qs.size() == 1})
	return out


## Whether he with the lot `u` eats by the field at noon: so many do, and one always.
static func _eats_out(ctx: Dictionary, id: String, u: float, p: float) -> bool:
	return u < p or String(ctx["first"]) == id


## Whether weather that asks `asks` leaves him at `kind`: nobody lets the beasts go hungry, and plain rain stops only half of the work.
static func stays_out(kind: String, asks: StringName, r: Dictionary, ctx: Dictionary) -> bool:
	if not ctx.has("village") or planted == "still" or String(r.get("age_band", "")) == "child":
		return false
	if kind == "beasts" or kind == "abroad":      # (on the road there is no roof)
		return true
	return (asks == &"wet" or asks == &"pour") and kind in ["field", "meal", "work", "yard", WorksCrew.KIND] and _eats_out(ctx, String(r["id"]), float((ctx["land"] as Dictionary).get(String(r["id"]), 2.0)), float(_r("field")["wet_p"]))
