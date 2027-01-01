class_name TradeRuns
extends RefCounted
## Cloud U (the lead, 25 December: "places that need each other"; docs/cloud/u/TRADE_ROADS.md): the carters who bring what one place of
## this country makes to the one that lacks it. Pure: who serves whom follows from the places' niches (cloud W, TownNiches: a record's
## `makes`, `wares`, `lacks`) and where a cart is from the seed and the minute, so it is the same after a load and nothing is saved.
##
##   pairs(recs, home)          [{i, good, ware, back, from, to (settlement ids), from_name, to_name}], each maker and buyer once
##   on_the_road(...)           {id: its record on every road of its way (RoadRoutes.on_roads)} at minute T
##   dear_level(ratio)          0 to 3: how loud a price is talked of
##
## A carter is one person for good: out one morning, home the next one after he has arrived. He sets out on neither leg while the caller
## says that something stops him (`stopped`: a siege, a sickness, the river over the planks).

const DATA_REL := "surfacing/road_trade.json"
const DAY := 1440
const ID_BASE := 8_000_000              # clear of WorldErrands' ids (7,000,000 and the day) and of the Chronicle's typed ones
const SALT := 0x54524144                # "TRAD"
const STREAM := RealmRng.STREAM_TRV_ENCOUNTER

## The planted faults (tests): "none" nobody ever loads a cart; "anywhere" they carry to places that lack nothing.
static var planted := ""
static var _doc := {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(DATA_REL)
		_doc = v if v is Dictionary else {}
	return _doc


static func good_word(good: String) -> String:
	return String((doc().get("goods", {}) as Dictionary).get(good, good))


## What people call `good` where it is made: the place's own ware for the good it lives by, else the plain word.
static func ware_of(rec: Dictionary, good: String) -> String:
	var goods: Array = rec.get("makes", [])
	var wares: Array = rec.get("wares", [])
	if goods.is_empty() or String(goods[0]) != good or wares.is_empty() or String(wares[0]) in (doc().get("not_a_load", []) as Array):
		return good_word(good)
	return String(wares[0])


## A village and its outlying hamlets (`of`: the village's hamlet_id) are one settlement, one name and one market: the village's own record, with
## what its hamlets make beside what it makes itself, and without what it need not send away for.
static func parishes(recs: Array) -> Array:
	var out: Array = []
	for r: Dictionary in recs:
		if r.has("of"):
			continue
		var own := recs.filter(func(o: Dictionary) -> bool: return o.has("of") and int(o["settlement_id"]) == int(r["settlement_id"]))
		if own.is_empty():
			out.append(r)
			continue
		var p := r.duplicate()
		var makes: Array = (r.get("makes", []) as Array).duplicate()
		for o: Dictionary in own:
			for g: Variant in o.get("makes", []):
				if not makes.has(g):
					makes.append(g)
		p["makes"] = makes
		p["lacks"] = (r.get("lacks", []) as Array).filter(func(l: Dictionary) -> bool: return not makes.has(l["good"]))
		out.append(p)
	return out


## `recs`: the settlement records of the country ({settlement_id, name, pos, makes, wares, lacks}); `home` {settlement_id, name, pos}: the
## journey's home, which has no niche: it sells what `doc.home` says and sends to the nearest for what they live by.
static func pairs(recs: Array, home: Dictionary) -> Array:
	if planted == "none":
		return []
	var by := {}
	for r: Dictionary in (recs if planted == "last_hamlet" else parishes(recs)):
		if int(r.get("settlement_id", 0)) != 0 and not (r.get("makes", []) as Array).is_empty():
			by[int(r["settlement_id"])] = r
	var keys: Array = by.keys()
	keys.sort()
	var hd: Dictionary = doc().get("home", {})
	var hgoods: Array = hd.get("goods", [])
	var hwares: Array = hd.get("wares", hgoods)
	var out: Array = []
	var add := func(maker: Dictionary, buyer: Dictionary, good: String, ware: String) -> void:
		for p: Dictionary in out:
			if int(p["from"]) == int(maker["settlement_id"]) and int(p["to"]) == int(buyer["settlement_id"]):
				return                               # one carter for a pair: he takes what is needed most
		out.append({"good": good, "ware": ware, "from": int(maker["settlement_id"]), "to": int(buyer["settlement_id"]),
			"from_name": String(maker["name"]), "to_name": String(buyer["name"]), "back": "", "back_good": ""})
	for k: int in keys:
		var r: Dictionary = by[k]
		if planted == "anywhere":
			var g0 := String((r["makes"] as Array)[0])
			add.call(r, by[keys[(keys.find(k) + 1) % keys.size()]], g0, ware_of(r, g0))
			continue
		for l: Dictionary in r.get("lacks", []):
			var good := String(l["good"])
			var from := int(l.get("from", 0))
			if by.has(from) and from != k:
				add.call(by[from], r, good, ware_of(by[from], good))
			elif not home.is_empty() and good in hgoods:
				add.call(home, r, good, String(hwares[mini(hgoods.find(good), hwares.size() - 1)]))
	if not home.is_empty() and planted != "anywhere":
		var near := keys.duplicate()
		near.sort_custom(func(a: int, b: int) -> bool:
			var da := (by[a]["pos"] as Vector2).distance_to(home["pos"])
			var db := (by[b]["pos"] as Vector2).distance_to(home["pos"])
			return da < db or (da == db and a < b))
		var got: Array = hgoods.duplicate()
		for k: int in near:
			var g := String((by[k]["makes"] as Array)[0])
			if not g in got and got.size() < hgoods.size() + int(hd.get("wants", 2)):
				got.append(g)
				add.call(by[k], home, g, ware_of(by[k], g))
	# A cart does not go home empty where the one it came from lacks what the other makes. That pair then needs no carter of its own.
	var kept: Array = []
	for p: Dictionary in out:
		var both := false
		for q: Dictionary in kept:
			if int(q["from"]) == int(p["to"]) and int(q["to"]) == int(p["from"]):
				q["back"] = p["ware"]
				q["back_good"] = p["good"]
				both = true
		if not both and kept.size() < int(doc().get("most_pairs", 12)):
			p["i"] = kept.size()
			kept.append(p)
	return kept


## The leg pair `p` is on, or was on last, at minute `T`, on a way of `L` metres: {n, back, t0}. Both legs take whole days, the night of an
## arrival included; the seed says on which day of the turn it begins and at what minute of the morning.
static func leg_at(p: Dictionary, L: float, seed_val: int, T: float) -> Dictionary:
	var d := doc()
	var v := RoadLifeMix.m_per_game_min(float((d["party"] as Dictionary)["speed_mps"]))
	var days := maxi(1, ceili(L / maxf(v, 0.01) / float(d.get("day_min", 720)))) + int(d.get("rest_days", 0))
	var i := int(p["i"])
	var phase := RealmRng.draw_int_range(seed_val, i, STREAM, SALT, 0, 0, 2 * days - 1)
	var late := RealmRng.draw_int_range(seed_val, i, STREAM, SALT, 1, 0, int(d.get("jitter_min", 90)))
	var from := float(int(d.get("from_h", 7)) * 60 + late)
	var n := floori((T - from - float(phase * DAY)) / float(days * DAY))
	return {"n": n, "back": posmod(n, 2) == 1, "t0": float((phase + n * days) * DAY) + from}


## Everyone of them on the roads at `T`: {id: [its record on each road of its way]}. `stopped`: Callable(pair) -> why nobody sets out ("" when
## nothing stops them). `kept`: the caller's own, {id: [leg number, its records]}: who is on the way already goes on whatever begins behind him.
static func on_the_road(prs: Array, d: Dictionary, net: Dictionary, seed_val: int, T: float, names: Dictionary, stopped: Callable, kept: Dictionary) -> Dictionary:
	var out := {}
	for p: Dictionary in prs:
		var id := ID_BASE + int(p["i"])
		var a := int(p["from"])
		var b := int(p["to"])
		var sids: Dictionary = net.get("sids", {})
		if not sids.has(a) or not sids.has(b):
			continue
		var ways: Array = p.get_or_add("way", [RoadRoutes.way(net, String(sids[a]), String(sids[b])), RoadRoutes.way(net, String(sids[b]), String(sids[a]))])
		var L := RoadRoutes.length(ways[0])
		if L <= 0.0:
			continue
		var leg := leg_at(p, L, seed_val, T)
		if gone_m(d, float(leg["t0"]), T) >= L:
			kept.erase(id)
			continue
		if not kept.has(id) or int(kept[id][0]) != int(leg["n"]):
			if String(stopped.call(p)) != "":
				continue
			kept[id] = [int(leg["n"]), _records(p, ways[int(leg["back"])], leg, d, names, seed_val)]
		out[id] = kept[id][1]
	return out


static func gone_m(d: Dictionary, t0: float, T: float) -> float:
	return RoadLifeMix.m_per_game_min(float((doc()["party"] as Dictionary)["speed_mps"])) * RoadParties.moving_min(d, t0, T, true, false, [], 0.0)


static func _records(p: Dictionary, way: Array, leg: Dictionary, d: Dictionary, names: Dictionary, seed_val: int) -> Array:
	var kinds: Dictionary = (d.get("chronicle", {}) as Dictionary).duplicate()
	kinds["trade"] = doc()["party"]
	var back := bool(leg["back"])
	var id := ID_BASE + int(p["i"])
	var rec := RoadParties.chronicle_rec({"chronicle": kinds}, {"id": id, "kind": "trade", "origin": int(p["to" if back else "from"]), "destination": int(p["from" if back else "to"]),
		"troops": 1 + int(p["i"]) % 2}, float(leg["t0"]), names)
	rec["names"] = RoadParties.names_of(seed_val, id, int(rec["people"]))      # another world, another carter
	rec["trade"] = {"i": int(p["i"]), "n": int(leg["n"]), "back": back, "good": String(p["back_good" if back else "good"]), "ware": String(p["ware"]),
		"maker": int(p["from"]), "buyer": int(p["to"]), "maker_name": String(p["from_name"]), "buyer_name": String(p["to_name"])}
	rec["load"] = String(p["back"]) if back else String(p["ware"])
	rec["trades"] = String(rec["load"]) != ""
	return RoadRoutes.on_roads({"way": way, "m": 0.0}, rec)


static func dear_level(ratio: float) -> int:
	var n := 0
	for x: Variant in ((doc().get("dear", {}) as Dictionary).get("levels", [1.2, 1.8, 2.6]) as Array):
		n += int(ratio >= float(x))
	return n


## One of the lines of `list`, for this person and this trip.
static func pick(list: Array, who: int, n: int) -> String:
	return String(list[posmod(who + n, list.size())]) if not list.is_empty() else ""


static func with_cap(vars: Dictionary) -> Dictionary:
	for k: String in ["ware", "load"]:
		var w := String(vars.get(k, ""))
		vars[k.capitalize()] = w.left(1).to_upper() + w.substr(1)
	return vars
