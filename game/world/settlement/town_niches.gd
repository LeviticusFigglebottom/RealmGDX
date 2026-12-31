class_name TownNiches
extends RefCounted
## Cloud W, the owner's order of 25 December (docs/cloud/TOWNS_PLAN.md 2, docs/cloud/w/NICHES.md): what each place of a country lives by, and
## why. Pure: the same places give the same niches on every machine (whole numbers; the seed is asked for one small draw).
##
##   TownNiches.plan(places, seed) -> [record, ...] in the order of `places`
## A place: {key, name, biome, tier, pos: Vector2, ground: {share: 0..1}, sites: {poi id: metres}, reason: int, kind: String, trade: ""}.
## `trade` given: the place stands already and lives by that (settlement_rules.json trades); only the niches of that trade are asked.
## A record: {id, trade, sure (0..100), also: [ids], goods: [ids for the stalls], wares: [words], lacks: [{good, from: key or "", m}],
##   why: [[what, detail], ...] the strongest first, "again": true where the country has another of its kind}.
## A settlement's profile and its record carry it as worldgen reads it (told): niche (the id), niche_more [ids], makes, wares,
## lacks [{good, from: settlement id, at: hamlet id, m}], sure (0..1), niche_why.
## Everything with a name is data: data/themes/<theme>/lands/niches.json.

const RegionPlan := preload("res://world/region/region_plan.gd")
const REL := "lands/niches.json"
## The first number of a country (RegionSwitch) that is built by its niches: the one with quarters (docs/cloud/TOWNS_PLAN.md).
const FROM := 4
const KEYS: Array[String] = ["niche", "niche_more", "makes", "wares", "lacks", "sure", "niche_why"]
const S_DRAW := "niches"
const ONE := 64                          # a ground share of 1

