extends SceneTree
## The country's hamlets and villages by the clock, from cock-crow to the evening (N's test_n_village_day asks the plan's own rules; this asks
## what a man finds who comes by): five to eighteen o'clock in every place of three near countries, on a plain day, a day of rest, in the rain,
## in plain and in hard weather, at a feast and in winter.
##   HH1  everybody has a place at every hour: a door, a bench, a field, never the bare middle of the map for want of one
##   HH2  every dwelling has its people but the one that is for sale, every house of work its hand
##   HH3  no field lies without a soul on a working day between nine and five, noon too; and in rain that is only rain somebody is in it
##   HH4  a day of rest shows: nobody in the fields or at a trade that rests, and the place together before noon
##   HH5  whoever keeps beasts is with them in the morning and in the evening
##   HH6  by day, in every hour from six to six, somebody of the place is about out of doors at some work of his, also where there is no field
##   HH7  on a working day somebody walks to the next place and back, for a reason he can say, and is missed at home and met there
##   HH9  where the place has a bench, the old sit on it before noon, two to a bench and nobody in another's lap (planted: "standing"); "no_place_kept": in a large village those who come later hold the places
##   HH10 a day laid out twice before anybody is looked at again: each of them still knows which of his places he is at
##   HH11 whom a matter has called is drawn at 90 m, however many stand nearer (planted: "crowded")
##   HH12 at a quarter's working thing stand so many as have something to do, and no three make one gesture (planted: "crowded_yard")
##   HH8  whoever comes into view while he walks stands where the clock has him, not somewhere behind (planted: "twice")
##   godot --headless --path game --script res://world/region/tests/test_hamlet_hours.gd [-- seeds=1,2,3] [table=1] [quarters=1 (hamlets as worldgen lays them by quarter, docs/cloud/QUARTERS.md)] [plant=still]
## Planted: VillageDay.planted "still" (the village's day without its beasts, its trade's hands, its rest and its walkers): HH3 to HH7 red.

const Cost := preload("res://world/region/tools/wide_cost.gd")
const DAYS := {
	"plain": {}, "rest": {"rest": true}, "market": {"market": true}, "feast": {"feast": true}, "winter": {"season": 3}, "rain": {}, "snow": {}, "storm": {}}
const SKY := {"rain": &"pour", "snow": &"wet",      # as WeWeatherLife.crowd_asks says them
	 "storm": &"hard"}
const FROM := 5
const UNTIL := 18

var passed := 0
var failed := 0
var sc: SettlementCrowd = null
var clock: ValleyClock = null


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null

	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0


func _ok(c: bool, what: String, bad: PackedStringArray = []) -> void:
	passed += int(c)
	failed += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if bad.is_empty() else " -- %d: %s" % [bad.size(), "; ".join(bad.slice(0, 10))]])


func _initialize() -> void:
	_run.call_deferred()


func _give(tw: SettlementCrowd.Town, day: String, d := 3) -> void:
	var st := {"absent": {}, "season": 1, "feast": false, "sorrow": false, "crises": [], "rest": false, "market": false, "walkers": sc.walkers_of(tw.idx, d)}
	st.merge(DAYS[day] as Dictionary, true)
	sc.day_of_town(tw.idx, st, VillageDay.context(tw.rec, tw.cast, sc.seed_val, sc.day_opts(tw)))
	sc.sky(SKY.get(day, &""), 0.0, true)


var yards_seen := 0


## How many stand at each working thing, and at what.
func _at_yards(rows: Array, when: String, bad: Dictionary) -> void:
	var there := {}
	for x: Dictionary in rows:
		if x["phase"] == "at" and x["kind"] == "yard":
			var spot: Dictionary = sc.agent(x["key"]).spots[x["entry"]]
			(there.get_or_add(String(spot["anchor"]), []) as Array).append(spot.get("does", &""))
	for yard: String in there:
		yards_seen += 1
		var does: Array = there[yard]
		if does.size() > SettlementCrowd.YARD_MOST or does.any(func(d: StringName) -> bool: return d != &"" and does.count(d) > 2):
			bad[12].append("%s: %d at %s: %s" % [when, does.size(), yard, does])


