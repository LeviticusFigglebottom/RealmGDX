class_name SeatWays
extends RefCounted
## Cloud U (docs/cloud/u/SEAT.md): where the seat of the realm and the nearest city lie, which way one goes, and what is there. One
## answer for everybody who is asked: a traveller on the road, a keeper, a signpost, a notice board.
##
##   find(...)      pure: the Chronicle's rows, the walked country and where he is -> {here, seat, city}, each {} where there is none
##   of(lv, ...)    the same for a live world, with what stands there (`draws`)
##   way_line, keeper_lines, post_line, board_facts   that answer in words (the theme's realm/seat_words.json)
##
## An answer: {sid, name, realm, ruler, walked (it stands in this country), inside (he stands in it), way (a quarter), dist_m, gate (the
## node where the road leaves for it), gate_way, seat, city, draws [ids]}.
##
## The seat is the capital of the living realm that holds the town he is in, while that realm still holds it. A city is what the Chronicle
## counts as one (row `tier`), and in the walked country the ground must be built as one too: nobody sends him to a village by that name.
## A city he can walk to is nearer than any that has no ground here, for those lie past the country's edge. Which way such a place lies is
## said as the fingerposts say it, by its bearing from home; the gate is the one the Chronicle's own caravans take there (RoadRoutes).
## Nothing is saved or drawn by lot.

const REL := "realm/seat_words.json"
const CITY_TIERS := ["city", "metropolis", "capital"]
## A place without ground here is thought of at least this far out (as a share of the country's half width), so that it never seems to
## lie inside the country, whose own towns stand closer together than in the Chronicle.
const OUT := 2.0

## Tests only, the planted faults.
static var planted_fallen_seat := false      # a fallen realm's seat, or one another realm took, is told
static var planted_town_city := false        # any market town passes for a city
static var planted_turned := false           # the way is told turned about
static var planted_big_promise := false      # every place is said to have everything
static var planted_silent := false           # nobody says a word of it
static var planted_guess := false            # where there is none, home is named


static func doc() -> Dictionary:
	return ThemeData.table(REL)


# ------------------------------------------------------------------ pure

## `rows`, `realms`: get_settlements() and get_realms(). `land`: {hub (the home town's id), half (m), places: [{sid, at: Vector2, tier}], net
## (RoadRoutes.graph, or {})}. `from`: {sid (the town he is in or nearest to), pos: Vector2 (m), inside}.
static func find(rows: Array, realms: Array, land: Dictionary, from: Dictionary) -> Dictionary:
	var by := {}
	for r: Dictionary in rows:
		by[int(r["id"])] = r
	var ground := {}
	for p: Dictionary in land.get("places", []):
		ground[int(p["sid"])] = p
	var here := int(from["sid"])
	var out := {"here": here, "seat": {}, "city": {}}
	if not by.has(here):
		return out
	for rl: Dictionary in realms:
		var cap := int(rl.get("capital", 0))
		if int(rl["id"]) != int(by[here].get("owner", 0)) or int(rl["id"]) == 0 or not by.has(cap):
			continue
		var stands := bool(rl.get("alive", false)) and int(rl.get("settlements", 1)) > 0 and int(by[cap].get("owner", 0)) == int(rl["id"]) and _lived(by[cap])
		if stands or planted_fallen_seat:
			out["seat"] = _way_to(cap, by, ground, land, from)
			if not (out["seat"] as Dictionary).is_empty():
				out["seat"].merge({"realm": String(rl.get("name", "")), "ruler": String(rl.get("leader_name", "")) if int(rl.get("leader", 0)) != 0 else "", "seat": true}, true)
	var near := {}
	var far := {}
	var home: Dictionary = by.get(int(land.get("hub", 0)), by[here])
	for id: int in by:
		var row: Dictionary = by[id]
		if int(row.get("tier", 0)) < (TownWorld.CITY_TIER - int(planted_town_city)) or not _lived(row):
			continue
		if ground.has(id):
			if not String(ground[id].get("tier", "")) in CITY_TIERS and not planted_town_city:
				continue
			var d := (Vector2(ground[id]["at"]) - Vector2(from["pos"])).length()
			if near.is_empty() or d < float(near["d"]) or (d == float(near["d"]) and id < int(near["id"])):
				near = {"id": id, "d": d}
		else:
			var df := _vox(row).distance_to(_vox(home))
			if far.is_empty() or df < float(far["d"]) or (df == float(far["d"]) and id < int(far["id"])):
				far = {"id": id, "d": df}
	var best: Dictionary = near if not near.is_empty() else far
	if best.is_empty() and planted_guess:
		best = {"id": int(home["id"])}
	if not best.is_empty():
		out["city"] = _way_to(int(best["id"]), by, ground, land, from)
		if not (out["city"] as Dictionary).is_empty():
			out["city"]["city"] = true
	if not out["seat"].is_empty() and not out["city"].is_empty() and int(out["seat"]["sid"]) == int(out["city"]["sid"]):
		out["seat"]["city"] = true
		out["city"] = out["seat"]                      # one place, told once
	return out