## The planted faults (tests): "alike" gives each place its own best and asks no neighbour; "flat" reads no ground.
static var planted := ""
static var _doc := {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = ThemeData.load_json(REL)
		_doc = v if v is Dictionary else {}
	return _doc


static func forget() -> void:
	_doc = {}


static func rule(k: String, or_else: Variant) -> Variant:
	return (doc().get("rule", {}) as Dictionary).get(k, or_else)


static func niche(id: String) -> Dictionary:
	for n: Dictionary in doc().get("niches", []):
		if String(n["id"]) == id:
			return n
	return {}


static func plan(places: Array, seed_v: int) -> Array:
	var all: Array = doc().get("niches", [])
	if all.is_empty():
		return places.map(func(_p: Dictionary) -> Dictionary: return {})
	var rows: Array = places.map(func(p: Dictionary) -> Array: return scores(p, seed_v))
	var got: Array = []
	got.resize(places.size())
	var taken := {}
	var trades := {}
	var left: Array = range(places.size())
	var least := int(rule("least", 40))
	while not left.is_empty():
		var bi := -1
		var bn := -1
		var best := -1
		for i: int in left:
			var row: Array = rows[i]
			var own := _top(row)
			var of := String((places[i] as Dictionary).get("of", ""))
			if of != "" and left.any(func(o: int) -> bool: return String((places[o] as Dictionary).get("of", "")) == ""):
				continue                           # the villages choose first; their hamlets do what is left to do there
			for n in all.size():
				var sc := int(row[n]["score"])
				if sc <= 0:
					continue
				if of != "" and range(places.size()).any(func(k: int) -> bool: return got[k] is Dictionary and _one_parish(places[k], places[i]) and (String((got[k] as Dictionary)["id"]) == String(all[n]["id"]) or String(all[n]["trade"]) != "grain" and String((got[k] as Dictionary)["trade"]) == String(all[n]["trade"]))):
					continue                       # no hamlet lives by what its village or its neighbour there lives by; corn has its farm and its mill
				if planted != "alike":
					if taken.has(n):
						sc = 0 if _other(row, taken, own * least / 100) else sc / 4
					if trades.has(String(all[n]["trade"])):
						sc = sc * int(rule("trade_again", 45)) / 100
				if sc > best:
					best = sc
					bi = i
					bn = n
		if bi < 0:                                 # nothing fits what is left (every score 0): the first of all, honestly unsure
			bi = left[0]
			bn = _of_trade(all, String((places[bi] as Dictionary).get("trade", "")))
		got[bi] = _record(places[bi], rows[bi], all, bn, taken.has(bn))
		taken[bn] = true
		trades[String(all[bn]["trade"])] = true
		left.erase(bi)
	for i in places.size():
		(got[i] as Dictionary)["lacks"] = _lacks(places, got, i)
	return got


static func _one_parish(a: Dictionary, b: Dictionary) -> bool:
	var of := String(b["of"])
	return String(a["key"]) == of or String(a.get("of", "")) == of


static func _top(row: Array) -> int:
	var m := 0
	for r: Dictionary in row:
		m = maxi(m, int(r["score"]))
	return m


## Has this place another niche the country has not yet, worth at least `least`?
static func _other(row: Array, taken: Dictionary, least: int) -> bool:
	for n in row.size():
		if not taken.has(n) and int(row[n]["score"]) >= maxi(least, 1):
			return true
	return false


static func _of_trade(all: Array, trade: String) -> int:
	for n in all.size():
		if trade == "" or String(all[n]["trade"]) == trade:
			return n
	return 0


## Every niche's score for a place, in the order of the file: [{score, why: [[points, what, detail], ...]}, ...].
static func scores(p: Dictionary, seed_v: int) -> Array:
	var eco: Dictionary = SettlementPlanner.biome_settlement(String(p.get("biome", ""))).get("economy", {})
	var ext: Dictionary = eco.get("extended", {}) if eco.get("extended") is Dictionary else {}
	var out: Array = []
	var bound := String(p.get("trade", ""))
	var n := 0
	for nd: Dictionary in doc().get("niches", []):
		n += 1
		if bound != "" and String(nd["trade"]) != bound:
			out.append({"score": 0, "why": []})
			continue
		var why: Array = []
		var sum := 0
		var parts := 0
		var most := ["", -1]
		for g: String in nd.get("yield", {}):
			var w := int(nd["yield"][g])
			var y := roundi(float(eco.get(g, 0.5)) * 1000.0)
			sum += w * y
			parts += w
			if y > int(most[1]):
				most = [g, y]
		var land := sum / maxi(parts, 1) + int(nd.get("add", 0))
		if int(most[1]) >= 900:
			why.append([int(most[1]) - 600, "land", most[0]])
		for e: String in nd.get("ext", {}):
			var x := int(nd["ext"][e]) * roundi(float(ext.get(e, 0.0)) * 1000.0) / 1000
			land += x
			if x > 0:
				why.append([x, "ext", e])
		var sites := _site_share(p, nd)
		var gain := ONE
		for k: String in nd.get("fit", {}):
			var v := share(p, k) if k != "by_site" else int(sites[0])
			gain += int(nd["fit"][k]) * v / ONE
			if int(nd["fit"][k]) * v / ONE >= 8:
				why.append([int(nd["fit"][k]) * v * 14 / ONE, k, sites[1] if k == "by_site" else ""])
		var sc := land * gain / ONE
		var tier := int((nd.get("tier", {}) as Dictionary).get(String(p.get("tier", "hamlet")), 100))
		sc = sc * tier / 100
		var rs := int((nd.get("reason", {}) as Dictionary).get(reason_of(p), 100))
		sc = sc * rs / 100
		if rs > 100:
			why.append([(rs - 100) * 10, "reason", ""])
		var kd := int((nd.get("kind", {}) as Dictionary).get(String(p.get("kind", "")), 100))
		sc = sc * kd / 100
		if kd > 100:
			why.append([(kd - 100) * 10, "kind", ""])
		if not _holds(p, nd, ext, int(sites[0])) and bound == "":
			sc = 0
		var d := int(rule("draw", 6))
		if d > 0:
			sc = sc * (100 - d + int(RealmRng.hash_string("%s|%s|%d|%s" % [S_DRAW, p.get("key", ""), seed_v, nd["id"]]) & 0x7fffffff) % (2 * d + 1)) / 100
		why.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]) if int(a[0]) != int(b[0]) else String(a[1]) < String(b[1]))
		out.append({"score": sc, "why": why})
	return out