## The towns of today's country have no quarters yet: the same place with all its trades in one quarter round one working thing.
func _one_quarter(tw: SettlementCrowd.Town, who: String, bad: Dictionary) -> void:
	var was: Array = tw.rec["buildings"]
	tw.rec["buildings"] = was.map(func(b: Dictionary) -> Dictionary: return b.merged({"quarter": "q0"}, true))
	tw.rec["quarters"] = [{"id": "q0", "common": {"pos": (tw.rec["pos"] as Vector2) + Vector2(11.0, 0.0), "dir": Vector2(0.0, 1.0)}}]
	sc._wake(tw)
	for day: String in ["plain", "winter"]:
		_give(tw, day)
		for h in range(FROM, UNTIL + 1):
			clock.set_minute(h * 60.0 + 40.0)
			_at_yards(sc.roster_at(h * 60.0 + 40.0), "%s in one quarter, %s day %d:40" % [who, day, h], bad)
	sc._sleep(tw)
	tw.rec.erase("quarters")
	tw.rec["buildings"] = was


## kind -> how many, of those out of doors; "walk" for whoever is on his way.
func _count(rows: Array) -> Dictionary:
	var c := {}
	for x: Dictionary in rows:
		if x["phase"] != "indoors":
			var k := "walk" if x["phase"] == "walk" else String(x["kind"])
			c[k] = int(c.get(k, 0)) + 1
	return c


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	VillageDay.planted = String(args.get("plant", ""))
	SettlementCrowd.planted = String(args.get("plant", ""))
	if args.has("quarters"):
		Quarter.tool_on = true
		SettlementPlanner.tool_tiers = [0, 0, 0, 0]
	var bad := {}
	for k in range(1, 13):
		bad[k] = PackedStringArray()
	var places := 0
	for sv: int in Array(String(args.get("seeds", "1,2,3")).split(",")).map(func(x: String) -> int: return int(x)):
		var dz: RegionDesign = (Cost.lay("old_empire", sv, RegionSwitch.GROUNDED if args.has("quarters") else 0) as Dictionary)["design"]
		var w := FakeWorld.new()
		var rg := FakeRegion.new()
		rg.design = dz
		w.region = rg
		root.add_child(w)
		clock = ValleyClock.new()
		sc = SettlementCrowd.new()
		root.add_child(sc)
		sc.setup(w, clock, dz, {"visuals": false, "world_seed": sv})
		for tw: SettlementCrowd.Town in sc.towns:
			if not VillageDay.has_day(tw.rec):
				continue
			places += 1
			sc._wake(tw)
			_place(tw, "s%d %s" % [sv, tw.rec["name"]], sv, bad, args.has("table"))
			sc._sleep(tw)
			_one_quarter(tw, "s%d %s" % [sv, tw.rec["name"]], bad)
		sc.free()
		w.free()
	_ok(places >= 1, "%d places looked at" % places)
	_ok(bad[1].is_empty(), "HH1 everybody has a place at every hour", bad[1])
	_ok(bad[2].is_empty(), "HH2 no house without its people", bad[2])
	_ok(bad[3].is_empty(), "HH3 no field without a soul by day, nor in plain rain", bad[3])
	_ok(bad[4].is_empty(), "HH4 a day of rest shows", bad[4])
	_ok(bad[5].is_empty(), "HH5 the beasts are seen to, morning and evening", bad[5])
	_ok(bad[6].is_empty(), "HH6 somebody at work out of doors in every hour of the day", bad[6])
	_ok(bad[7].is_empty(), "HH7 somebody walks to the next place and back, for a reason", bad[7])
	_ok(bad[8].is_empty(), "HH8 whoever comes into view on his way is where the clock has him", bad[8])
	_ok(bad[9].is_empty(), "HH9 a bench has people on it before noon", bad[9])
	_ok(bad[10].is_empty(), "HH10 a day laid out twice in a row leaves everybody at a place of his", bad[10])
	_ok(bad[11].is_empty(), "HH11 whom a matter has called is among the drawn", bad[11])
	_ok(bad[12].is_empty() and yards_seen > 0, "HH12 so many work at a quarter's thing as have something to do, and not in one gesture (%d looks)" % yards_seen, bad[12])
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _place(tw: SettlementCrowd.Town, who: String, sv: int, bad: Dictionary, table: bool) -> void:
	var folk: Array = tw.cast["residents"]
	var own := folk.filter(func(r: Dictionary) -> bool: return not r.has("visitor"))
	# (gulls, cats and sparrows see to themselves)
	var herds := SettlementAnimals.plan(tw.rec, sv).filter(func(f: Dictionary) -> bool: return String(f["species"]) in (VillageDay._r("beasts")["species"] as Array))
	var fields: Array = tw.rec.get("fields", [])
	print("PLACE %s: a %s by its %s, %d houses, %d people, %d fields, inn %s, beasts %s, on the green %s" % [who, tw.rec.get("tier", "?"), tw.rec["trade"], (tw.rec["buildings"] as Array).size(), own.size(), fields.size(),
		"yes" if String(tw.rec.get("inn", "")) != "" else "no", str(herds.map(func(f: Dictionary) -> String: return "%d %s" % [f["n"], f["species"]])), str((tw.rec["centre_pieces"] as Array).map(func(p: Dictionary) -> String: return String(p["type"])))])
	# ---- the houses
	var vacant: Array = tw.cast.get("vacant", [])
	for b: Dictionary in tw.rec["buildings"]:
		var role := String(b.get("role", ""))
		var id := String(b["id"])
		if role == "home" and not vacant.has(id) and not own.any(func(r: Dictionary) -> bool: return String(r["home"]) == id):
			bad[2].append("%s: nobody lives in %s" % [who, b["type"]])
		if role in ["work", "inn"] and not own.any(func(r: Dictionary) -> bool: return String(r["work"]) == id):
			bad[2].append("%s: nobody works in the %s" % [who, b["type"]])
	for day: String in DAYS:
		_give(tw, day)
		var line := PackedStringArray()
		for h in range(FROM, UNTIL + 1):
			clock.set_minute(h * 60.0 + 40.0)
			var rows := sc.roster_at(h * 60.0 + 40.0)
			var c := _count(rows)
			line.append("%d %s" % [h, str(c).replace("\"", "").replace(" ", "") if not c.is_empty() else "-"])
			for x: Dictionary in rows:
				if x["phase"] == "at" and String((sc.agent(x["key"]).spots[x["entry"]] as Dictionary)["anchor"]) == "centre" and not x["kind"] in ["mourn", "rite"]:
					bad[1].append("%s, %s day %d:40: %s (%s) stands on the bare middle" % [who, day, h, x["name"], x["kind"]])
			var land := rows.filter(func(x: Dictionary) -> bool: return x["phase"] == "at" and x["kind"] in ["field", "meal"]).size()
			if day in ["plain", "market", "rain", "snow"] and h >= 9 and h < 17 and not fields.is_empty() and land == 0:
				bad[3].append("%s, %s day %d:40" % [who, day, h])
			if day == "rest" and h >= 7 and h < 17 and land > 0:
				bad[4].append("%s: %d in the fields at %d:40" % [who, land, h])
			if day == "rest" and h >= 7 and h < 17:
				for x: Dictionary in rows:
					if x["phase"] == "at" and x["kind"] == "work" and (tw.ctx["rests"] as Dictionary).has(String((sc.agent(x["key"]).spots[x["entry"]] as Dictionary)["anchor"]).trim_prefix("b:")):
						bad[4].append("%s: %s is at his trade at %d:40" % [who, x["name"], h])
			_at_yards(rows, "%s, %s day %d:40" % [who, day, h], bad)
			if day in ["plain", "winter"] and not herds.is_empty() and h == 7:
				var early := _near_beasts(tw, herds, [6 * 60 + 20, 6 * 60 + 50, 7 * 60 + 20, 7 * 60 + 50, 8 * 60 + 40])
				var late := _near_beasts(tw, herds, [16 * 60 + 50, 17 * 60 + 20, 17 * 60 + 50, 18 * 60 + 25, 18 * 60 + 50])
				if early == 0 or late == 0:
					bad[5].append("%s, %s day: %d with them in the morning, %d in the evening" % [who, day, early, late])
			if day in ["plain", "market"] and h >= 6 and h < 18:
				var busy := rows.filter(func(x: Dictionary) -> bool: return x["phase"] != "indoors" and (x["phase"] == "walk" or not x["kind"] in ["centre", "home"] or _at_well(x))).size()
				if busy == 0 and not (own.size() < 10 and h == 12):      # (so few people all eat at noon)
					bad[6].append("%s, %s day %d:40" % [who, day, h])
		if table:
			print("  %-7s %s" % [day, " | ".join(line)])
	# ---- a day of rest: together before noon
	_give(tw, "rest")
	clock.set_minute(11 * 60.0 + 30.0)
	var gathered := sc.roster_at(11 * 60.0 + 30.0).filter(func(x: Dictionary) -> bool: return x["phase"] == "at" and x["kind"] in ["centre", "rite", "core", "part"]).size()      # (an outlying hamlet's: in its village, or at a post that knows no rest)
	if gathered * 3 < own.size():
		bad[4].append("%s: %d of %d together at half past eleven" % [who, gathered, own.size()])
	# ---- a feast's green, and one called to stand at its far side
	var most := (tw.rec["buildings"] as Array).duplicate()
	var c0: Vector2 = tw.rec["pos"]
	most.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return (p["door"] as Vector2).distance_to(c0) > (q["door"] as Vector2).distance_to(c0))
	var free := own.filter(func(r: Dictionary) -> bool: return String(r["work"]) == "" and String(r["age_band"]) == "adult")
	var one: Dictionary = free[0] if not free.is_empty() else own[0]
	_give(tw, "feast")
	sc.call_out(int(tw.rec["settlement_id"]), {String(one["id"]): [[0, 24, "queue", String(most[0]["id"])]]})
	clock.set_minute(16 * 60.0 + 30.0)
	sc.roster_at(16 * 60.0 + 30.0)
	sc._rebuild_all([])
	for _i in 60:
		clock.set_minute(16 * 60.0 + 30.0)
		sc.tick(0.001, [Vector3(c0.x, 0.0, c0.y)])
	var him := sc.agent(String(one["id"]))
	if him != null and him.dist < 110.0 and not him.drawn:
		bad[11].append("%s: %s, %.0f m off, is not drawn, %d are" % [who, him.name, him.dist, sc.drawn_agents().size()])
	sc.call_out(int(tw.rec["settlement_id"]), {})
	# ---- a short day after a long one, for somebody at the last of his places
	_give(tw, "plain")
	clock.set_minute(17 * 60.0 + 40.0)
	sc.roster_at(17 * 60.0 + 40.0)
	for a0: SettlementCrowd.Agent in tw.agents:
		a0.entry = a0.spots.size() - 1
	_give(tw, "storm")
	for a0: SettlementCrowd.Agent in tw.agents:
		sc._lay_day(a0, 3 * 60.0, false)
		if a0.entry >= a0.spots.size() or a0.entry != a0.hours[3]:
			bad[10].append("%s: %s at %d of %d" % [who, a0.name, a0.entry, a0.spots.size()])
	# ---- the benches
	var benches: Array = (tw.rec["centre_pieces"] as Array).filter(func(p: Dictionary) -> bool: return String(p["type"]) == SettlementCrowd.BENCH)
	if not benches.is_empty():
		_give(tw, "plain")
		clock.set_minute(11 * 60.0 + 45.0)
		sc.roster_at(11 * 60.0 + 45.0)
		var on: Array = tw.agents.filter(func(x: SettlementCrowd.Agent) -> bool: return SettlementCrowd.sits(x))
		var near := INF
		for i in on.size():
			for j in i:
				near = minf(near, (on[i] as SettlementCrowd.Agent).pos2.distance_to((on[j] as SettlementCrowd.Agent).pos2))
		var old := own.filter(func(r: Dictionary) -> bool: return String(r["age_band"]) == "elder" and String(r["work"]) == "" and String(r["role"]) != "innkeep").size()
		if table:
			print("  benches %d, %d sit on them, %d old people" % [benches.size(), on.size(), old])
		if (on.is_empty() and old > 1) or on.size() > benches.size() * 2 or near < 0.8:
			for x: SettlementCrowd.Agent in tw.agents:
				if x.age == "elder" and (tw.ctx["sits"] as Array).has(x.key):
					print("  OLD %s %s, %s to %s, from %s" % [x.name, x.phase, x.place_kind, str(x.spots[x.entry]), str(x.pos2)])
			bad[9].append("%s: %d benches, %d sit, nearest %.2f m, %d old people" % [who, benches.size(), on.size(), near, old])
	# ---- into view, at an hour when many are on their way
	_give(tw, "plain")
	for m: float in [6 * 60.0 + 20.0, 12 * 60.0 + 20.0, 17 * 60.0 + 25.0]:
		clock.set_minute(m)
		var due := {}
		for x: Dictionary in sc.roster_at(m):
			if x["phase"] == "walk":
				due[x["key"]] = x["pos"]
		sc._rebuild_all([])
		var c: Vector2 = tw.rec["pos"]
		for _i in 40:
			clock.set_minute(m)
			sc.tick(0.001, [Vector3(c.x, 0.0, c.y)])
		for id: String in due:
			var a := sc.agent(id)
			if a != null and a.drawn and a.pos2.distance_to(due[id]) > 2.0:
				bad[8].append("%s: %s is %.0f m from where he is due at %d:%02d" % [who, a.name, a.pos2.distance_to(due[id]), int(m) / 60, int(m) % 60])
	for o: SettlementCrowd.Town in sc.towns:      # (the neighbours woke too, for their walkers near by)
		if o != tw:
			sc._sleep(o)
	# ---- the way between, on three days running
	for d in (range(3, 6) if not tw.rec.has("of") else []):      # (an outlying hamlet's people have their village: test_n_quarter_hours QH8)
		_give(tw, "plain", d)
		_ways(tw, who, d, bad, table)