static func _vox(row: Dictionary) -> Vector2:
	return Vector2(float(row.get("x", 0)), float(row.get("z", 0)))


static func _lived(row: Dictionary) -> bool:
	return int(row.get("population", 0)) > 0 and String(row.get("name", "")) != ""


static func _way_to(sid: int, by: Dictionary, ground: Dictionary, land: Dictionary, from: Dictionary) -> Dictionary:
	var pos: Vector2 = from["pos"]
	var out := {"sid": sid, "name": String(by[sid]["name"]), "realm": "", "ruler": "", "walked": ground.has(sid), "inside": bool(from.get("inside", false)) and int(from["sid"]) == sid,
		"way": "", "dist_m": 0.0, "gate": "", "gate_way": "", "seat": false, "city": false, "draws": []}
	if out["inside"]:
		return out
	var to := Vector2.ZERO
	if ground.has(sid):
		to = Vector2(ground[sid]["at"]) - pos
		out["dist_m"] = to.length()
	else:
		var hub := int(land.get("hub", 0))
		var d := _vox(by[sid]) - _vox(by.get(hub, by[int(from["sid"])]))
		if d == Vector2.ZERO:
			return {}
		out["dist_m"] = d.length() / RoadRoutes.VOX_PER_M
		to = d.normalized() * maxf(float(out["dist_m"]), float(land.get("half", 0.0)) * OUT) - pos
		var g: Dictionary = land.get("net", {})
		var node := String((g.get("sids", {}) as Dictionary).get(hub, ""))
		if node != "":
			out["gate"] = RoadRoutes.gate_toward(g, node, d)
			if String(out["gate"]) != "":
				out["gate_way"] = TownWorld.way_word(Vector2(g.at[out["gate"]]) - Vector2(g.at[node]))
	out["way"] = TownWorld.way_word(-to if planted_turned else to)
	return out


## What is told of a place: the ids of `draws` whose business kinds it has (a town of this country) or whose houses the Chronicle has standing.
static func draws_of(kinds: Array, types: Array) -> Array:
	return (doc().get("draws", []) as Array).filter(func(d: Dictionary) -> bool:
		return planted_big_promise or (d["kinds"] as Array).any(func(k: String) -> bool: return kinds.has(k)) or (d["types"] as Array).any(func(t: String) -> bool: return types.has(t))) \
		.map(func(d: Dictionary) -> String: return String(d["id"]))


## The house types standing in the Chronicle's own plan of a place (get_site_plan_json): not those a sack burned and nobody raised again.
static func standing(plan: Variant) -> Array:
	var out: Array = []
	if plan is Dictionary:
		for st: Dictionary in (plan as Dictionary).get("structures", []):
			var fate: Array = st.get("fate", [])
			if int(st.get("since", 0)) <= int(plan.get("year", 0)) and (fate.is_empty() or String(fate[-1]["change"]) != "burned"):
				out.append(String(st["type"]))
	return out


## The road that leaves node `node` of the country's net toward the place of an answer: its id, "" when none does.
static func road_from(g: Dictionary, node: String, e: Dictionary) -> String:
	if g.is_empty() or e.is_empty():
		return ""
	var to := String((g.sids as Dictionary).get(int(e["sid"]), "")) if bool(e["walked"]) else String(e["gate"])
	var w := RoadRoutes.way(g, node, to)
	return String(w[0]["road"]) if not w.is_empty() else ""