static func reason_of(p: Dictionary) -> String:
	var names: Array = doc().get("reasons", [])
	var i := int(p.get("reason", 0))
	return String(names[i]) if i > 0 and i < names.size() else ""


## A share of the ground in 64ths.
static func share(p: Dictionary, k: String) -> int:
	return 0 if planted == "flat" else clampi(roundi(float((p.get("ground", {}) as Dictionary).get(k, 0.0)) * ONE), 0, ONE * 3 / 2)


## [share, poi] of the nearest of the niche's sites: "#tag" takes every point of interest with that tag.
static func _site_share(p: Dictionary, nd: Dictionary) -> Array:
	var near := int(rule("site_near_m", 700))
	var best := [0, ""]
	var ids: Array = (p.get("sites", {}) as Dictionary).keys()
	ids.sort()
	for id: String in ids:
		for w: String in nd.get("sites", []):
			if w == id or (w.begins_with("#") and w.trim_prefix("#") in PoiTags.of(id)):
				var s := clampi((near - int(p["sites"][id])) * ONE * 3 / (near * 2), 0, ONE)      # whole within a third of the way
				if s > int(best[0]) and planted != "flat":
					best = [s, id]
	return best


static func _holds(p: Dictionary, nd: Dictionary, ext: Dictionary, by_site: int) -> bool:
	var needs: Dictionary = nd.get("needs", {})
	if needs.is_empty():
		return true
	for k: String in needs:
		match k:
			"ext":
				if (needs[k] as Array).any(func(e: String) -> bool: return float(ext.get(e, 0.0)) > 0.0):
					return true
			"kind":
				if String(p.get("kind", "")) in (needs[k] as Array):
					return true
			"reason":
				if reason_of(p) in (needs[k] as Array):
					return true
			"by_site":
				if by_site >= int(needs[k]):
					return true
			_:
				if share(p, k) >= int(needs[k]):
					return true
	return false


static func _record(p: Dictionary, row: Array, all: Array, n: int, again: bool) -> Dictionary:
	var nd: Dictionary = all[n]
	var tier := String(p.get("tier", "hamlet"))
	var mine := int(row[n]["score"])
	var next := 0
	for i in row.size():
		if i != n:
			next = maxi(next, int(row[i]["score"]))
	var sure := clampi(50 + (mine - next) * 50 * 100 / (maxi(mine, 1) * int(rule("sure_span", 60))), 0, 100) if mine >= next else mine * 50 / next      # under 50: its neighbours have what it would do best
	# What else it is something of: the best of the rest that sell another thing.
	var also: Array = []
	var order: Array = range(row.size()).filter(func(i: int) -> bool: return i != n and int(row[i]["score"]) * 100 >= mine * int(rule("also_least", 45)))
	order.sort_custom(func(a: int, b: int) -> bool: return int(row[a]["score"]) > int(row[b]["score"]) if int(row[a]["score"]) != int(row[b]["score"]) else a < b)
	var kinds := {String(nd["trade"]): true}
	for i: int in order:
		if also.size() < int((rule("also", {}) as Dictionary).get(tier, 0)) and not kinds.has(String(all[i]["trade"])):
			kinds[String(all[i]["trade"])] = true
			also.append(String(all[i]["id"]))
	var goods: Array = (nd["goods"] as Array).duplicate()
	for a: String in also:
		for g: String in (niche(a)["goods"] as Array).slice(0, 1):
			if not goods.has(g):
				goods.append(g)
	goods = goods.slice(0, maxi(int((rule("goods", {}) as Dictionary).get(tier, 2)), 1))
	var eco: Dictionary = SettlementPlanner.biome_settlement(String(p.get("biome", ""))).get("economy", {})
	var ext: Dictionary = eco.get("extended", {}) if eco.get("extended") is Dictionary else {}
	var wares: Array = (nd.get("ext", {}) as Dictionary).keys().filter(func(e: String) -> bool: return float(ext.get(e, 0.0)) > 0.0)
	wares.sort_custom(func(a: String, b: String) -> bool:
		var va := int(nd["ext"][a]) * roundi(float(ext[a]) * 1000.0)
		var vb := int(nd["ext"][b]) * roundi(float(ext[b]) * 1000.0)
		return va > vb if va != vb else a < b)
	wares = wares.map(ware)
	for w: String in nd.get("wares", []):
		if not wares.has(w):
			wares.append(w)
	var out := {"id": String(nd["id"]), "trade": String(nd["trade"]), "sure": sure, "also": also, "goods": goods, "wares": wares.slice(0, 2), "lacks": [],
		"why": (row[n]["why"] as Array).slice(0, 3).map(func(w: Array) -> Array: return [w[1], w[2]])}
	if again:
		out["again"] = true
	return out


