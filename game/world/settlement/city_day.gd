class_name CityDay
extends RefCounted
## Lane N, the city by the hour (docs/cloud/n/CITY_LIFE.md): what a resident of a town does in each hour of one day. The
## plain day of SettlementPeople.cast has everybody at work from seven to six; here each keeps the hours of the house he
## works in (TownModel.hours_of, the very hours its card gives), the watch has its nights, and the town's day lies over
## it: market, rest, feast, curfew, dearth, siege.
##
##   context(rec, cast, shops, seed)  what does not change from day to day: whose house is which kind, the watch's posts
##   hours_of_day(r, ri, ctx, st)     24 places [kind, id], one an hour; {} days fall back to the plain schedule
##   visitors(rec, town_cast, near, seed)   people of the nearest villages, to be added to a town's cast
##
## `st`, the town's day (TownCity gives it): {market, rest, feast, crier (bools), curfew_from (hour or -1), law_from (the realm's own curfew by law, -1), crises, rhythm (TownRhythm's
## day), absent {resident id: true} (villagers gone to market), lost {resident id: true} (LostPeople: nowhere to be met),
## fire_at (the house that burns, "" for none)}. Pure: same record, seed and state, same day; no node, no clock, no save.
## Place kinds beside the schedule's own (home, work, centre, inn): "inside" (within the house he works in), "post"
## ("gate:<i>", "b:<building>" or "square"), "queue" (in line before a door), "away" (down the road from gate <i>).
## Numbers: data/world/city_day.json. Draws: RealmRng STREAM_PPL_SCHEDULE, keys from SALT.

const DATA_REL := "world/city_day.json"
const SALT := 0x4E00
const DAY_H := 24
const INN := "inn"      # theme-lint: ok (the schedule's place kind, SettlementPeople)

## Planted faults for the tests: "seven_to_six" (everybody by the plain day), "sleepy" (no night watch),
## "no_market" (a market day like any other), "blind" (no crisis is seen), "alone" (a house's one keeper goes to the square, to his
## stall or to bed, and its door says open), "one_room" (the whole town in one inn, as it was), "idle" (at work with empty hands, as it was until 1 January), "shut_stall" (a matter keeps a stallholder in the house).
static var planted := ""


static func rules() -> Dictionary:
	return SettlementPeople._data(DATA_REL)


static func _r(group: String) -> Dictionary:
	return rules().get(group, {}) as Dictionary


## Whether the place has a day of this kind: by its tier alone.
static func has_day(rec: Dictionary) -> bool:
	return String(rec.get("tier", "")) in (rules().get("tiers", []) as Array)


static func _f(seed: int, ent: int, ri: int, what: int) -> float:
	return RealmRng.draw_f01(seed, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + what, 0)


static func _i(seed: int, ent: int, ri: int, what: int, lo: int, hi: int) -> int:
	return RealmRng.draw_int_range(seed, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + what, 0, lo, hi)


# ------------------------------------------------------------------ what stays

