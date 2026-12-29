extends SceneTree
## Cloud U: the seat of the realm and the nearest city (SeatWays; docs/cloud/u/SEAT.md), without a scene.
##   SW1  a seat in this country: its name, realm, ruler, the way and how far from where he is
##   SW2  the nearest city: one he can walk to before one that has no ground here, and only where the ground is a city too
##   SW3  no word of a seat for a town nobody holds, a fallen realm, a seat another realm took or a dead one; none of a city where there is none
##   SW4  beyond the country: the way by its bearing, the gate on that side, and the road out of a crossroads toward it
##   SW5  in the place itself it is the one he stands in
##   SW6  what draws one there is told only of what stands there
##   SW7  every line of the words can be filled, none has a dash or an open brace, and those asked in turn say it differently
##   SW8  ten worlds of the real Chronicle: what is told is the Chronicle's own, worked out here a second way
##   SW9  the same worlds without a realm and without a city: nothing is said
## Each with a planted fault (SeatWays.planted_*) that must be caught.
## Run: godot --headless --path game --script res://tests/roadlife/test_seat_ways.gd

const PRESETS := ["old_empire", "dark_age", "free_cities", "frontier_colonies", "shattered_provinces"]

var checks := 0
var fails := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## Home in the middle with a crossroads east of it, a town north, a village south, gates east and west.
static func _net(sids: Array) -> Dictionary:
	var at := {"hub": Vector2.ZERO, "junction_1": Vector2(600, 0), "hamlet_1": Vector2(600, -900), "hamlet_2": Vector2(600, 900), "edge_1": Vector2(1500, 0), "edge_2": Vector2(-1500, 0)}
	var roads := {}
	var rows: Array = []
	for e: Array in [["r1", "hub", "junction_1"], ["r2", "junction_1", "hamlet_1"], ["r3", "hamlet_2", "junction_1"], ["r4", "junction_1", "edge_1"], ["r5", "hub", "edge_2"]]:
		var a: Vector2 = at[e[1]]
		var b: Vector2 = at[e[2]]
		roads[e[0]] = {"pts": PackedVector2Array([a, b]), "len": a.distance_to(b)}
		rows.append({"id": e[0], "from": e[1], "to": e[2]})
	return RoadRoutes.graph(roads, {"nodes": at.keys().map(func(n: String) -> Dictionary: return {"id": n}), "roads": rows,
		"hamlets": range(3).map(func(i: int) -> Dictionary: return {"settlement_id": sids[i], "node": ["hub", "hamlet_1", "hamlet_2"][i]})})


static func _land(sids: Array, tiers: Array) -> Dictionary:
	var at := [Vector2.ZERO, Vector2(600, -900), Vector2(600, 900)]
	return {"hub": sids[0], "half": 1500.0, "net": _net(sids), "places": range(3).map(func(i: int) -> Dictionary: return {"sid": sids[i], "at": at[i], "tier": tiers[i]})}


static func _row(id: int, name: String, x: int, z: int, tier: int, owner: int, pop := 400) -> Dictionary:
	return {"id": id, "name": name, "x": x, "z": z, "tier": tier, "owner": owner, "population": pop}


static func _rows() -> Array:
	return [_row(1, "Home", 0, 0, 1, 7), _row(2, "Northam", 0, -30000, 3, 7), _row(3, "Southby", 0, 30000, 1, 7), _row(4, "Eastwick", 90000, 4000, 3, 8), _row(5, "Westport", -200000, 0, 4, 7)]


static func _realm(id: int, cap: int, alive := true, held := 3) -> Dictionary:
	return {"id": id, "name": "Realm %d" % id, "capital": cap, "leader": 70 + id, "leader_name": "Ruler %d" % id, "alive": alive, "settlements": held}


static func _at(sid: int, pos := Vector2.ZERO, inside := true) -> Dictionary:
	return {"sid": sid, "pos": pos, "inside": inside}