## What place `i` sends for, and the nearest place of the country that has it.
static func _lacks(places: Array, got: Array, i: int) -> Array:
	var p: Dictionary = places[i]
	var eco: Dictionary = SettlementPlanner.biome_settlement(String(p.get("biome", ""))).get("economy", {})
	var needs: Dictionary = niche(String(got[i]["id"])).get("lacks", {})
	var poor := int(rule("poor_land", 300))
	var rows: Array = []
	for g: String in needs:
		if g in (got[i]["goods"] as Array):
			continue
		var from := ""
		var m := 0
		for j in places.size():
			if j != i and g in (got[j]["goods"] as Array):
				var d := roundi((places[j]["pos"] as Vector2).distance_to(p["pos"]))
				if from == "" or d < m:
					from = String(places[j]["key"])
					m = d
		var gives := roundi(float(eco.get(g, 0.5)) * 1000.0)
		rows.append([int(needs[g]) * 1000000 / (gives + poor) * (3 if from != "" else 2), {"good": g, "from": from, "m": m}])      # a thing a neighbour has is sent for sooner
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]) if int(a[0]) != int(b[0]) else String(a[1]["good"]) < String(b[1]["good"]))
	return rows.slice(0, int(rule("lacks", 3))).map(func(r: Array) -> Dictionary: return r[1])


# ------------------------------------------------------------------ out of a country

## The places of a country, from its design and what SettlementPlanner.profiles knows of each (`out`: hamlet, fit, facts); `bound`: they keep
## the trade they have.
static func places_of(design: RegionDesign, out: Array, bound: bool) -> Array:
	var near_m := float(rule("bridge_near_m", 420))
	var list: Array = []
	for pf: Dictionary in out:
		var hm: Dictionary = pf["hamlet"]
		var c: Vector2 = hm["pos"]
		var fx: Dictionary = pf.get("facts", {})
		var pl: Dictionary = fx.get("plan", {}) if fx.get("plan") is Dictionary else {}
		var ground: Dictionary = (pf["fit"] as Dictionary).duplicate()
		var bridge := INF
		for b: Dictionary in design.bridges:
			var bp: Variant = b["pos"]
			bridge = minf(bridge, (Vector2(bp.x, bp.z) if bp is Vector3 else bp as Vector2).distance_to(c))
		ground["bridge"] = snappedf(clampf(1.5 * (1.0 - bridge / near_m), 0.0, 1.0), 1.0 / 64.0)
		# A place stands on level ground with one road to its gate: what lies further round it says more. The hills round about, and
		# whether the highroad passes, with how many lanes.
		var here := design.sample_height(c.x, c.y)
		var top := here
		for k in 12:
			for r: float in [80.0, 160.0, 240.0, 320.0]:
				var q := c + SettlementPlanner.dodecagon()[k] * r
				top = maxf(top, design.sample_height(q.x, q.y))
		ground["hills"] = snappedf(clampf((top - here - float(rule("hills_from_m", 10))) / float(rule("hills_m", 30)), 0.0, 1.5), 1.0 / 64.0)
		var lanes := 0
		var high := false
		for rd: Dictionary in design.plan.get("roads", []):
			var m2 := RegionPlan.polyline_distance(rd["points"], c.x, c.y)
			high = high or (String(rd["kind"]) == "highroad" and m2 < float(rule("highroad_near_m", 260)))
			lanes += int(String(rd["kind"]) != "trail" and m2 < float(rule("lane_near_m", 130)))
		ground["roads"] = snappedf(clampf((3.0 if high else 0.0) / 5.0 + float(maxi(0, lanes - 2)) / 5.0, 0.0, 1.0), 1.0 / 64.0)
		var sites := {}
		for st: Dictionary in design.plan.get("sites", []):
			var id := String(st.get("poi", ""))
			var m := roundi((st["pos"] as Vector2).distance_to(c))
			if id != "" and m < int(sites.get(id, 1 << 30)):
				sites[id] = m
		list.append({"key": String(hm.get("id", "")), "of": String(hm.get("of", "")), "name": String(hm.get("name", "")), "biome": String(hm.get("biome", "")), "tier": SettlementTown.tier_of(hm, pl), "pos": c,
			"ground": ground, "sites": sites, "reason": String(fx.get("founding_reason", "0")).to_int(), "kind": String(pl.get("kind_id", "")), "people": int(hm.get("population", 0)),
			"trade": String(pf.get("trade", "")) if bound else ""})
	# The first place of the country: the biggest, where the others go to market.
	var first := -1
	for i in list.size():
		if first < 0 or int(list[i]["people"]) > int(list[first]["people"]):
			first = i
	for i2 in list.size():
		var fx2: Dictionary = out[i2].get("facts", {})
		list[i2]["ground"].merge({"first": 1.0 if i2 == first and int(list[i2]["people"]) > 0 else 0.0, "border": 1.0 if bool(fx2.get("border", false)) else 0.0}, true)
	return list


