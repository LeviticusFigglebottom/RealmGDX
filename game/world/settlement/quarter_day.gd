class_name QuarterDay
extends RefCounted
## Lane N: who of a hamlet is where at which hour in each kind of quarter, and what an outlying hamlet does in its village
## (docs/cloud/n/QUARTER_HOURS.md). VillageDay's day is every small place's; this lays over it what a quarter lives by: the shepherd with
## the flock, the ferryman at his jetty, two at the saw or none, the day's end about the common thing. The table is data
## (data/world/quarter_day.json), the ground is worldgen's record (docs/cloud/QUARTERS.md), and beasts and fields keep their owners.
##
##   context(ctx, rec, cast, residents, core, land, mpm)   what does not change, written into VillageDay's ctx:
##        ctx.parts   the places of work: [{row, sky, does, tool, and either ref: [kind, id] or pt, apt, yaw, via}]
##        ctx.jobs    resident id -> [{spans: one a season [[from, until], ..], part, rest, feast}]
##        ctx.dusk    the places about the common thing at the day's end, in ctx.parts
##        ctx.stays   who keeps the hearth of a place that is never left alone ("" for none)
##        ctx.core  {core (record id), tap, holy, stall, green, way, len, early_h}, {} for a place that is nobody's hamlet
##   work(...), after(...)   lay it over the 24 places of VillageDay.hours_of_day
## New place kinds: "part" (id: which of ctx.parts), "core" (id: tap, stall, rite, green, play: in the village).
## Pure: record, cast and seed. `core`: {rec, cast, way (by the road, from middle to middle)} of the village a hamlet belongs to; `land`: SettlementAnimals.land_of.

const DATA_REL := "world/quarter_day.json"
const SALT := 0x4EC0

## Planted faults for the tests: "alone" (nobody goes to a place of work of the quarter), "one_saw" (a pair is not kept), "left" (nobody stays at
## the fold), "apart" (the hamlet has nothing to do with its village), "wet" (no weather sends anybody in from it).
static var planted := ""


## The creatures' animals by quarter, the flock with its day among them (`land_of` of a design, `plan` with that land): they come with that lane's branch
## (claude/prod-creatures-quarters). Until SettlementAnimals has them no flock goes out here, and nobody walks behind it.
static func land_of(design: Variant) -> Callable:
	var g: GDScript = SettlementAnimals
	return g.call(&"land_of", design) if _has(g, "land_of") else Callable()


static func _beasts(rec: Dictionary, seed_v: int, land: Callable) -> Array:
	# signal_fit: ok (`land` is valid only where SettlementAnimals has land_of, and there its plan takes the land as a third)
	return (SettlementAnimals as GDScript).call(&"plan", rec, seed_v, land) if land.is_valid() else []


static func _has(g: GDScript, method: String) -> bool:
	return g.get_script_method_list().any(func(m: Dictionary) -> bool: return String(m["name"]) == method)


static func rules() -> Dictionary:
	return SettlementPeople._data(DATA_REL)


static func _r(group: String) -> Dictionary:
	return rules().get(group, {}) as Dictionary


static func has_day(rec: Dictionary) -> bool:
	return not (rec.get("quarters", []) as Array).is_empty()


static func _lot(ctx: Dictionary, ri: int, what: int, day := 0) -> float:
	return RealmRng.draw_f01(int(ctx["seed"]), int(ctx["ent"]) * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT + what, day)


# ------------------------------------------------------------------ what does not change