## `shops`: building id -> kind of business (TownModel.plan_town over this very record, as the cards have it).
static func context(rec: Dictionary, cast: Dictionary, shops: Dictionary, seed: int) -> Dictionary:
	var ctx := {"seed": seed, "ent": RealmRng.hash_string(String(rec["id"])) % 100000, "shops": shops, "tier": String(rec.get("tier", ""))}
	var by_kind := {}
	for b: Dictionary in rec.get("buildings", []):
		var k := String(shops.get(String(b["id"]), ""))
		if k != "":
			(by_kind.get_or_add(k, []) as Array).append(String(b["id"]))
	ctx["by_kind"] = by_kind
	var pieces := {}
	for p: Dictionary in rec.get("centre_pieces", []):
		pieces[String(p["type"])] = true
	ctx["pieces"] = pieces.keys()
	ctx["blaze"] = fire_of(ctx["pieces"])
	ctx["market"] = String(_r("market").get("piece", "")) if pieces.has(String(_r("market").get("piece", ""))) else ""
	# The watch's round: every gate, the square, then the doors that are worth a look.
	var posts: Array[String] = []
	for g in gates_of(rec).size():
		posts.append("gate:%d" % g)
	posts.append("square")
	for k2: String in (_r("watch").get("door_posts", []) as Array):
		for bid: String in (by_kind.get(k2, []) as Array).slice(0, 1):
			posts.append("b:" + bid)
	ctx["posts"] = posts.slice(0, maxi(1, int(_r("watch").get("posts_max", 9))))
	var hand := {}                     # resident id -> which hand of his house he is
	var of_house := {}
	# A shop in a dwelling house is kept by its household, the grown one the card names first (TownSizes.people_of).
	var keeps := {}
	var kept := {}
	for r0: Dictionary in cast.get("residents", []):
		if String(r0.get("work", "")) != "":
			kept[String(r0["work"])] = true
	for r0: Dictionary in cast.get("residents", []):
		var hb := String(r0.get("laid_home", r0.get("home", "")))      # (who has wed out of it: SettlementPeople.rehouse)
		if shops.has(hb) and not kept.has(hb) and String(r0.get("work", "")) == "" and String(r0.get("age_band", "")) in ["adult", "elder"] \
				and not bool(r0.get("lodger", false)) and not r0.has("watch") and String(r0.get("role", "")) != "innkeep":
			kept[hb] = true
			keeps[String(r0["id"])] = hb
	# Where the whole household works elsewhere, a hand from another house minds the shop.
	var hands: Array = []
	for i0 in (cast.get("residents", []) as Array).size():
		var r00: Dictionary = cast["residents"][i0]
		if String(r00.get("work", "")) == "" and String(r00.get("age_band", "")) in ["adult", "youth"] and not r00.has("watch") and not r00.has("visitor") \
				and int(r00.get("person", 0)) == 0 and not keeps.has(String(r00["id"])) and String(r00.get("role", "")) != "innkeep":      # (he has his inn: the house he was to mind stood open and empty)
			hands.append([RealmRng.draw_f01(seed, int(ctx["ent"]) * 1000 + i0, RealmRng.STREAM_PPL_SCHEDULE, SALT + 4, 0), String(r00["id"])])
	hands.sort()
	# Each house looks for its hand from a place in that order of its own, so that one house more or less changes nobody else's work.
	var taken := {}
	for b0: Dictionary in rec.get("buildings", []):
		var id0 := String(b0["id"])
		if shops.has(id0) and not kept.has(id0) and not String(b0.get("role", "")) in [INN, "ruin"] and hands.size() - taken.size() > 20:
			kept[id0] = true
			keeps[_minder(hands, taken, id0)] = id0
	ctx["keeps"] = keeps
	ctx["sellers"] = {}                # who has a stall on the square
	for s0: Dictionary in cast.get("stalls", []):
		if s0.has("piece_index"):
			ctx["sellers"][String(s0.get("seller", ""))] = true
	# Whoever stands at a stall all day minds no house, and one man does not keep a house open day and night: another hand comes there too.
	var minders := {}
	var sleeps := {}                   # houses somebody lives in: by night there is a door to knock at
	for r1: Dictionary in cast.get("residents", []):
		sleeps[String(r1.get("home", ""))] = true
		var w1 := work_of(r1, ctx)
		if w1 != "" and not (ctx["sellers"] as Dictionary).has(String(r1["id"])):
			minders[w1] = int(minders.get(w1, 0)) + 1
	for b1: Dictionary in rec.get("buildings", []):
		var id1 := String(b1["id"])
		if not kept.has(id1) or not shops.has(id1) or String(b1.get("role", "")) in [INN, "ruin"] or planted == "alone":
			continue
		for _k in range(int(minders.get(id1, 0)), 2 if _always(hours_of(ctx, {}, id1)) and not sleeps.has(id1) else 1):
			if hands.size() - taken.size() > 20:
				keeps[_minder(hands, taken, id1)] = id1
	var line: Array = []               # one of each household, by lot: who stands in line when bread is short
	var stood := {}
	var residents: Array = cast.get("residents", [])
	for seller: bool in [false, true]:         # the first hand is one who is in the house
		for r2: Dictionary in residents:
			var w2 := work_of(r2, ctx)
			if w2 != "" and seller == ((ctx["sellers"] as Dictionary).has(String(r2["id"])) and planted != "alone"):
				hand[String(r2["id"])] = int(of_house.get(w2, 0))
				of_house[w2] = int(of_house.get(w2, 0)) + 1
	ctx["opens"] = {}                  # who opens a house or a stall: he is there when his hour comes, however long his way (SettlementCrowd.sets_out)
	for r3: Dictionary in residents:
		var id3 := String(r3["id"])
		if planted != "alone" and ((ctx["sellers"] as Dictionary).has(id3) or int(hand.get(id3, 9)) < (2 if _always(hours_of(ctx, {}, work_of(r3, ctx))) else 1)):
			ctx["opens"][id3] = true
	for ri in residents.size():
		var r: Dictionary = residents[ri]
		var w := work_of(r, ctx)
		if w != "":
			continue
		if String(r.get("age_band", "")) in ["adult", "youth"] and not r.has("watch") and not r.has("visitor") and not stood.has(String(r["household"])):
			stood[String(r["household"])] = true
			line.append([RealmRng.draw_f01(seed, int(ctx["ent"]) * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + 1, 0), String(r["id"])])
	line.sort()
	ctx["hand"] = hand
	_common_rooms(ctx, rec, cast)
	ctx["line"] = {}
	for i in mini(line.size(), int(_r("queue").get("most", 14))):
		ctx["line"][String((line[i] as Array)[1])] = i
	ctx["parts"] = []
	DrillYard.context(ctx, rec, cast)
	return ctx