func _ways(tw: SettlementCrowd.Town, who: String, d: int, bad: Dictionary, table: bool) -> void:
	var out: Dictionary = tw.day.get("walkers", {})
	if out.is_empty():
		bad[7].append("%s, day %d: nobody goes anywhere%s" % [who, d, "" if sc.errands_of(tw.idx).is_empty() else ", though he could"])
	for id: String in out:
		var e: Dictionary = out[id]
		var a := sc.agent(id)
		if table:
			print("  day %d   %s to %s, %.0f m, %s: off at %d, bed %d, back at %d, home by %d; %s %s at %s" % [d, a.name, _name(int(e["to"])), e["len"], e["leg"], e["leave"], e["bed_h"], e["back"], e["until"], e["why"], e["thing"], str(e["place"])])
		var to: Vector2 = sc.towns[int(e["to"])].rec["pos"] if int(e["to"]) >= 0 else Vector2.ZERO
		var on_way := 0
		var there := false
		var off := PackedStringArray()
		var last := Vector2.INF
		for n in range(0, 24 * 60, 5):      # a day begins at three (CityDay turn_h)
			var m := (n + 180) % 1440
			clock.set_minute(m)
			sc.roster_at(m)
			if last.is_finite() and a.pos2.distance_to(last) > 5.0 * sc._walk_mpm() * 1.05 + 1.0:
				off.append("leaps %.0f m at %d:%02d" % [a.pos2.distance_to(last), m / 60, m % 60])
			last = a.pos2
			on_way += int(a.phase == &"walk" and a.pos2.distance_to(tw.rec["pos"]) > 120.0 and a.pos2.distance_to(to) > 120.0)
			there = there or (a.phase != &"walk" and a.place_kind in ["abroad", "lodging"] and a.pos2.distance_to(to) < 110.0)
			var s := NeighbourWalk.at(e, m, sc._walk_mpm())
			if a.phase == &"walk" and a.pos2.distance_to(tw.rec["pos"]) > 120.0 and (s < 0.0 or NeighbourWalk.point(e, s).distance_to(a.pos2) > 120.0) and a.pos2.distance_to(to) > 60.0:
				off.append("is not where the crowd looks for him at %d:%02d" % [m / 60, m % 60])
		var ends := a.phase == &"indoors" and a.place_kind == ("lodging" if e["leg"] == "out" else "home")
		if not there or on_way == 0 or not off.is_empty() or not ends or String(e.get("why", "")) == "":
			bad[7].append("%s, day %d: %s to %s: %d looks on the road, there %s, at three %s %s; %s" % [who, d, a.name, _name(int(e["to"])), on_way, there, a.phase, a.place_kind, "; ".join(off.slice(0, 3))])


func _at_well(x: Dictionary) -> bool:
	return String((sc.agent(x["key"]).spots[x["entry"]] as Dictionary)["anchor"]).begins_with("piece:") and x["phase"] == "at" and _age(x) in ["adult", "youth"]


func _age(x: Dictionary) -> String:
	return sc.agent(x["key"]).age


func _near_beasts(_tw: SettlementCrowd.Town, herds: Array, at: Array) -> int:
	var n := 0
	for m: int in at:
		clock.set_minute(m)
		n = maxi(n, sc.roster_at(m).filter(func(x: Dictionary) -> bool:
			return x["phase"] == "at" and herds.any(func(f: Dictionary) -> bool: return (f["at"] as Vector2).distance_to(x["pos"]) < float(f["radius_m"]) + 1.6) and x["kind"] == "beasts").size())
	return n


func _name(to: int) -> String:
	return sc.towns[to].rec["name"] if to >= 0 else "the home town"