static func context(ctx: Dictionary, rec: Dictionary, cast: Dictionary, core := {}, land := Callable(), mpm := 4.32) -> void:
	ctx["parts"] = []
	ctx["jobs"] = {}
	ctx["dusk"] = []
	ctx["stays"] = ""
	ctx["core"] = _core(rec, core, mpm)
	ctx["trades"] = {}
	for b: Dictionary in rec.get("buildings", []):
		ctx["trades"][String(b["id"])] = String(b["type"])
	var bed := _house(rec, {"id": ""}, [String(ctx["tap"])], "id")
	if not (ctx["core"] as Dictionary).is_empty() and String(ctx["core"]["tap"]) != "" and bool(bed.get("let", false)):
		ctx["tap"] = ""                               # a bed in somebody's home is no inn: they drink in the village's
		ctx["regulars"] = []
	if not has_day(rec):
		return
	var folk: Array = cast.get("residents", [])
	var flock := {}
	for f: Dictionary in _beasts(rec, int(ctx["seed"]), land):
		if flock.is_empty() and String(f["species"]) in ["sheep", "goat"] and f.has("day"):
			flock = f
	var hands: Array = []
	var old: Array = []
	var stay: Array = []
	var house: Array = []
	for ri in folk.size():
		var r: Dictionary = folk[ri]
		var id := String(r["id"])
		var band := String(r.get("age_band", ""))
		if String(r.get("work", "")) != "" and band != "child" and String(r.get("role", "")) != "innkeep" and int(r.get("person", 0)) == 0 and not (ctx["sellers"] as Dictionary).has(id) \
				and String((ctx["trades"] as Dictionary).get(String(r["work"]), "")) in (_r("spare")["at"] as Array):
			hands.append([2.0 + _lot(ctx, ri, 10), id])       # after all who have no trade
			stay.append([4, _lot(ctx, ri, 0), id])
			continue
		if band == "child" or String(r.get("work", "")) != "" or String(r.get("role", "")) == "innkeep" or r.has("visitor") or r.has("watch") or (ctx["sellers"] as Dictionary).has(id):
			continue
		var keeps := (ctx["water"] as Dictionary).has(id)
		var beasts := (ctx["tends"] as Dictionary).has(id)
		if String(ctx["lantern"]) != id:
			stay.append([3 if beasts else 0 if band == "elder" and not (ctx["sits"] as Array).has(id) else 1 if keeps else 2, _lot(ctx, ri, 0), id])
		if band == "elder":
			old.append([_lot(ctx, ri, 1), id])
		elif not keeps and not beasts and int(r.get("person", 0)) == 0 and String(ctx["lantern"]) != id and (String(ctx["first"]) != id or int(ctx["fields"]) == 0):
			hands.append([-float((ctx["land"] as Dictionary).get(id, 0.0)), id])      # whom the land can spare the soonest
		elif keeps and not beasts and int(r.get("person", 0)) == 0 and String(ctx["lantern"]) != id:
			house.append([4.0 + _lot(ctx, ri, 11), id])       # and last of all those who keep a house, but one of them
	stay.sort()
	house.sort()
	hands.append_array(house.slice(0, maxi(0, (ctx["water"] as Dictionary).size() - 1)))
	hands.sort()
	old.sort()
	var kinds := {}
	for q: Dictionary in rec["quarters"]:
		kinds[String(q.get("kind", ""))] = true
	for k: String in _r("stay")["kinds"]:
		if kinds.has(k) and String(ctx["stays"]) == "" and not stay.is_empty():
			ctx["stays"] = String((stay[0] as Array)[2])
	var free := {"hand": hands.map(func(h: Array) -> String: return String(h[1])), "elder": old.map(func(o: Array) -> String: return String(o[1]))}
	for w: String in free:
		(free[w] as Array).erase(ctx["stays"])
	for q2: Dictionary in rec["quarters"]:
		for row: Dictionary in (rules()["parts"] as Dictionary).get(String(q2.get("kind", "")), []):
			if planted != "alone":
				_give(ctx, rec, folk, q2, row, free, flock)
	var du := _r("dusk")
	for q3: Dictionary in rec["quarters"]:
		if (ctx["dusk"] as Array).is_empty():             # the place's own middle, once: the first is the heart
			for s: Dictionary in _about(ctx, rec, q3, folk.size()):
				ctx["dusk"].append((ctx["parts"] as Array).size())
				ctx["parts"].append(s.merged({"row": "dusk", "sky": du["sky"], "does": du["does"], "tool": ""}))