## Each inn and tavern is the common room of the quarter about it (docs/cloud/n/VILLAGE_EVENING.md): ctx.houses, their ids, the inn first; ctx.room_of,
## which of them a grown resident sits in: the nearest to where he works, else to where he lives, one of his own quarter before any other, and
## whoever has a stall in the inn, where the strangers are; ctx.regulars, a few of each house who are there every night.
static func _common_rooms(ctx: Dictionary, rec: Dictionary, cast: Dictionary) -> void:
	var co := _r("common_room")
	var houses: Array = []
	var at := {}
	for b: Dictionary in rec.get("buildings", []):
		at[String(b["id"])] = b
		if String(b.get("role", "")) == INN:
			houses.push_front(String(b["id"]))
		elif String((ctx["shops"] as Dictionary).get(String(b["id"]), "")) in (co["kinds"] as Array) and String(b.get("role", "")) != "ruin":
			houses.append(String(b["id"]))
	ctx["houses"] = houses
	ctx["room_of"] = {}
	ctx["quarter"] = {}                # resident id -> the quarter he works in, else lives in
	ctx["regulars"] = {}
	ctx["stands_in"] = {}              # the same by quarter_id, of residents and of the houses
	for h0: String in houses:
		ctx["stands_in"][h0] = quarter_id(at[h0])
	if houses.is_empty():
		return
	var lots := {}
	var residents: Array = cast.get("residents", [])
	for ri in residents.size():
		var r: Dictionary = residents[ri]
		var id := String(r["id"])
		if String(r.get("age_band", "")) == "child" or String(r.get("role", "")) == "innkeep" or r.has("visitor") or r.has("watch") or work_of(r, ctx) in houses:
			continue
		var from: Dictionary = at.get(work_of(r, ctx), at.get(String(r.get("home", "")), {}))
		var best := String(houses[0])
		ctx["quarter"][id] = quarter_of(from)
		ctx["stands_in"][id] = quarter_id(from)
		if not from.is_empty() and not (ctx["sellers"] as Dictionary).has(id) and planted != "one_room":
			var bd := INF
			for h: String in houses:
				var d := (from["pos"] as Vector2).distance_to(at[h]["pos"]) + (0.0 if quarter_id(from) == quarter_id(at[h]) else float(co["other_quarter_m"]))
				if d < bd:
					bd = d
					best = h
		ctx["room_of"][id] = best
		if work_of(r, ctx) == "":
			(lots.get_or_add(best, []) as Array).append([RealmRng.draw_f01(int(ctx["seed"]), int(ctx["ent"]) * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + 24, 0), id])
	for h2: String in lots:
		(lots[h2] as Array).sort()
		for l: Array in (lots[h2] as Array).slice(0, int(co["regulars"])):
			ctx["regulars"][String(l[1])] = true


## Not the same people every night: whoever is wont to go stays at home on some, and one of the others goes, by the day's own lot (`st.lot`, the day;
## 0: as they are wont) and by what the day was in his quarter (common_room.push).
static func _tonight(out: Array, co: Dictionary, seed: int, ent: int, ri: int, quarter: String, st: Dictionary, home: Array) -> void:
	var lot := int(st.get("lot", 0))
	if lot == 0:
		return
	var push := 0.0
	for k: String in co["push"]:
		if bool(st.get(k, false)):
			push += float((co["push"][k] as Dictionary).get(quarter, 0.0))
	var u := RealmRng.draw_f01(seed, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + 25, lot)
	var wont := range(int(co["from"]), int(co["until"])).any(func(h: int) -> bool: return String((out[h] as Array)[0]) == INN)
	if wont and u >= float(co["wont_p"]) + push:
		for h in range(int(co["from"]), int(co["until"])):
			if String((out[h] as Array)[0]) == INN:
				out[h] = home
	elif not wont and u < float(co["other_p"]) + push:
		for h2 in range(int(co["from"]) + 1, int(co["from"]) + 3):
			if String((out[h2] as Array)[0]) == "home":
				out[h2] = [INN, ""]


## The quarter a building of a settlement record stands in, "" where the place has none. The one place that knows how the plan calls it.
## (A country laid in quarters writes `quarter_kind`, "forge_yard", beside `quarter`, "q1": a town may have two of one kind.)
static func quarter_of(b: Dictionary) -> String:
	return String(b.get("quarter_kind", b.get("quarter", b.get("district", ""))))


## Which of the place's quarters it is, for asking whether two houses stand in the same one.
static func quarter_id(b: Dictionary) -> String:
	return String(b.get("in_quarter", b.get("quarter", b.get("district", ""))))


## The one of `hands` ([lot, id] rows) who comes to the house `bid`, by a place in their order of its own; marked in `taken`.
static func _minder(hands: Array, taken: Dictionary, bid: String) -> String:
	var hid := ""
	var least := INF
	for hd: Array in hands:
		var u := fposmod(float(hd[0]) - float(RealmRng.hash_string(bid) % 9973) / 9973.0, 1.0)
		if u < least and not taken.has(hd[1]):
			least = u
			hid = String(hd[1])
	taken[hid] = true
	return hid


static func _always(hrs: Dictionary) -> bool:
	var o := int(hrs.get("open", 7))
	var c := int(hrs.get("close", 18))
	return not bool(hrs.get("shut", false)) and not hrs.is_empty() and (o == c or (o <= 0 and c >= DAY_H))


## The ways into a walled place, as FC wrote them down: rows of `walls` with `gate` true and `side` "gate".
static func gates_of(rec: Dictionary) -> Array:
	return (rec.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return bool(w.get("gate", false)) and String(w.get("side", "")) == "gate")