## A record of `plan` as a profile and a settlement's record carry it; `out`: the profiles, for the numbers of those it sends to.
static func told(n: Dictionary, out: Array) -> Dictionary:
	if n.is_empty():
		return {}
	var ids := {}
	for pf: Dictionary in out:
		ids[String(pf["hamlet"].get("id", ""))] = int(pf["hamlet"].get("settlement_id", 0))
	return {"niche": n["id"], "niche_more": n["also"], "makes": n["goods"], "wares": n["wares"], "sure": float(n["sure"]) / 100.0, "niche_why": n["why"],
		"lacks": (n["lacks"] as Array).map(func(l: Dictionary) -> Dictionary: return {"good": l["good"], "from": int(ids.get(l["from"], 0)), "at": l["from"], "m": l["m"]})}


# ------------------------------------------------------------------ in words

## "mining village", "forge town": the niche's label with the size of the place.
static func label(id: String, tier := "village") -> String:
	return String(niche(id).get("label", "")).format({"size": String((doc().get("sizes", {}) as Dictionary).get(tier, tier))})


## A sentence of `said`, filled.
static func say(key: String, with: Dictionary) -> String:
	return String((doc().get("said", {}) as Dictionary).get(key, "")).format(with)


## Why, in words: [text, ...].
static func reasons(rec: Dictionary) -> Array:
	return (rec.get("why", rec.get("niche_why", [])) as Array).map(func(w: Array) -> String:
		var d := String(w[1])
		return String((doc().get("why", {}) as Dictionary).get(String(w[0]), "")).format({"good": good(d), "ware": ware(d), "site": d.replace("_", " ")}))


## What people call a special good of the land.
static func ware(id: String) -> String:
	return String((doc().get("ware_names", {}) as Dictionary).get(id, id.replace("_", " ")))


static func good(id: String) -> String:
	return ValleySurfaces.display_name(StringName(id)).to_lower() if ValleySurfaces.BASE_PRICES.has(StringName(id)) else id


## The tags of the points of interest (data/biomes/_pois.json).
class PoiTags:
	static var _by := {}

	static func of(id: String) -> Array:
		if _by.is_empty():
			var v: Variant = DataRoot.load_json(DataRoot.biomes_dir().path_join("_pois.json"))
			var by := {}                      # whole before anybody sees it: a country is planned on a worker
			for p: Dictionary in (v as Dictionary).get("pois", []) if v is Dictionary else []:
				by[String(p["id"])] = p.get("tags", [])
			_by = by
		return _by.get(id, [])