## One row of the table: its people and their places, or nothing when the quarter has neither.
static func _give(ctx: Dictionary, rec: Dictionary, folk: Array, q: Dictionary, row: Dictionary, free: Dictionary, flock: Dictionary) -> void:
	var who: Array = []
	if String(row["who"]) == "trade":
		for r: Dictionary in folk:
			var b := _house(rec, q, [String(r.get("work", ""))], "id")
			if String(r.get("work", "")) != "" and String(r.get("role", "")) != "innkeep" and not b.is_empty() and String(b["type"]) in (row["by"] as Array) and not (ctx["jobs"] as Dictionary).has(String(r["id"])):
				who.append(String(r["id"]))
	else:
		who = free[String(row["who"])]
	var n := mini(int(row["n"]), who.size())
	if n == 0 or bool(row.get("pair", false)) and n < int(row["n"]):
		return
	if planted == "one_saw" and bool(row.get("pair", false)):
		n = 1
	var spots := _places(ctx, rec, q, row, n, flock)
	if spots.is_empty():
		return
	var spans: Array = row["seasons"] if row.has("seasons") else [row["hours"], row["hours"], row["hours"], row["hours"]]
	for k in n:
		var id := String(who[k])
		var jobs: Array = (ctx["jobs"] as Dictionary).get_or_add(id, [])
		for s: Dictionary in spots[k % spots.size()]:
			jobs.append({"spans": spans.map(func(sp: Array) -> Array: return _cut(sp, s.get("between", [0, 24]))), "part": (ctx["parts"] as Array).size(),
				"rest": bool(row.get("rest", false)), "feast": bool(row.get("feast", false))})
			ctx["parts"].append(s.merged({"row": String(row["id"]), "sky": String(row.get("sky", "in")), "does": String(row.get("does", "")), "tool": String(row.get("tool", ""))}))
	if String(row["who"]) != "trade":
		free[String(row["who"])] = who.slice(n)


static func _cut(spans: Array, by: Array) -> Array:
	var out: Array = []
	for s: Array in spans:
		var a := maxi(int(s[0]), int(by[0]))
		var b := mini(int(s[1]), int(by[1]))
		if a < b:
			out.append([a, b])
	return out


## The places for `n` people at the first thing of row.at that the quarter has: for each of them a list, one place after another through the
## day (`between`: its hours). A place in or before a house and one at a pen are the crowd's own kinds (`ref`).
static func _places(ctx: Dictionary, rec: Dictionary, q: Dictionary, row: Dictionary, n: int, flock: Dictionary) -> Array:
	var sp: Dictionary = rec.get("space", {})
	var jet: Dictionary = sp.get("jetty", {})
	for at: String in row["at"]:
		var what := at.get_slice(":", 0)
		var of := at.get_slice(":", 1) if at.contains(":") else ""
		match what:
			"in", "door":
				var b := _house(rec, q, [of], "type")
				if not b.is_empty():
					return [[{"ref": ["inside" if what == "in" else "work", String(b["id"])]}]]
			"beasts":
				var herds: Array = ctx["herds"]
				for k in herds.size():
					if String(herds[k]["species"]) == of:
						return [[{"ref": ["beasts", str(k)]}]]
			"jetty":
				if not jet.is_empty():
					var d: Vector2 = jet["dir"]
					var land := (jet["pos"] as Vector2) - d * (float(jet["half_len"]) + 1.0)
					return [[{"pt": (jet["pos"] as Vector2) + d * (float(jet["half_len"]) - 1.2) + Vector2(-d.y, d.x) * 0.45, "apt": land, "yaw": atan2(d.x, d.y), "via": [land], "deck_y": float(jet["deck_y"])}]]
			"bank":
				if not jet.is_empty():
					var d2: Vector2 = jet["dir"]
					var foot := (jet["pos"] as Vector2) - d2 * (float(jet["half_len"]) + 1.5)
					return _each(_ring(ctx, rec, foot, d2, n, true))
			"edge":
				var e: Variant = sp.get("edge_at", [])
				if e is Array and (e as Array).size() == 2:
					return _each(_ring(ctx, rec, e[0], e[1], n, false))
			"common":
				return _each(_about(ctx, rec, q, n))
			"water":
				var trod := PackedVector2Array(sp.get("watering", []))
				if trod.size() > 1:
					return _each(_ring(ctx, rec, trod[trod.size() - 1], trod[trod.size() - 1] - trod[trod.size() - 2], n, true))
			"bar":
				var ways := PackedVector2Array(q.get("ways", []))
				if not ways.is_empty():
					var br := _r("bar")
					var inw := (_common(q) - ways[0]).normalized()
					for side: float in [1.0, -1.0]:
						var p := ways[0] + inw * float(br["in_m"]) + Vector2(-inw.y, inw.x) * side * float(br["off_m"])
						if _free(rec, p):
							return [[{"pt": p, "apt": p, "yaw": atan2(-inw.x, -inw.y)}]]
			"flock":
				if not flock.is_empty():
					return [_with_flock(rec, flock)]
	return []