## Some of those without a trade serve the night watch, and a hall or a temple nobody was given to (the cast mans houses of
## work alone) gets one to keep it: marked in the cast, so that they are dressed for it and the cards know their names.
static func appoint(rec: Dictionary, cast: Dictionary, seed: int) -> void:
	var n := int((_r("watch").get("by_tier", {}) as Dictionary).get(String(rec.get("tier", "")), 0))
	var ent := RealmRng.hash_string(String(rec["id"])) % 100000
	var can: Array = []
	var at_stall := {}
	for s0: Dictionary in cast.get("stalls", []):
		at_stall[String(s0.get("seller", ""))] = true
	var residents: Array = cast.get("residents", [])
	for ri in residents.size():
		var r: Dictionary = residents[ri]
		if String(r.get("work", "")) == "" and not at_stall.has(String(r["id"])) and String(r.get("age_band", "")) == "adult" and int(r.get("person", 0)) == 0 and String(r.get("role", "")) != "innkeep":
			can.append([RealmRng.draw_f01(seed, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + 2, 0), ri])
	can.sort()
	var manned := {}
	for r1: Dictionary in residents:
		manned[String(r1.get("work", ""))] = true
	for b: Dictionary in rec.get("buildings", []):
		if String(b.get("role", "")) == "landmark" and not manned.has(String(b["id"])) and can.size() > n * 2 and not TownCatalog.kinds_for_type(String(b["type"])).is_empty():
			residents[int((can.pop_back() as Array)[1])]["work"] = String(b["id"])
	# The second half of the roll drills by day where there is a yard: of those the lot leaves, whoever lives nearest to it (through a city's streets
	# others walked three hours of the clock and came when it was over).
	var yard := DrillYard.yard_of(rec)
	if not yard.is_empty() and can.size() / 2 > n:
		var home := {}
		for b2: Dictionary in rec.get("buildings", []):
			home[String(b2["id"])] = b2["pos"]
		var rest := can.slice(n)
		var far := func(c: Array) -> float: return (home.get(String(residents[int(c[1])].get("home", "")), Vector2.INF) as Vector2).distance_squared_to(yard["pos"])
		rest.sort_custom(func(a: Array, b: Array) -> bool:
			var da: float = far.call(a)
			var db: float = far.call(b)
			return da < db if da != db else int(a[1]) < int(b[1]))
		can = can.slice(0, n) + rest
	for i in mini(n * 2, can.size() / 2):          # twice as many: the second half goes out under a curfew only
		var w: Dictionary = residents[int((can[i] as Array)[1])]
		w["watch"] = i
		w["calling"] = String(_r("watch").get("calling", "guard"))


## People of the villages nearest to `rec`, as residents of its cast for the market day: grown, without an office, each
## with his own name, face and village. `near`: [[distance, village record, village cast]], any order. [{resident, from id}].
static func visitors(rec: Dictionary, near: Array, seed: int) -> Array:
	var out: Array = []
	var m := _r("market")
	var most := int((m.get("visitors", {}) as Dictionary).get(String(rec.get("tier", "")), 0))
	var ways := gates_of(rec).size()
	if most <= 0 or ways <= 0:
		return out
	var rows := near.duplicate()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and String(a[1]["id"]) < String(b[1]["id"])))
	rows = rows.slice(0, int(m.get("villages", 3)))
	for vi in rows.size():
		var vrec: Dictionary = rows[vi][1]
		var ent := RealmRng.hash_string(String(vrec["id"])) % 100000
		var can: Array = []
		var folk: Array = (rows[vi][2] as Dictionary).get("residents", [])
		for ri in folk.size():
			var r: Dictionary = folk[ri]
			if String(r.get("age_band", "")) in ["adult", "youth"] and int(r.get("person", 0)) == 0 and String(r.get("role", "")) != "innkeep":
				can.append([RealmRng.draw_f01(seed, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + 3, 0), ri])
		can.sort()
		var share := mini(ceili(folk.size() * float(m.get("of_village", 0.25))), ceili(float(most) / rows.size()))
		# In by the gate that looks toward their village.
		var gate := 0
		var best := -INF
		var to := (vrec["pos"] as Vector2) - (rec["pos"] as Vector2)
		var gs := gates_of(rec)
		for g in gs.size():
			var dot := ((gs[g]["pos"] as Vector2) - (rec["pos"] as Vector2)).normalized().dot(to.normalized())
			if dot > best:
				best = dot
				gate = g
		for k in mini(share, can.size()):
			if out.size() >= most:
				break
			var src: Dictionary = folk[int((can[k] as Array)[1])]
			var r2 := src.duplicate(true)
			r2["id"] = "%s_v%d" % [String(rec["id"]), out.size()]
			r2["household"] = "%s_vh%d" % [String(rec["id"]), vi]
			r2["home"] = ""
			r2["work"] = ""
			r2["lodger"] = true                       # keeps no shop here
			r2["visitor"] = String(vrec.get("name", ""))
			r2["village"] = String(vrec["id"])
			r2["gate"] = gate
			r2["schedule"] = [[0, "away", str(gate)]]
			out.append({"resident": r2, "of": String(src["id"]), "village": String(vrec["id"])})
	return out