static func _words(e: Dictionary) -> Dictionary:
	var d := doc()
	var dist := ""
	for row: Array in d.get("miles", []):
		if dist == "" and float(e["dist_m"]) <= float(row[0]):
			dist = String(row[1])
	var there := PackedStringArray()
	for w: Dictionary in d.get("draws", []):
		if (e["draws"] as Array).has(String(w["id"])) and there.size() < int(d.get("draws_most", 3)):
			there.append(String(w["text"]))
	var said := there[0] if there.size() == 1 else ("" if there.is_empty() else ", ".join(there.slice(0, -1)) + String(d.get("and", "")) + there[-1])
	return {"name": e["name"], "realm": e["realm"], "ruler": e["ruler"], "way": e["way"], "dist": dist, "gate": e["gate_way"], "arm": e.get("arm", ""), "draws": said}


## The `n`th of `lines` that can be filled for `e` (of those that can), "" for none.
static func fill(lines: Array, e: Dictionary, n: int) -> String:
	if e.is_empty() or planted_silent:
		return ""
	var v := _words(e)
	var fit := lines.filter(func(t: String) -> bool: return not v.keys().any(func(k: String) -> bool: return t.contains("{%s}" % k) and String(v[k]) == ""))
	return String(fit[posmod(n, fit.size())]).format(v) if not fit.is_empty() else ""


static func _what(e: Dictionary) -> String:
	return "both" if bool(e["seat"]) and bool(e["city"]) else ("seat" if bool(e["seat"]) else "city")


static func _where(e: Dictionary) -> String:
	return "here" if bool(e["inside"]) else ("walk" if bool(e["walked"]) else "beyond")


## What there is to tell of `w` (find): the seat, the city, or the one place that is both.
static func told(w: Dictionary) -> Array:
	var out: Array = []
	for k: String in ["seat", "city"]:
		var e: Dictionary = w.get(k, {})
		if not e.is_empty() and (out.is_empty() or int(out[0]["sid"]) != int(e["sid"])):
			out.append(e)
	return out


## One spoken sentence, "" when there is nothing to tell. `n` counts those who were asked: the next one tells the other thing, in other words.
static func spoken(w: Dictionary, n: int) -> String:
	var all := told(w)
	if all.is_empty():
		return ""
	var e: Dictionary = all[posmod(n, all.size())]
	return fill((doc()["spoken"] as Dictionary)[_what(e) + "_" + _where(e)], e, n / all.size())


# ------------------------------------------------------------------ a live world

## `from_sid` the town he is in, 0 for the one nearest `pos`; `pos` INF for the middle of that town. {} without a Chronicle.
static func of(lv: Node, from_sid := 0, pos := Vector2.INF) -> Dictionary:
	var s: Object = lv.get(&"session") if lv != null else null
	var ch: Object = s.get(&"chronicle") as Object if s != null and s.get(&"chronicle") is Object else null
	if ch == null or not ch.has_method(&"get_settlements") or not ch.has_method(&"get_realms"):
		return {}
	var hub := AwayTown.home_of(lv)
	var land := {"hub": hub, "half": 0.0, "places": [], "net": {}}
	var d := SettlementServices.design_of(lv)
	var node := ""
	if d != null:
		var tiers := {}
		for r: Dictionary in d.settlement_recs:
			tiers[String(r["hamlet_id"])] = String(r.get("tier", ""))
		land["half"] = float((d.plan.get("bounds", {}) as Dictionary).get("size_m", 0.0)) * 0.5
		for h: Dictionary in d.plan.get("hamlets", []):
			if int(h.get("settlement_id", 0)) != 0:
				(land["places"] as Array).append({"sid": int(h["settlement_id"]), "at": Vector2(h["pos"]), "radius": float(h.get("radius_m", 0.0)),
					"tier": tiers.get(String(h["id"]), String((TownCatalog.top().get("valley", {}) as Dictionary).get("tier", "")))})
		var vl := ValleyLife.of(lv)
		var rl := vl.provider("roadlife") as RoadLife if vl != null else null
		if rl != null:
			rl.roads(lv)
			land["net"] = rl.net()
	else:
		(land["places"] as Array).append({"sid": hub, "at": Vector2.ZERO, "radius": 0.0, "tier": String((TownCatalog.top().get("valley", {}) as Dictionary).get("tier", ""))})
	var from := {"sid": from_sid if from_sid != 0 else hub, "pos": pos, "inside": from_sid != 0}
	var near := INF
	for p: Dictionary in land["places"]:
		if from_sid == int(p["sid"]) and pos == Vector2.INF:
			from["pos"] = p["at"]
		elif from_sid == 0 and pos.distance_to(p["at"]) < near:
			near = pos.distance_to(p["at"])
			from["sid"] = int(p["sid"])
			from["inside"] = near <= float(p["radius"])
	if from["pos"] == Vector2.INF:
		from["pos"] = Vector2.ZERO
	var w := find(ch.call(&"get_settlements"), ch.call(&"get_realms"), land, from)
	w["net"] = land["net"]
	for e: Dictionary in told(w):
		e["name"] = String(s.call(&"settlement_name", int(e["sid"])))
		e["draws"] = draws_of(_kinds(lv, int(e["sid"]), hub) if bool(e["walked"]) else [], [] if bool(e["walked"]) else _types(ch, int(e["sid"])))
	return w