## The shepherd's day by the flock's own: with it where it grazes, then, where the place has a way to the water, there; home when it goes home.
static func _with_flock(rec: Dictionary, flock: Dictionary) -> Array:
	var day: Dictionary = flock["day"]
	var grass := _beside(rec["pos"], day["at"], float(day["radius_m"]))
	var way := Array(PackedVector2Array(day["way"]))
	var foot: Vector2 = way[0] if not way.is_empty() else flock["at"]
	var out: Array = [grass.merged({"apt": foot, "via": way.slice(0, maxi(1, way.size() - 1)), "inner": [], "inner_of": "flock"})]
	var drink: Dictionary = day.get("drink", {})
	if drink.is_empty():
		return out
	var h := int(String(drink["from"]).get_slice(":", 0))
	out[0]["between"] = [0, h]
	var to_it := Array(PackedVector2Array(drink["way"]))
	var home := Array(PackedVector2Array(drink["home"]))
	home.reverse()
	out.append(_beside(rec["pos"], drink["at"], float(drink["radius_m"])).merged({"apt": home[0] if not home.is_empty() else foot, "via": home.slice(0, maxi(1, home.size() - 1)),
		"inner": to_it.slice(0, maxi(1, to_it.size() - 1)), "inner_of": "flock", "between": [h, 24]}))
	return out


static func _beside(home: Vector2, at: Vector2, r: float) -> Dictionary:
	var out := (home - at).normalized()
	return {"pt": at + out * r * 0.8, "yaw": atan2(-out.x, -out.y)}


static func _each(spots: Array) -> Array:
	return spots.map(func(s: Dictionary) -> Array: return [s])


## Where the boards of its jetty begin, [] without one.
static func _shore(rec: Dictionary) -> Array:
	var jet: Dictionary = (rec.get("space", {}) as Dictionary).get("jetty", {})
	return [] if jet.is_empty() else [(jet["pos"] as Vector2) - (jet["dir"] as Vector2) * (float(jet["half_len"]) + 0.5), jet["dir"]]


## `n` places about the common thing; where that is the jetty, on the bank before it.
static func _about(ctx: Dictionary, rec: Dictionary, q: Dictionary, n: int) -> Array:
	var sh := _shore(rec)
	if not sh.is_empty() and String((q.get("common", {}) as Dictionary).get("type", "")) in ["jetty", "ferry_stage"]:
		var bank := _ring(ctx, rec, (sh[0] as Vector2) - (sh[1] as Vector2) * 3.0, sh[1], n, true)
		if bank.size() < n and q.has("poly"):                  # and who finds no room there, on the common ground behind
			var held := ctx.merged({"parts": (ctx["parts"] as Array) + bank}, true)
			bank.append_array(_ring(held, rec, SettlementCity.poly_mid(q["poly"]), _face(q), n - bank.size(), false))
		return bank
	return _ring(ctx, rec, _common(q), _face(q), n, false)


## The middle of its common thing; where no such thing found room, of its common ground.
static func _common(q: Dictionary) -> Vector2:
	var c: Dictionary = q.get("common", {})
	return c["pos"] if c.has("pos") else SettlementCity.poly_mid(q["poly"])


static func _face(q: Dictionary) -> Vector2:
	var d: Vector2 = (q.get("common", {}) as Dictionary).get("dir", Vector2(0, 1))
	return d.normalized() if d.length() > 0.1 else Vector2(0, 1)