## The house `r` works in: the cast's, else the shop in his own dwelling house.
static func work_of(r: Dictionary, ctx: Dictionary) -> String:
	var w := String(r.get("work", ""))
	return w if w != "" else String((ctx.get("keeps", {}) as Dictionary).get(String(r["id"]), ""))


## What the hands of `r` do at his work before the house `bid`, {does, tool}, and where he stands for it, {pt, yaw}, when the trade's own bench,
## counter or anvil stands there (ctx.fronts, TownFronts) and he is its first hand. {} for a trade the table does not know.
static func hands_at(ctx: Dictionary, bid: String, r: Dictionary) -> Dictionary:
	var rows: Array = (_r("hands").get("kinds", {}) as Dictionary).get(String((ctx.get("shops", {}) as Dictionary).get(bid, "")), [])
	if rows.is_empty() or r.is_empty() or planted == "idle" or work_of(r, ctx) != bid:
		return {}
	var n := int((ctx.get("hand", {}) as Dictionary).get(String(r["id"]), 0))
	var row: Array = rows[n % rows.size()]
	var out := {"does": String(row[0]), "tool": String(row[1])}
	var fr: Dictionary = (ctx.get("fronts", {}) as Dictionary).get(bid, {})
	if n == 0 and not fr.is_empty():
		var yaw := float(fr["yaw"])
		var o := Vector2(sin(yaw), cos(yaw))
		var at := _r("hands")["at"] as Array
		out["pt"] = (fr["pos"] as Vector2) + Vector2(o.y, -o.x) * (float(row[2]) if row.size() > 2 else float(at[0])) + o * float(at[1])
		out["yaw"] = atan2(-o.x, -o.y)
	return out


# ------------------------------------------------------------------ the day

## The one of the watch who cries the news: the first of the second half of its roll.
static func is_crier(r: Dictionary, rec: Dictionary) -> bool:
	return r.has("watch") and int(r["watch"]) == int((_r("watch").get("by_tier", {}) as Dictionary).get(String(rec.get("tier", "")), 0))


## What one of a town's watch carries at his post and between two of them: of each pair one the lantern, the other the spear. "" for anybody else.
static func bears(r: Dictionary, kind: String) -> StringName:
	if kind != "post" or not r.has("watch") or planted == "idle":
		return &""
	return &"lantern" if int(r["watch"]) % 2 == 0 else &"spear"


## The hours of the night's watch.
static func is_night(hour: float) -> bool:
	var w := _r("watch")
	return _in(int(hour), int(w.get("from", 20)), int(w.get("until", 6)))


static func _in(h: int, from: int, until: int) -> bool:
	return (h >= from and h < until) if from <= until else (h >= from or h < until)


static func _any(st: Dictionary, of: Array) -> bool:
	if planted == "blind":
		return false
	return (st.get("crises", []) as Array).any(func(c: Variant) -> bool: return String(c) in of)


## The place of each hour, [[kind, id], ...] x 24. `st.called` (SettlementCrowd.call_out) goes over whatever the day would have.
static func hours_of_day(r: Dictionary, ri: int, ctx: Dictionary, st: Dictionary) -> Array:
	if (st.get("lost", {}) as Dictionary).has(String(r["id"])):      # missing, or dead since the town was peopled: at no hour, not even at home
		var nowhere: Array = []
		for _h in DAY_H:
			nowhere.append(["lost", String(r["home"])])
		return nowhere
	var out := _own_day(r, ri, ctx, st)
	if not (st.get("absent", {}) as Dictionary).has(String(r["id"])) and planted != "seven_to_six":
		DrillYard.lay(out, r, ri, ctx, st)
	for c: Array in (st.get("called", {}) as Dictionary).get(String(r["id"]), []):
		for h in DAY_H:
			if _in(h, int(c[0]), int(c[1])):
				# (called to his own work, and his stall is that work at this hour: there he is met, and people can buy)
				if String(c[2]) == "work" and String(c[3]) == String(r.get("work", "")) and String((out[h] as Array)[1]) == SettlementStall.TYPE and planted != "shut_stall":
					continue
				out[h] = [String(c[2]), String(c[3])]
	return out