## The kinds of business TownLife keeps in a town of this country.
static func _kinds(lv: Node, sid: int, hub: int) -> Array:
	var vl := ValleyLife.of(lv)
	var tl := vl.provider("townlife") as TownLife if vl != null else null
	var key := TownLife.VALLEY_SID if sid == hub else "s%d" % sid
	for t: Dictionary in (tl.towns(lv) if tl != null else []):
		if String((t["town"] as Dictionary)["sid"]) == key:
			return (t["businesses"] as Array).map(func(b: Dictionary) -> String: return String(b["kind"]))
	return []


static func _types(ch: Object, sid: int) -> Array:
	return standing(JSON.parse_string(str(ch.call(&"get_site_plan_json", sid)))) if ch.has_method(&"get_site_plan_json") else []


## A traveller at `at` answers "which way": `said` with one sentence more, before its closing quote. `n` counts those he has asked.
static func way_line(said: String, lv: Node, at: Vector3, n: int) -> String:
	var more := spoken(of(lv, 0, Vector2(at.x, at.z)), n + absi(int((lv.get(&"session") as Object).get(&"world_seed"))))
	if more == "":
		return said
	return said.trim_suffix("\"") + " " + more + "\"" if said.ends_with("\"") else said + " " + more


## What a keeper of the town `sid` ("s<id>", or TownLife.VALLEY_SID) says of it: another thing the next day.
static func keeper_lines(lv: Node, sid: String) -> Array:
	var id := _id_of(lv, sid)
	var line := spoken(of(lv, id), TownLife.today(lv) + absi(hash(sid)) % 97) if id != 0 else ""
	return ["\"%s\"" % line] if line != "" else []


static func _id_of(lv: Node, sid: String) -> int:
	return int(sid.trim_prefix("s")) if sid.begins_with("s") else (AwayTown.home_of(lv) if sid == TownLife.VALLEY_SID else 0)


## What stands small on the country's fingerpost `post` (a RegionRoadside item) under the arm that leads there, "" for nothing.
static func post_line(lv: Node, post: Dictionary) -> String:
	var at: Vector2 = post["pos"]
	var w := of(lv, 0, at)
	var out := PackedStringArray()
	for e: Dictionary in told(w):
		var road := road_from(w["net"], String(post["node"]), e)
		var arm := {}
		var named := false
		for a: Dictionary in post["arms"]:
			if String(a["road"]) == road and road != "":
				arm = a
				named = named or String(a["place"]) == String(e["name"])
		if arm.is_empty() or bool(e["inside"]):
			continue
		e["arm"] = TownWorld.way_word(arm["dir"])
		var line := fill((doc()["post"] as Dictionary)[_what(e) + ("_named" if named else "")], e, absi(hash(String(post["node"]))) + absi(int((lv.get(&"session") as Object).get(&"world_seed"))) + out.size())
		if line != "":
			out.append(line)
	return " ".join(out)


## The rows of a notice board in the town `sid`: [{k, v}].
static func board_facts(lv: Node, sid: String) -> Array:
	var b: Dictionary = doc()["board"]
	var id := _id_of(lv, sid)
	var out: Array = []
	for e: Dictionary in (told(of(lv, id)) if id != 0 else []):
		var v := fill(b[_where(e)], e, 0)
		if v != "":
			out.append({"k": String(b[_what(e) + "_key"]).format({"realm": e["realm"]}), "v": v})
	return out