## The house of the quarter whose `key` is one of `any`, standing.
static func _house(rec: Dictionary, q: Dictionary, any: Array, key: String) -> Dictionary:
	for b: Dictionary in rec.get("buildings", []):
		if String(b[key]) in any and String(b.get("role", "")) != "ruin" and (String(q["id"]) == "" or String(b.get("quarter", q["id"])) == String(q["id"])):
			return b
	return {}


## `n` places round `at`, the nearest ring first, each looking at it: none in a house, in a thing of the square or nearer to another than
## apart_m, he of another row too. `behind`: only on the side away from `face` (a bank: the water lies before it).
static func _ring(ctx: Dictionary, rec: Dictionary, at: Vector2, face: Vector2, n: int, behind: bool) -> Array:
	var ru := _r("ring")
	var out: Array = []
	var f := face.normalized() if face.length() > 0.1 else Vector2(0, 1)
	for ring in int(ru["rings"]):
		var r := float(ru["from_m"]) + float(ru["step_m"]) * ring
		var arc := PI if behind else TAU
		var slots := maxi(3, int(arc * r / (float(ru["apart_m"]) * 1.25)))
		for k in slots:
			# (from the front outwards, a man here and a man there, not in file)
			var turn := arc / slots * float((k + 1) >> 1) * (1.0 if k % 2 == 0 else -1.0) + (arc / slots * 0.5 if ring % 2 == 1 else 0.0)
			var d := (-f if behind else f).rotated(turn)
			var p := at + d * r
			if behind and d.dot(f) > -0.15 or not _free(rec, p):
				continue
			var others: Array = out.duplicate()              # (typed: a worker lays the day, op_lint)
			others.append_array(ctx["parts"] as Array)
			if others.any(func(o: Dictionary) -> bool: return o.has("pt") and (o["pt"] as Vector2).distance_to(p) < float(ru["apart_m"])):
				continue
			out.append({"pt": p, "apt": p, "yaw": atan2(-d.x, -d.y)})
			if out.size() >= n:
				return out
	return out


## Whether a man can stand at `p`: not in the water before the jetty, in no house, nor in a thing of the common ground.
static func _free(rec: Dictionary, p: Vector2) -> bool:
	var ru := _r("ring")
	var sh := _shore(rec)
	if not sh.is_empty() and (p - (sh[0] as Vector2)).dot(sh[1]) > 0.0 and p.distance_to(sh[0]) < 30.0:
		return false                                       # beyond the bank there
	if _in_a_house(rec, p, float(ru["wall_m"])):
		return false
	for c: Dictionary in rec.get("centre_pieces", []):
		if (c["pos"] as Vector2).distance_to(p) < float(ru["piece_m"]):
			return false
	return true


## Whether `p` lies in a house, or less than `near` m from its wall.
static func _in_a_house(rec: Dictionary, p: Vector2, near: float) -> bool:
	for b: Dictionary in rec.get("buildings", []):
		var q := p - (b["pos"] as Vector2)
		var h: Vector2 = b["half"]
		if b.has("dir") and b.has("half_l"):               # it stands askew: its front looks along dir
			h = b["half_l"]
			var d: Vector2 = (b["dir"] as Vector2).normalized()
			q = Vector2(q.dot(Vector2(d.y, -d.x)), q.dot(d))
		if absf(q.x) < h.x + near and absf(q.y) < h.y + near:
			return true
	return false