static func _own_day(r: Dictionary, ri: int, ctx: Dictionary, st: Dictionary) -> Array:
	var plain: Array = []
	var sched: Array = r["schedule"]
	for h in DAY_H:
		var e: Array = sched[0]
		for s: Array in sched:
			if int(s[0]) <= h:
				e = s
		plain.append([String(e[1]), String(e[2])])
	var id := String(r["id"])
	var home: Array = ["home", String(r["home"])]
	if (st.get("absent", {}) as Dictionary).has(id):           # a villager gone to market in the town: not to be met at home
		var gone: Array = []
		for h1 in DAY_H:
			gone.append(home if _in(h1, 6, 18) else plain[h1])
		return gone
	if planted == "seven_to_six" or ctx.is_empty():
		return plain
	if ctx.has("village"):
		return VillageDay.hours_of_day(r, ri, ctx, st, plain, home)
	if r.has("visitor"):
		return _visit(r, ri, ctx, st)
	if r.has("watch"):
		return _watchman(r, ctx, st, home)
	var wid := work_of(r, ctx)
	var out: Array = _at_trade(r, wid, ri, ctx, st, plain, home) if wid != "" else plain.duplicate()
	var child := String(r.get("age_band", "")) == "child"
	var seed := int(ctx["seed"])
	var ent := int(ctx["ent"])
	var free := func(h: int) -> bool: return String((out[h] as Array)[0]) in ["home", "centre"]
	var siege := _any(st, _r("siege").get("crises", []) as Array)
	var feast := bool(st.get("feast", false)) and not _any(st, _r("feast").get("spared", []) as Array)
	# ---- a day like any other: many of those without a trade have no reason to go out
	if not bool(st.get("market", false)) and not feast and wid == "" and not (ctx.get("sellers", {}) as Dictionary).has(id) and _f(seed, ent, ri, 9) < float(_r("quiet").get("home_p", 0.0)):
		for h0 in range(6, 18):
			if String((out[h0] as Array)[0]) in ["centre", "work"]:
				out[h0] = home
	# ---- the market
	var m := _r("market")
	if bool(st.get("market", false)) and planted != "no_market" and not siege and wid == "" and _f(seed, ent, ri, 10) < float(m.get("out_p", 0.8)):
		var span: Array = m.get("span", [8, 13])
		var from := _i(seed, ent, ri, 11, int(span[0]), int(span[1]))
		for h2 in range(from, mini(from + int(m.get("stay_h", 3)), 18)):
			out[h2] = ["centre", _piece(ctx, String(ctx["market"]), seed, ent, ri)]
	# ---- the crier on the square
	var cr := _r("crier")
	if bool(st.get("crier", false)) and planted != "blind" and _f(seed, ent, ri, 19) < float(cr.get("p", 0.4)):
		var cw: Array = cr.get("crowd", [12, 14])
		for h9 in range(int(cw[0]), int(cw[1])):
			if free.call(h9):
				out[h9] = ["centre", _piece(ctx, String(ctx["market"]), seed, ent, ri)]
	# ---- a day of rest
	var re := _r("rest")
	if bool(st.get("rest", false)) and _f(seed, ent, ri, 12) < float(re.get("p", 0.4)):
		var temples: Array = (ctx["by_kind"] as Dictionary).get(String(re.get("kind", "")), [])
		if not temples.is_empty():
			for h3 in range(int(re.get("from", 8)), int(re.get("until", 10))):
				if free.call(h3):
					out[h3] = ["inside", temples[_i(seed, ent, ri, 13, 0, temples.size() - 1)]]
	# ---- a feast
	var fe := _r("feast")
	if feast and _f(seed, ent, ri, 14) < float(fe.get("p", 0.75)):
		var until := int(fe.get("until", 22)) - (2 if child else 0)
		for h4 in range(int(fe.get("from", 14)) + _i(seed, ent, ri, 15, 0, 2), until):
			if String((out[h4] as Array)[0]) in ["home", "centre", INN]:
				out[h4] = ["centre", _piece(ctx, "", seed, ent, ri)]
	elif not child and not siege:
		# ---- something to see of an evening
		var sh := _r("show")
		if _f(seed, ent, ri, 16) < float(sh.get("p", 0.07)):
			var houses: Array = []
			for k: String in (sh.get("kinds", []) as Array):
				houses.append_array((ctx["by_kind"] as Dictionary).get(k, []) as Array)
			if not houses.is_empty():
				var hb := String(houses[_i(seed, ent, ri, 17, 0, houses.size() - 1)])
				for h5 in range(int(sh.get("from", 18)), int(sh.get("from", 18)) + int(sh.get("stay_h", 3))):
					if String((out[h5] as Array)[0]) in ["home", "centre", INN] and is_open(ctx, st, hb, h5):
						out[h5] = ["inside", hb]
	# ---- the last table at the inn
	var la := _r("late")
	if not child and not siege and not _any(st, la.get("spared", []) as Array) and String((out[20] as Array)[0]) == INN and String((out[21] as Array)[0]) == "home" and _f(seed, ent, ri, 23) < float(la.get("p", 0.0)):
		for h12 in range(21, int(la.get("until", 23))):
			out[h12] = out[20]
	# ---- each to the common room of his quarter; where that is shut all evening, to the first house
	var rm := String((ctx.get("room_of", {}) as Dictionary).get(id, ""))
	if rm != "":
		var reg := (ctx["regulars"] as Dictionary).has(id) and not siege and not _any(st, _r("late").get("spared", []) as Array)
		var co := _r("common_room")
		if not reg:
			_tonight(out, co, seed, ent, ri, String(ctx["quarter"][id]), st, home)
		var to := rm if is_open(ctx, st, rm, int(co["from"])) else String((ctx["houses"] as Array)[0])      # one house an evening: when it shuts he goes home
		var across := int(st.get("curfew_from", -1)) >= 0 and String(ctx["stands_in"][id]) != String(ctx["stands_in"][to])      # with a curfew on nobody crosses the town for a drink
		for h13 in range(int(co["from"]), int(co["until"])):
			var was := String((out[h13] as Array)[0])
			if was != INN and not (reg and was in ["home", "centre"]):
				continue
			out[h13] = [INN, to] if is_open(ctx, st, to, h13) and not across else home
	# ---- the fire on the square is not left to itself of an evening
	if wid == "" and not child and not siege and not (ctx.get("regulars", {}) as Dictionary).has(id):
		for h11: int in at_fire(ctx, _f(seed, ent, ri, 22)):
			if String((out[h11] as Array)[0]) in ["home", "centre", INN]:
				out[h11] = ["centre", String(ctx["blaze"])]
	# ---- dearth: in line before the baker's door
	var q := _r("queue")
	if (ctx["line"] as Dictionary).has(id) and _any(st, q.get("crises", []) as Array):
		var before := ""
		for k2: String in (q.get("kinds", []) as Array):
			if before == "" and not ((ctx["by_kind"] as Dictionary).get(k2, []) as Array).is_empty():
				before = String((ctx["by_kind"] as Dictionary)[k2][0])
		if before != "":
			for h6 in range(int(q.get("from", 6)), int(q.get("until", 10))):
				out[h6] = ["queue", before]
	# ---- a fire: the same ones, with buckets
	if (ctx["line"] as Dictionary).has(id) and String(st.get("fire_at", "")) != "" and planted != "blind":
		for h10 in DAY_H:
			out[h10] = ["queue", String(st["fire_at"])]
	# ---- siege: within doors, but for an hour or two
	if siege and wid == "":
		var ou: Array = _r("siege").get("out", [10, 12])
		for h7 in DAY_H:
			if not _in(h7, int(ou[0]), int(ou[1])) and String((out[h7] as Array)[0]) in ["centre", "work", INN]:
				out[h7] = home
	# ---- curfew: off the streets; they set off an hour before the bell, so that it finds them at home
	var cf := int(st.get("curfew_from", -1))
	var until := int(st.get("curfew_until", 6))
	var by_law := cf < 0 and int(st.get("law_from", -1)) >= 0
	if by_law:           # no trouble in the town, but its realm has a curfew by law
		cf = int(st["law_from"])
		until = int(st.get("law_until", 5))
	if cf >= 0 and planted != "blind" and String(r.get("role", "")) != "innkeep":
		var lodge: Array = []
		if by_law and rm != "" and (ctx["regulars"] as Dictionary).has(id) and String((out[cf - 1] as Array)[0]) == INN:
			lodge = out[cf - 1]                                    # by the law's bell the regulars stay where they sit, till morning
		var far := rm != "" and String(ctx["stands_in"][id]) != String(ctx["stands_in"][rm])
		for h8 in DAY_H:
			if _in(h8, cf - (2 if far else 1), until) and String((out[h8] as Array)[0]) in ["centre", INN, "home"]:
				if not lodge.is_empty():
					if _in(h8, cf - 2, until):
						out[h8] = lodge
				elif String((out[h8] as Array)[0]) != "home":
					out[h8] = home
	return out