func _run() -> void:
	_pure()
	_lines()
	_worlds()
	print("RESULT seat_ways %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _pure() -> void:
	var land := _land([1, 2, 3], ["village", "city", "village"])
	var rows := _rows()
	var w := SeatWays.find(rows, [_realm(7, 2), _realm(8, 4)], land, _at(3, Vector2(600, 400), false))
	var s: Dictionary = w["seat"]
	var sw1 := func(e: Dictionary) -> bool: return e.get("name") == "Northam" and e["realm"] == "Realm 7" and e["ruler"] == "Ruler 7" and e["walked"] and e["way"] == "north" and is_equal_approx(e["dist_m"], 1300.0)
	_gate("SW1", sw1.call(s) and s["city"] and w["city"] == s and SeatWays.told(w).size() == 1, "the seat, which is the city too, is one place told once", str(s))
	SeatWays.planted_turned = true
	_gate("SW1p", not sw1.call(SeatWays.find(rows, [_realm(7, 2)], land, _at(3, Vector2(600, 400), false))["seat"]), "planted: the way turned about is caught")
	SeatWays.planted_turned = false

	var c1: Dictionary = SeatWays.find(rows, [], land, _at(1))["city"]
	var c2: Dictionary = SeatWays.find(rows, [], _land([1, 2, 3], ["village", "town", "village"]), _at(1))["city"]
	_gate("SW2", c1.get("name") == "Northam" and c2.get("name") == "Eastwick" and not c2["walked"], "a city on the ground first; where the ground is no city, the nearest beyond", "%s, %s" % [c1.get("name"), c2.get("name")])
	SeatWays.planted_town_city = true
	_gate("SW2p", SeatWays.find(rows, [], _land([1, 2, 3], ["village", "town", "village"]), _at(1))["city"].get("name") != "Eastwick", "planted: a market town that passes for a city is caught")
	SeatWays.planted_town_city = false

	var none := func() -> Array:
		var nobody := _rows()
		nobody[0]["owner"] = 0
		var dead := _rows()
		dead[1]["population"] = 0
		var told: Array = []
		for c: Array in [["nobody's town", nobody, [_realm(7, 2)]], ["a fallen realm", _rows(), [_realm(7, 2, false)]], ["a realm without land", _rows(), [_realm(7, 2, true, 0)]],
				["a seat another took", _rows(), [_realm(7, 4)]], ["a dead seat", dead, [_realm(7, 2)]], ["no seat", _rows(), [_realm(7, 0)]]]:
			if not SeatWays.find(c[1], c[2], land, _at(1))["seat"].is_empty():
				told.append(c[0])
		var small := _rows().map(func(r: Dictionary) -> Dictionary: return r.merged({"tier": mini(int(r["tier"]), 2)}, true))
		if not SeatWays.find(small, [], land, _at(1))["city"].is_empty():
			told.append("no city")
		return told
	_gate("SW3", none.call().is_empty(), "no seat and no city: nobody says there is one", str(none.call()))
	SeatWays.planted_fallen_seat = true
	SeatWays.planted_guess = true
	_gate("SW3p", none.call().has("a fallen realm") and none.call().has("a seat another took") and none.call().has("no city"), "planted: a fallen seat and a guessed city are caught", str(none.call()))
	SeatWays.planted_fallen_seat = false
	SeatWays.planted_guess = false

	var far: Dictionary = SeatWays.find(rows, [_realm(7, 4)].map(func(r: Dictionary) -> Dictionary: return r.merged({"id": 8}, true)), land, _at(1))["seat"]
	_gate("SW4a", far.is_empty(), "the seat of a realm that does not hold the town is not told there")
	for r: Dictionary in rows:
		r["owner"] = 7
	var e: Dictionary = SeatWays.find(rows, [_realm(7, 4)], land, _at(2, Vector2(600, -900)))["seat"]
	var road := SeatWays.road_from(land["net"], "junction_1", e)
	var sw4 := func(x: Dictionary) -> bool: return x["name"] == "Eastwick" and not x["walked"] and x["gate"] == "edge_1" and x["gate_way"] == "east" and String(x["way"]).ends_with("east")
	_gate("SW4", sw4.call(e) and road == "r4", "a seat beyond: out by the east gate, and the crossroads' east road goes there", "%s by %s" % [str(e), road])
	var no_gate := land.duplicate(true)
	(no_gate["net"]["gates"] as Array).erase("edge_1")
	var shut: Dictionary = SeatWays.find(rows, [_realm(7, 4)], no_gate, _at(2, Vector2(600, -900)))["seat"]
	_gate("SW4p", not sw4.call(shut) and SeatWays.road_from(land["net"], "junction_1", shut) == "", "planted: with that gate gone no road is said to lead there", str(shut.get("gate")))

	var here: Dictionary = SeatWays.find(rows, [_realm(7, 1)], land, _at(1))["seat"]
	var out: Dictionary = SeatWays.find(rows, [_realm(7, 1)], land, _at(1, Vector2(300, 0), false))["seat"]
	_gate("SW5", here["inside"] and String(SeatWays.spoken({"seat": here}, 1)).contains("sits here") and not out["inside"] and out["way"] == "west", "in the seat he is told that he stands in it; on the road before it, the way", str(out.get("way")))

	var plan := {"year": 100, "structures": [{"type": "courthouse", "since": 20, "fate": []}, {"type": "market_hall", "since": 20, "fate": [{"year": 60, "change": "burned"}]},
		{"type": "covered_bazaar", "since": 20, "fate": [{"year": 60, "change": "burned"}, {"year": 61, "change": "rebuilt"}]}, {"type": "exchange", "since": 140, "fate": []}]}
	var draws := func() -> bool: return SeatWays.draws_of([], SeatWays.standing(plan)) == ["law", "market"] and SeatWays.draws_of(["inn", "bank"], []) == ["bank"] and SeatWays.draws_of(["inn"], []).is_empty() \
		and SeatWays.draws_of([], SeatWays.standing({"year": 100, "structures": [plan["structures"][1]]})).is_empty()
	_gate("SW6", draws.call(), "only what stands there is told of")
	SeatWays.planted_big_promise = true
	_gate("SW6p", not draws.call(), "planted: a bank promised everywhere is caught")
	SeatWays.planted_big_promise = false


## What is wrong with the words, filled with a full answer.
static func _faults(doc: Dictionary) -> Array:
	var full := {"sid": 1, "name": "Northam", "realm": "The Realm", "ruler": "Ada", "walked": true, "inside": false, "way": "north", "dist_m": 900.0, "gate": "g", "gate_way": "east", "seat": true, "city": true,
		"draws": ["law", "bank", "market"], "arm": "west"}
	var bad: Array = []
	for g: String in ["spoken", "post", "board"]:
		for k: String in doc[g]:
			var lines: Array = doc[g][k] if doc[g][k] is Array else [doc[g][k]]
			if lines.size() < 2 and g != "board":
				bad.append("%s.%s has one line only" % [g, k])
			for l: String in lines:
				var t := SeatWays.fill([l], full, 0)
				if t == "" or t.contains("{") or t.contains("—") or t.contains("–") or t.contains(" - ") or t.contains("  "):
					bad.append("%s.%s: %s" % [g, k, l])
				if (k.begins_with("seat") or k.begins_with("both")) and not k.ends_with("_key") and not (l.contains("{realm}") or l.contains("{ruler}")):
					bad.append("%s.%s names no realm: %s" % [g, k, l])
	return bad


func _lines() -> void:
	var d := SeatWays.doc()
	_gate("SW7", _faults(d).is_empty(), "every line can be filled", str(_faults(d)))
	var worse := d.duplicate(true)
	(worse["spoken"]["city_walk"] as Array).append("A city {wayy} \u2014 there")
	_gate("SW7p", _faults(worse).size() == 1, "planted: a line nobody can fill is caught", str(_faults(worse)))
	var land := _land([1, 2, 3], ["village", "city", "village"])
	var w := SeatWays.find(_rows(), [_realm(7, 3)], land, _at(1))
	var in_turn := func() -> bool:
		var before := ""
		for n in 12:
			var t := SeatWays.spoken(w, n)
			if t == "" or t == before or t.contains("{") or not t.contains("Southby" if n % 2 == 0 else "Northam"):
				return false
			before = t
		return true
	_gate("SW7a", in_turn.call(), "asked in turn they tell now of the seat, now of the city, never twice the same", SeatWays.spoken(w, 0) + " | " + SeatWays.spoken(w, 1))
	SeatWays.planted_silent = true
	_gate("SW7b", not in_turn.call(), "planted: people who say nothing are caught")
	SeatWays.planted_silent = false


## The truth of a world for its home town, worked out from the Chronicle's rows alone: [seat's id or 0, ids of the cities].
static func _truth(rows: Array, realms: Array, home: int) -> Array:
	var seat := 0
	var cities: Array = []
	for r: Dictionary in rows:
		if int(r["tier"]) >= 3 and int(r["population"]) > 0:
			cities.append(int(r["id"]))
		if int(r["id"]) == home:
			for l: Dictionary in realms:
				if int(r["owner"]) != 0 and int(l["id"]) == int(r["owner"]) and bool(l["alive"]):
					for c: Dictionary in rows:
						if int(c["id"]) == int(l["capital"]) and int(c["owner"]) == int(l["id"]) and int(c["population"]) > 0:
							seat = int(c["id"])
	return [seat, cities]


func _wrong(rows: Array, realms: Array, land: Dictionary, home: int) -> String:
	var t := _truth(rows, realms, home)
	var w := SeatWays.find(rows, realms, land, _at(home))
	var said := " ".join(range(8).map(func(n: int) -> String: return SeatWays.spoken(w, n)))
	if int((w["seat"] as Dictionary).get("sid", 0)) != int(t[0]):
		return "seat %s, the Chronicle has %d" % [str(w["seat"]), t[0]]
	var city := int((w["city"] as Dictionary).get("sid", 0))
	if (city == 0) != (t[1] as Array).is_empty() or (city != 0 and not (t[1] as Array).has(city)):
		return "city %d of %s" % [city, str(t[1])]
	if t[0] == 0 and (said.contains("seat") or said.contains("sits")) or (t[1] as Array).is_empty() and said.contains("city"):
		return "says: " + said
	for e: Dictionary in SeatWays.told(w):
		if not said.contains(String(e["name"])):
			return "nobody names %s" % e["name"]
		if not e["inside"] and not e["walked"]:
			for r: Dictionary in rows:
				for h: Dictionary in rows:
					if int(r["id"]) == int(e["sid"]) and int(h["id"]) == home and e["way"] != TownWorld.way_word(Vector2(float(r["x"]) - float(h["x"]), float(r["z"]) - float(h["z"]))):
						return "%s does not lie %s" % [e["name"], e["way"]]
	return "" if said.strip_edges() != "" or (t[0] == 0 and (t[1] as Array).is_empty()) else "silence"


func _worlds() -> void:
	var bad: Array = []
	var bare: Array = []
	var caught := 0
	var no_seat := 0
	var no_city := 0
	var turned := 0
	for sd in range(1, 11):
		var ch: Object = ClassDB.instantiate(&"Chronicle")
		var preset: String = PRESETS[(sd - 1) % PRESETS.size()]
		ch.call(&"create", DataRoot.preset_path(preset), sd, DataRoot.schema_path())
		ch.call(&"run_years", 2)
		var rows: Array = ch.call(&"get_settlements")
		var realms: Array = ch.call(&"get_realms")
		var home := int(rows[0]["id"])
		var at := SeatWays._vox(rows[0])
		var by_far := rows.duplicate()
		by_far.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return SeatWays._vox(a).distance_to(at) < SeatWays._vox(b).distance_to(at))
		var near: Array = by_far.slice(0, 3)
		var land := _land(near.map(func(r: Dictionary) -> int: return int(r["id"])), near.map(func(r: Dictionary) -> String: return SettlementTown.TIER_BY_INDEX[int(r["tier"])]))
		var wrong := _wrong(rows, realms, land, home)
		var t := _truth(rows, realms, home)
		no_seat += int(t[0] == 0)
		no_city += int((t[1] as Array).is_empty())
		if wrong != "":
			bad.append("%s %d: %s" % [preset, sd, wrong])
		var w := SeatWays.find(rows, realms, land, _at(home))
		for e: Dictionary in SeatWays.told(w):
			e["draws"] = SeatWays.draws_of([], SeatWays._types(ch, int(e["sid"])))
		print("  %s, seed %d: %s | %s" % [preset, sd, SeatWays.spoken(w, sd), SeatWays.spoken(w, sd + 1)])
		SeatWays.planted_turned = true
		turned += int(_wrong(rows, realms, land, home) != "")
		SeatWays.planted_turned = false
		# The same world once its realms have fallen and its cities have shrunk: nothing is left to tell.
		var fallen := realms.map(func(r: Dictionary) -> Dictionary: return r.merged({"alive": false}, true))
		var small := rows.map(func(r: Dictionary) -> Dictionary: return r.merged({"tier": mini(int(r["tier"]), 2)}, true))
		var quiet := func() -> bool: return SeatWays.told(SeatWays.find(small, fallen, land, _at(home))).is_empty() and SeatWays.spoken(SeatWays.find(small, fallen, land, _at(home)), sd) == ""
		if not quiet.call():
			bare.append("%s %d" % [preset, sd])
		SeatWays.planted_guess = true
		caught += int(not quiet.call())
		SeatWays.planted_guess = false
		if not ch is RefCounted:
			ch.free()
	print("  of 10 worlds, %d whose home town has no seat, %d without a city" % [no_seat, no_city])
	_gate("SW8", bad.is_empty(), "ten worlds: what is told is the Chronicle's", str(bad))
	_gate("SW8p", turned > 0, "planted: the ways turned about are caught in these worlds", "%d of 10" % turned)
	_gate("SW9", bare.is_empty(), "ten worlds without a realm or a city: nobody says there is one", str(bare))
	_gate("SW9p", caught == 10, "planted: a guess where there is none is caught", "%d of 10" % caught)