## What a hamlet finds in the village whose people it belongs to, and how far that is.
static func _core(rec: Dictionary, core: Dictionary, mpm: float) -> Dictionary:
	if String(rec.get("of", "")) == "" or core.is_empty() or planted == "apart":
		return {}
	var village: Dictionary = core["rec"]
	var way: PackedVector2Array = core.get("way", PackedVector2Array())
	if way.size() < 2:
		way = PackedVector2Array([rec["pos"], village["pos"]])
	var l := NeighbourWalk.length(way)
	if l > float(_r("core")["far_m"]):
		return {}
	var pieces: Array = (village.get("centre_pieces", []) as Array).map(func(p: Dictionary) -> String: return String(p["type"]))
	var green: Array = pieces.filter(func(p: String) -> bool: return p != SettlementStall.TYPE)
	var out := {"core": String(village["id"]), "way": way, "len": l, "early_h": (l + float(_r("core")["within_m"])) / maxf(mpm, 0.01) / 60.0, "tap": VillageDay.tap_of(core["cast"]),
		"stall": SettlementStall.TYPE in pieces, "green": String(green[0]) if not green.is_empty() else "", "holy": "", "folk": (core["cast"]["residents"] as Array).size()}
	for k: String in VillageDay._r("sorrow").get("kinds", []):
		for b: Dictionary in village.get("buildings", []):
			if String(out["holy"]) == "" and String(b["type"]).contains(k) and String(b.get("role", "")) != "ruin":
				out["holy"] = String(b["id"])
	return out


# ------------------------------------------------------------------ the day

## His part in the quarter's work, over what the plain day of a village gave him between six and six.
static func work(out: Array, id: String, ctx: Dictionary, st: Dictionary, home: Array) -> void:
	var jobs: Array = (ctx.get("jobs", {}) as Dictionary).get(id, [])
	if jobs.is_empty():
		return
	for h in range(5, 19):
		if String((out[h] as Array)[0]) in ["field", "meal", "work", "yard"]:
			out[h] = home
	_lay(out, jobs, ctx, st, false)


static func _lay(out: Array, jobs: Array, _ctx: Dictionary, st: Dictionary, held: bool) -> void:
	var si := VillageDay._season(st)
	var rest := bool(st.get("rest", false))
	var feast := bool(st.get("feast", false))
	for j: Dictionary in jobs:
		if (rest or held) and not bool(j["rest"]):
			continue
		for s: Array in (j["spans"] as Array)[si]:
			for h in range(int(s[0]), int(s[1])):
				if feast and not bool(j["feast"]) and h >= int(VillageDay._r("feast")["from"]):
					continue
				out[h] = ["part", str(int(j["part"]))]