## The open fire among the kinds of piece `pieces`, "" for none. (Asked once, by the context: days are laid out on a worker.)
static func fire_of(pieces: Array) -> String:
	for p: String in _r("blaze").get("pieces", []):
		if p in pieces:
			return p
	return ""


## The hours one with the lot `u` sits by the open fire on the square, [] for most and where none burns.
static func at_fire(ctx: Dictionary, u: float) -> Array:
	var b := _r("blaze")
	return range(int(b.get("from", 18)), int(b.get("until", 22))) if String(ctx.get("blaze", "")) != "" and u < float(b.get("p", 0.08)) else []


static func _piece(ctx: Dictionary, want: String, seed: int, ent: int, ri: int) -> String:
	if want != "":
		return want
	var ps: Array = ctx["pieces"]
	return String(ps[_i(seed, ent, ri, 18, 0, ps.size() - 1)]) if not ps.is_empty() else ""


## The hours of the house `bid` on that day, as its card has them; {} for a house that is no business.
static func hours_of(ctx: Dictionary, st: Dictionary, bid: String) -> Dictionary:
	var k := String((ctx["shops"] as Dictionary).get(bid, ""))
	return TownModel.hours_of({"kind": k}, st.get("crises", []) as Array, st.get("rhythm", {}) as Dictionary) if k != "" else {}


static func is_open(ctx: Dictionary, st: Dictionary, bid: String, h: int) -> bool:
	var k := String((ctx["shops"] as Dictionary).get(bid, ""))
	return k != "" and TownModel.is_open({"kind": k}, float(h), st.get("crises", []) as Array, st.get("rhythm", {}) as Dictionary)