## What comes after everything else of the day but the lantern, a journey and a siege: the posts nobody may leave, the day's end about the
## common thing, the ways to the village, and who keeps the hearth.
static func after(out: Array, r: Dictionary, ri: int, ctx: Dictionary, st: Dictionary, home: Array) -> void:
	var id := String(r["id"])
	var band := String(r.get("age_band", "adult"))
	var jobs: Array = (ctx.get("jobs", {}) as Dictionary).get(id, [])
	var feast := bool(st.get("feast", false))
	if not jobs.is_empty():                      # (nor to fetch water)
		_lay(out, jobs.filter(func(j: Dictionary) -> bool: return not feast or bool(j["feast"])), ctx, st, true)
	if String(ctx.get("stays", "")) == id and planted != "left":
		for h0 in 24:
			if String((out[h0] as Array)[0]) != "beasts":            # (so small a place that whoever stays sees to them too)
				out[h0] = home
		return
	if r.has("visitor") or String(r.get("role", "")) == "innkeep":
		return
	var free := func(h: int) -> bool:
		var now: Array = out[posmod(h, 24)]
		return String(now[0]) in ["home", "centre", CityDay.INN, "rite", "mourn", "field", "meal", "yard"] or (String(now[0]) == "part" and String((ctx["parts"] as Array)[int(now[1])]["row"]) == "dusk")
	var du := _r("dusk")
	var dh := int((du["hour"] as Array)[VillageDay._season(st)])
	var spots: Array = ctx.get("dusk", [])
	var early_guest := (ctx["regulars"] as Array).find(id)              # (two of them are in the inn already)
	if not spots.is_empty() and not feast and String((out[dh] as Array)[0]) in (["home", "centre", CityDay.INN] + (["work", "yard"] if dh >= 17 else [])) and (early_guest < 0 or early_guest > 1 or dh < 17):
		if _lot(ctx, ri, 2, int(st.get("lot", 0))) < float(du["p"]) and ri < spots.size():
			out[dh] = ["part", str(int(spots[ri]))]
	var pa: Dictionary = ctx.get("core", {})
	if pa.is_empty() or (ctx["sellers"] as Dictionary).has(id):
		return
	var ru := _r("core")
	var early := floori(float(pa["early_h"]))
	var go := func(kind: String, from: int, until: int) -> void:
		var off := floori(float(from) - float(pa["early_h"]))
		# Of an evening on which he goes to the village's inn he leaves his work an hour sooner than on others: it is a long way (`leaves`).
		var may := func(h: int) -> bool:
			return bool(free.call(h)) or (kind == "tap" and planted != "till_six" and h >= int(_r("core")["evening"]["leaves"]) and String((out[posmod(h, 24)] as Array)[0]) == "work")      # (what the quarter lives by he sees to its end)
		while off < from and not bool(may.call(off)):
			off += 1                                          # he finishes what he is at, and is there later
		if kind == "tap":                                         # ... and stays the later, or does not go so far for nothing
			until = mini(maxi(until, ceili(float(off) + float(pa["early_h"])) + 2), floori(float(_r("core")["evening"]["home_by"]) - float(pa["early_h"])))
			if float(until) < float(off) + float(pa["early_h"]) + 1.0:
				return
		for h in range(off, until):
			if not bool(may.call(h)):
				return                                    # there is something he may not leave
		for h2 in range(off, until):
			out[posmod(h2, 24)] = ["core", kind]
	var hand := String(r.get("work", "")) == ""
	var tied := jobs.any(func(j: Dictionary) -> bool: return bool(j["rest"]))
	var lot := int(st.get("lot", 0))
	if feast:
		var fe: Dictionary = ru["feast"]
		if String(pa["green"]) != "" and not tied and _lot(ctx, ri, 3) < float(fe["p"]):
			for h3 in range(maxi(6, int(fe["from"]) - early - 1), int(fe["until"]) - (2 if band == "child" else 0)):
				out[h3] = ["core", "green"]
		return
	if bool(st.get("rest", false)) and String(ctx["mourn"]) == "" and not tied and _lot(ctx, ri, 4) < float(ru["rest"]["p"]):
		go.call("rite", int(ru["rest"]["from"]), int(ru["rest"]["until"]))
	elif bool(st.get("market", false)) and bool(pa["stall"]) and band != "child" and hand and not tied and String(ctx["first"]) != id and _lot(ctx, ri, 5, lot) < float(ru["market"]["p"]):
		var mf := int(ru["market"]["from"][0]) + int(_lot(ctx, ri, 6, lot) * 2.0)
		for h4 in range(maxi(6, mf - early - 1), mf + int(ru["market"]["stay_h"])):
			if String((out[h4] as Array)[0]) in ["field", "part", "home", "yard", "work", "centre"]:
				out[h4] = ["core", "stall"]
	if band == "child":
		if String(pa["green"]) != "" and float(pa["len"]) <= float(ru["play"]["most_m"]) and _lot(ctx, ri, 7) < float(ru["play"]["p"]):
			go.call("play", int(ru["play"]["from"]), int(ru["play"]["until"]))
		return
	var ev: Dictionary = ru["evening"]
	if tied or float(pa["len"]) > float(ev["most_m"]) or String(pa["tap"]) == "" or String(ctx["tap"]) != "" or CityDay._any(st, ev["spared"] as Array):
		return                                            # it sits in its own inn, or nowhere tonight
	var always: bool = String(r.get("work", "")) != "" and (ev["always"] as Array).has(String((ctx.get("trades", {}) as Dictionary).get(String(r["work"]), "")))
	var u := _lot(ctx, ri, 8, lot)
	if u < (float(ev["trade_p"]) if always else float(ev["p"])):
		var late := _lot(ctx, ri, 9, lot) < float(ev["late_p"])
		go.call("tap", int(ev["from"]), int(ev["late_until"]) if late else int(ev["until"]))


## Which row of the table he worked at in these hours ("" for none; the day's end is no work).
static func row_of(hours: Array, ctx: Dictionary) -> String:
	var parts: Array = ctx.get("parts", [])
	for at: Array in hours:
		if String(at[0]) == "part" and int(at[1]) < parts.size() and String(parts[int(at[1])]["row"]) != "dusk":
			return String(parts[int(at[1])]["row"])
	return ""