## The day of one with a trade: at his house while it is open, the keeper a little before; his own time as the plain day has it.
static func _at_trade(r: Dictionary, wid: String, ri: int, ctx: Dictionary, st: Dictionary, plain: Array, home: Array) -> Array:
	var kind := String((ctx["shops"] as Dictionary).get(wid, ""))
	if kind == "" or String(r.get("role", "")) == "innkeep":
		return plain.duplicate()
	var w := _r("work")
	var wt := _r("watch")
	var seed := int(ctx["seed"])
	var ent := int(ctx["ent"])
	var hand := int((ctx["hand"] as Dictionary).get(String(r["id"]), 0))
	var hrs := hours_of(ctx, st, wid)
	var o := int(hrs.get("open", 7))
	var c := int(hrs.get("close", 18))
	var shut := bool(hrs.get("shut", false))
	var always := _always(hrs)
	if always:
		var al := _r("always")
		o = int(al.get("night_from", 20)) if hand == 1 else int(al.get("night_until", 6))
		c = int(al.get("night_until", 6)) if hand == 1 else int(al.get("night_from", 20))
	var first := posmod(o - (int(w.get("early_h", 1)) if hand == 0 or (always and hand == 1) else 0), DAY_H)
	var stays := (hand == 0 or (always and hand == 1)) and planted != "alone"      # somebody is there while the door is open: not he goes to the square at noon
	# The gates want every man of the watch while a host lies before them.
	var to_gate := kind in (wt.get("house_kinds", []) as Array) and _any(st, _r("siege").get("crises", []) as Array)
	var n_gates := (ctx["posts"] as Array).filter(func(p: String) -> bool: return p.begins_with("gate:")).size()
	var stroll := _i(seed, ent, ri, 20, 9, 16) if _f(seed, ent, ri, 21) < float(_r("shut").get("out_p", 0.3)) else -1
	var out: Array = []
	for h in DAY_H:
		var p: Array = plain[h]
		if not shut and _in(h, first, c):
			if to_gate and n_gates > 0:
				out.append(["post", "gate:%d" % (ri % n_gates)])
			elif String(p[0]) == "centre" and h >= 7 and h < 18 and (not stays or (ctx.get("sellers", {}) as Dictionary).has(String(r["id"]))):
				out.append(p)                                    # his stall, or his midday on the square
			elif h < int(w.get("door_from", 6)) or h >= (int(_r("common_room")["within_from"]) if wid in (ctx.get("houses", []) as Array) else int(w.get("door_until", 20))):
				out.append(["inside", wid])
			else:
				out.append(["work", wid])
		elif h >= 18 and String(p[0]) in [INN, "centre"]:
			out.append(p)
		elif not shut and not to_gate and String(p[0]) == "centre" and h >= 7 and h < 18 and (ctx.get("sellers", {}) as Dictionary).has(String(r["id"])):
			out.append(p)                                        # his stall is kept the market's hours, whatever his house's are
		elif stroll >= 0 and _in(h, stroll, stroll + int(_r("shut").get("stay_h", 2))) and not (ctx["pieces"] as Array).is_empty():
			out.append(["centre", _piece(ctx, "", seed, ent, ri)])
		else:
			out.append(home)
	return out


## The night watch: two and two from post to post, a post an hour; the second half of the roll under a curfew only.
static func _watchman(r: Dictionary, ctx: Dictionary, st: Dictionary, home: Array) -> Array:
	var w := _r("watch")
	var n := int((w.get("by_tier", {}) as Dictionary).get(String(ctx["tier"]), 0))
	var i := int(r["watch"])
	var out: Array = []
	var posts: Array = ctx["posts"]
	var called := planted != "sleepy" and (i < n or (int(st.get("curfew_from", -1)) >= 0 and planted != "blind"))
	var siege := _any(st, _r("siege").get("crises", []) as Array)
	var gates := posts.filter(func(p: String) -> bool: return p.begins_with("gate:"))
	var cr := _r("crier")
	var cries := i == n and bool(st.get("crier", false)) and planted != "blind"      # the first of the second half has the bell
	for h in DAY_H:
		if cries and _in(h, int(cr.get("from", 11)), int(cr.get("until", 15))):
			out.append(["post", "square"])
		elif siege and i >= n and planted != "sleepy" and not gates.is_empty() and not _in(h, int(w.get("from", 20)), int(w.get("until", 6))):
			out.append(["post", gates[i % gates.size()]])        # the gates by day: the second half of the roll
		elif called and not (siege and i >= n) and _in(h, int(w.get("from", 20)), int(w.get("until", 6))):
			@warning_ignore("integer_division")
			var pair := i / 2
			var turn := posmod(h - int(w.get("from", 20)), DAY_H)
			if siege and not gates.is_empty():
				out.append(["post", gates[pair % gates.size()]])
			else:
				out.append(["post", posts[(turn + pair * 2) % posts.size()]])
		else:
			out.append(home)
	return out


## A villager's day at the market: in by the gate, round the stalls, home by the gate. On any other day he is not here.
static func _visit(r: Dictionary, ri: int, ctx: Dictionary, st: Dictionary) -> Array:
	var m := _r("market")
	var away: Array = ["away", str(int(r["gate"]))]
	var here := bool(st.get("market", false)) and planted != "no_market" and not _any(st, m.get("stay_away", []) as Array)
	var seed := int(ctx["seed"])
	var ent := int(ctx["ent"])
	var ih: Array = m.get("in_h", [7, 9])
	var oh: Array = m.get("out_h", [15, 17])
	var a := _i(seed, ent, ri, 30, int(ih[0]), int(ih[1]))
	var b := _i(seed, ent, ri, 31, int(oh[0]), int(oh[1]))
	var out: Array = []
	for h in DAY_H:
		out.append(["centre", _piece(ctx, String(ctx["market"]), seed, ent, ri)] if here and h >= a and h < b else away)
	return out
