extends SceneTree
## Lane N, the city by the hour (docs/cloud/n/CITY_LIFE.md), on the city a new journey's wide country lays, without a window:
## CityDay over the crowd's own people and the houses as their cards have them.
##   CD1 TRADES   at every hour a house of business has somebody of its own there while its card says open, and nobody when shut
##   CD10 OPENS   at the very minute a door opens somebody is behind it, wherever in the town he lives
##   CD2 NIGHT    between two and four only the watch is out of doors (and who goes to a house about to open), all of it, and it goes round the gates and the square
##   CD11 HANDS   at ten in the morning whoever works before his house has his trade's tool and motion, the first hand at the bench, counter or
##                anvil that stands there (TownFronts), none in it nor in another. Planted: "idle"
##   CD12 LIGHT   one of each two of the night's watch carries the lantern, the other the spear
##   CD13 PLAY    a town's children play beside their places, as those of the home valley do: in no house, in no thing, no jump. Planted: "still_child"
##   CD3 MARKET   a market day fills the square; true people of the nearest villages come in by the gate, and are missed at home
##   CD4 HARD     a dearth: a line before one baker's door; a siege: the gates manned by day; a curfew: the streets empty but the watch;
##                news: a crier on the square and people round him
##   CD5 FEAST    half the town and more on the square at five in the afternoon; none in a hungry year
##   CD6 SAME     the same day twice is the same to the bit, and another crowd has it too
##   CD7 WALK     when the day turns under one who is out, he walks from where he stands: no step longer than a stride allows
##   CD9 RUINS    some homes burnt and in ruins after a load: their people live next door, and nobody else has another house, name, trade or
##                hour. Planted: SettlementPeople.planted "by_role" (test_n_city_e2e CE6 found it)
##   CD8 COST     the crowd's tick on a market day is no dearer than with the plain day by more than 0.3 ms. (Not the tenth CITY_LIFE.md
##                first named: as many are drawn, but on a full square more of them walk and each has more neighbours to step round,
##                measured 19 walkers of 26 for 15. That is the crowd asked for, and the caps bound it.)
## Planted: CityDay.planted "seven_to_six", "sleepy", "no_market", "blind": CD1, CD2, CD3, CD4 are found red by them; "alone": CD1 and CD10.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_city_day.gd [-- preset=old_empire seed=1]

const Cost := preload("res://world/region/tools/wide_cost.gd")

var passed := 0
var failed := 0
var sc: SettlementCrowd = null
var tw: SettlementCrowd.Town = null
var shops := {}
var town := {}
var seed_v := 1
var unkept: Array = []


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null
	var players: Array = []
	var culture_id := &"hearthfolk"

	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0


class Director extends RefCounted:
	var settlements: SettlementCrowd = null


class Host extends Node:
	var ai_director: Object = null


func _ok(c: bool, what: String, detail := "") -> void:
	passed += 1 if c else 0
	failed += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


## The town's day as TownCity.state lays it, `day` counted from the start.
func st_on(day: int, crises: Array = [], more := {}) -> Dictionary:
	var rh := TownRhythm.day_of(seed_v, town, day, 12.0, crises)
	return {"market": rh["market_day"], "rest": rh["rest_day"], "feast": String(rh["feast"]) != "", "curfew_from": rh["curfew_from"],
		"curfew_until": 6, "crises": crises, "rhythm": {"hours": rh["hours"]}}.merged(more, true)


func give(st: Dictionary) -> void:
	sc.day_of_town(tw.idx, st, CityDay.context(tw.rec, tw.cast, shops, sc.seed_val))
	sc._rebuild_all([Vector3.ZERO])


## A day that is neither market nor rest nor feast.
func plain_day() -> int:
	for d in 60:
		var s := st_on(d)
		if not s["market"] and not s["rest"] and not s["feast"]:
			return d
	return 0


## On the way to a house that opens within two hours, or home from one that has shut within three (the baker, the taverner).
func to_or_from_work(key: String, h: int) -> bool:
	var wid := CityDay.work_of(sc.agent(key).r, tw.ctx)
	for d in [1, 2, -1, -2, -3]:
		if wid != "" and CityDay.is_open(tw.ctx, tw.day, wid, posmod(h + d, 24)):
			return true
	return false


func _find(key: String) -> int:
	for d in 400:
		if bool(st_on(d)[key]) and (key == "feast" or not bool(st_on(d)["feast"])):
			return d
	return -1


func at(minute: float) -> Array:
	return sc.roster_at(minute)


## How many are out of doors at `minute`, by key of `by`.
func out_at(minute: float) -> Array:
	return at(minute).filter(func(r: Dictionary) -> bool: return r["phase"] != "indoors")


func near_square(rows: Array) -> int:
	var c: Vector2 = tw.rec["pos"]
	var r := 24.0
	if tw.rec.get("square", null) is Rect2:
		c = (tw.rec["square"] as Rect2).get_center()
		r = (tw.rec["square"] as Rect2).size.length() * 0.5 + 6.0
	return rows.filter(func(x: Dictionary) -> bool: return (x["pos"] as Vector2).distance_to(c) <= r).size()


## Hours at which a house and its card disagree: ["bakery at 15: shut, and Bran is there", ...].
func disagree(st: Dictionary) -> Array:
	var out: Array = []
	var ctx := CityDay.context(tw.rec, tw.cast, shops, sc.seed_val)
	var staff := {}
	var lived := {}
	for r0: Dictionary in tw.cast["residents"]:
		lived[String(r0.get("home", ""))] = true
	unkept.clear()
	var res: Array = tw.cast["residents"]
	for ri in res.size():
		var w := CityDay.work_of(res[ri], ctx)
		if w != "" and shops.has(w) and String(res[ri]["role"]) != "innkeep":
			(staff.get_or_add(w, []) as Array).append(CityDay.hours_of_day(res[ri], ri, ctx, st))
	for bid0: String in shops:
		if not staff.has(bid0) and String(shops[bid0]) not in ["inn", "tavern"]:
			var bt := (tw.rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["id"]) == bid0)
			unkept.append("%s in a %s (%s)" % [shops[bid0], bt[0]["type"] if not bt.is_empty() else "?", bt[0]["role"] if not bt.is_empty() else bid0])
	for bid: String in staff:
		for h in 24:
			# Who is at his stall or on the square is not in the house (until 25 December that counted as being there).
			var there := (staff[bid] as Array).any(func(p: Array) -> bool: return String(p[h][0]) in ["work", "inside", "post"])
			var open := CityDay.is_open(ctx, st, bid, h)
			var opening := CityDay.is_open(ctx, st, bid, (h + 1) % 24)      # the keeper comes an hour before
			var always := CityDay.hours_of(ctx, st, bid)
			if int(always.get("open", 0)) == int(always.get("close", 24)) or int(always.get("close", 24)) - int(always.get("open", 0)) >= 24:
				if not there and not lived.has(bid):
					out.append("%s at %d: never shut, nobody there" % [shops[bid], h])
				continue
			if open and not there:
				out.append("%s at %d: open, nobody there" % [shops[bid], h])
			elif not open and not opening and (staff[bid] as Array).any(func(p: Array) -> bool: return String(p[h][0]) in ["work", "inside"] and String(p[h][1]) == bid):
				out.append("%s at %d: shut, somebody works" % [shops[bid], h])
	return out


## Everybody's name, house and day by the record as it stands: id -> [name, home, 24 places].
func _days() -> Dictionary:
	var cast := SettlementPeople.cast(tw.rec, sc.seed_val)
	CityDay.appoint(tw.rec, cast, sc.seed_val)
	var ctx := CityDay.context(tw.rec, cast, shops, sc.seed_val)
	var out := {}
	for ri in (cast["residents"] as Array).size():
		var r: Dictionary = cast["residents"][ri]
		out[String(r["id"])] = [r["name"], r["home"], CityDay.hours_of_day(r, ri, ctx, tw.day)]
	return out


## [how many of the burnt houses live elsewhere now, those of other houses who have another name, home or day].
func _moved(was: Dictionary, marks: Dictionary) -> Array:
	var now := _days()                         # with the shops as the cards have them: a burnt one still stands in that list
	var n := 0
	var others: Array = []
	for id: String in was:
		if marks.has(was[id][1]):
			n += int(now.has(id) and now[id][0] == was[id][0] and not marks.has(now[id][1]))
		elif not now.has(id) or str(now[id]) != str(was[id]):
			if marks.keys().any(func(m: String) -> bool: return str(was[id][2]).contains("\"%s\"" % m)):
				continue                       # the house he worked in has burnt
			var why := "gone"
			if now.has(id):
				why = "%s %s" % [now[id][0], now[id][1]]
				for h in 24:
					if str(now[id][2][h]) != str(was[id][2][h]):
						why += " at %d %s not %s" % [h, now[id][2][h], was[id][2][h]]
						break
			others.append("%s, %s of %s" % [why, was[id][0], was[id][1]])
	return [n, others]


## The houses whose door opens with nobody behind it yet, each asked at the minute its own card says open: who opens it lives across the town.
func late(st: Dictionary) -> Array:
	give(st)
	var out: Array = []
	for bid: String in shops:
		var hrs := CityDay.hours_of(tw.ctx, tw.day, bid)
		if bool(hrs.get("shut", false)) or CityDay._always(hrs) or not tw.ctx["hand"].values().has(0):
			continue
		var staff := {}
		for a: SettlementCrowd.Agent in tw.agents:
			if CityDay.work_of(a.r, tw.ctx) == bid and String(a.r["role"]) != "innkeep":
				staff[a.key] = true
		if not staff.is_empty() and not at(float(int(hrs["open"]) * 60) + 0.5).any(func(x: Dictionary) -> bool:
				return staff.has(x["key"]) and x["phase"] != "walk" and String(x["kind"]) in ["work", "inside", "post"]):
			out.append("%s at %d" % [shops[bid], int(hrs["open"])])
	return out


## Who works out of doors at ten, with what, and where: {work, busy, at_front, bad, none}.
func _hands(fronts: Dictionary, st: Dictionary) -> Dictionary:
	var ctx := CityDay.context(tw.rec, tw.cast, shops, sc.seed_val)
	ctx["fronts"] = fronts
	sc.day_of_town(tw.idx, st, ctx)
	sc._rebuild_all([Vector3.ZERO])
	var out := {"work": 0, "busy": 0, "at_front": 0, "bad": [], "none": {}}
	var stood: Array = []
	for x: Dictionary in at(10.5 * 60.0):
		if x["kind"] != "work" or x["phase"] != "at":
			continue
		var a := sc.agent(x["key"])
		var s: Dictionary = a.spots[a.hours[10]]
		var wid := CityDay.work_of(a.r, tw.ctx)
		out["work"] += 1
		if String(s.get("does", "")) != "":
			out["busy"] += 1
			if not ResidentPoses.is_known(StringName(String(s["does"]))) or String(s["tool"]) != "" and not _is_tool(StringName(String(s["tool"]))):
				(out["bad"] as Array).append("%s with %s" % [s["does"], s["tool"]])
		else:
			out["none"][String(shops.get(wid, wid))] = true
		if fronts.has(wid):
			var q := (s["pt"] as Vector2) - (fronts[wid]["pos"] as Vector2)
			var yaw := float(fronts[wid]["yaw"])
			var l := Vector2(q.dot(Vector2(cos(yaw), -sin(yaw))), q.dot(Vector2(sin(yaw), cos(yaw))))
			out["at_front"] += int(absf(l.x) < 1.25 and l.y > 0.65 and l.y < 1.3)
			if absf(l.x) < 1.25 and absf(l.y) < 0.65:
				(out["bad"] as Array).append("%s in the thing before his house" % a.name)
		for p: Array in stood:
			if (s["pt"] as Vector2).distance_to(p[0]) < 0.6:
				(out["bad"] as Array).append("%s and %s in one place" % [a.name, p[1]])
		stood.append([s["pt"], a.name])
	return out


func _children(eye: Array, clock: ValleyClock, plant: String, st: Dictionary) -> Dictionary:
	SettlementCrowd.planted = plant
	give(st)
	var minute := 11.0 * 60.0
	var was := {}
	var ran := {}
	var out := {"n": 0, "run": 0.0, "far": 0.0, "in_house": 0, "step": 0.0}
	for f in 1000:
		minute += clock.time_scale / 1800.0
		_set_clock(clock, minute)
		await process_frame                         # (each looks round on every fourth frame of the engine's count)
		sc.tick(1.0 / 30.0, eye)
		for a: SettlementCrowd.Agent in sc._drawn:
			if f < 100 or a.age != "child" or a.phase != SettlementCrowd.PH_AT or a.tier != SettlementCrowd.TIER_A or not a.place_kind in SettlementCrowd.PLAY_AT or SettlementCrowd.sits(a):
				was.erase(a.key)
				continue
			if was.has(a.key):
				var d := a.pos2.distance_to(was[a.key])
				ran[a.key] = float(ran.get(a.key, 0.0)) + d
				out["step"] = maxf(out["step"], d)
				out["far"] = maxf(out["far"], a.pos2.distance_to(a.base))
				out["in_house"] += int(QuarterDay._in_a_house(tw.rec, a.pos2, 0.0))
			was[a.key] = a.pos2
	SettlementCrowd.planted = ""
	out["n"] = ran.size()
	for k: String in ran:
		out["run"] += float(ran[k]) / ran.size()
	return out


func _is_tool(t: StringName) -> bool:
	var n := AiProps.make_prop(t)
	if n == null:
		return false
	n.free()
	return true


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	seed_v = int(args.get("seed", "1"))
	var got: Dictionary = Cost.lay(String(args.get("preset", "old_empire")), seed_v, 1)
	var dz: RegionDesign = got["design"]
	var w := FakeWorld.new()
	var rg := FakeRegion.new()
	rg.design = dz
	w.region = rg
	root.add_child(w)
	var clock := ValleyClock.new()
	clock.set_minute(300.0)
	sc = SettlementCrowd.new()
	root.add_child(sc)
	sc.setup(w, clock, dz, {"visuals": false, "world_seed": seed_v})
	for t: SettlementCrowd.Town in sc.towns:
		if CityDay.has_day(t.rec) and (tw == null or t.cast["residents"].size() > tw.cast["residents"].size()):
			tw = t
	if tw == null:
		_ok(false, "the country has a town")
		quit(1)
		return
	town = TownSizes.from_record(tw.rec, {})
	town["own_people"] = true
	town["people"] = TownSizes.people_of(tw.cast)
	for b: Dictionary in TownModel.plan_town(seed_v, town):
		shops[String(b["building_id"])] = String(b["kind"])
	var kinds := {}
	for k: String in shops.values():
		kinds[k] = int(kinds.get(k, 0)) + 1
	print("NOTE %s, a %s of %d people, %d houses of business: %s" % [tw.rec["name"], tw.rec["tier"], (tw.cast["residents"] as Array).size(), shops.size(), str(kinds)])
	sc._wake(tw)
	sc._rebuild_all([Vector3.ZERO])
	var pd := plain_day()

	# ---- CD1
	var bad := disagree(st_on(pd))
	var md := _find("market")
	var rd := _find("rest")
	var all := bad + (disagree(st_on(md)) if md >= 0 else []) + (disagree(st_on(rd)) if rd >= 0 else [])
	CityDay.planted = "seven_to_six"
	var old := disagree(st_on(pd))
	CityDay.planted = "alone"
	var alone := disagree(st_on(pd))
	CityDay.planted = ""
	_ok(alone.size() >= 5, "CD1 planted: one keeper to a house, off to his stall, the square or bed: found", "%d hours %s" % [alone.size(), str(alone.slice(0, 4))])
	_ok(all.is_empty() and unkept.is_empty() and old.size() > 20, "CD1 whoever keeps a house is there while its card says open, and not when it is shut", "without anybody: %s; %d hours wrong %s; by the plain day %d: %s" % [str(unkept), all.size(), str(all.slice(0, 4)), old.size(), str(old.slice(0, 3))])

	var tardy := late(st_on(pd)) + (late(st_on(md)) if md >= 0 else [])
	CityDay.planted = "alone"
	var tardy0 := late(st_on(pd))
	CityDay.planted = ""
	_ok(tardy.is_empty() and tardy0.size() >= 3, "CD10 whoever opens a house is behind its door when its card says open, however long his way", "late: %s; planted, each at his own minute: %s" % [str(tardy), str(tardy0)])

	# ---- CD11
	var bs := TownModel.plan_town(seed_v, town)
	var fronts := {}
	for x0: Dictionary in TownFronts.of_place(dz, town, tw.rec, bs):
		if bool(x0["counter"]):
			for b0: Dictionary in bs:
				if b0["bid"] == x0["bid"]:
					fronts[String(b0["building_id"])] = {"pos": x0["pos"], "yaw": x0["yaw"]}
	var busy := _hands(fronts, st_on(pd))
	CityDay.planted = "idle"
	var idle := _hands(fronts, st_on(pd))
	CityDay.planted = ""
	_ok(int(busy["work"]) > 15 and int(busy["busy"]) * 10 >= int(busy["work"]) * 9 and int(busy["at_front"]) >= 4 and (busy["bad"] as Array).is_empty() and int(idle["busy"]) == 0,
		"CD11 %d of %d at work before their houses have their trade in their hands, %d at its bench or anvil (%d stand there)" % [busy["busy"], busy["work"], busy["at_front"], fronts.size()],
		"%s; none: %s; planted: %d" % [str(busy["bad"]), str(busy["none"]), idle["busy"]])

	# ---- CD12: of each two of the watch one has the lantern and one the spear, all night, and by day there is no light
	give(st_on(pd))
	var lit := [0, 0, 0]
	for when: Array in [[23.5, 0], [12.5, 2]]:
		at(when[0] * 60.0)
		clock.set_minute(when[0] * 60.0)
		for a12: SettlementCrowd.Agent in tw.agents:
			lit[when[1]] += int(sc.has_lantern(a12))
			lit[1] += int(when[1] == 0 and a12.phase != &"indoors" and CityDay.bears(a12.r, a12.place_kind) == &"spear")
	clock.set_minute(300.0)
	_ok(lit[0] >= 2 and lit[0] == lit[1] and lit[2] == 0, "CD12 the night's watch goes two and two, one with the lantern, one with the spear", "%d lanterns, %d spears; by day %d lanterns" % lit)

	# ---- CD2
	give(st_on(pd))
	var posts := {}
	var strangers := 0
	var fewest := 999
	var watch := {}
	for r: Dictionary in tw.cast["residents"]:
		if r.has("watch"):
			watch[String(r["id"])] = int(r["watch"])
	for m in range(22 * 60, 29 * 60, 15):
		var o := out_at(float(m % 1440))
		if m >= 26 * 60 and m < 28 * 60:
			strangers += o.filter(func(x: Dictionary) -> bool: return not watch.has(x["key"]) and not to_or_from_work(x["key"], floori(m / 60.0) % 24)).size()
		fewest = mini(fewest, o.filter(func(x: Dictionary) -> bool: return watch.has(x["key"])).size())
		for x: Dictionary in o:
			if watch.has(x["key"]) and x["phase"] == "at":
				posts[(x["spot"] as Vector2).snapped(Vector2(8, 8))] = true
	var want := int(((CityDay._r("watch")["by_tier"]) as Dictionary)[String(tw.rec["tier"])])
	CityDay.planted = "sleepy"
	give(st_on(pd))
	var none := out_at(26.5 * 60.0 - 1440.0).filter(func(x: Dictionary) -> bool: return watch.has(x["key"])).size()
	CityDay.planted = ""
	_ok(strangers == 0 and fewest == want and posts.size() >= CityDay.gates_of(tw.rec).size() + 1 and none == 0,
		"CD2 from two to four the watch is abroad, all %d of it, from post to post, and nobody else but the baker on his way" % want, "%d others, never fewer than %d, %d places stood at; planted: %d" % [strangers, fewest, posts.size(), none])
	var by_h := PackedStringArray()
	give(st_on(pd))
	for h in 24:
		by_h.append("%d:%d" % [h, out_at(h * 60.0 + 45.0).size()])
	print("NOTE out of doors on a plain day, by the hour: %s" % " ".join(by_h))

	# ---- CD3
	var noon_plain := near_square(out_at(11 * 60.0))
	give(st_on(md))
	var by_m := PackedStringArray()
	for h in 24:
		by_m.append("%d:%d" % [h, out_at(h * 60.0 + 45.0).size()])
	print("NOTE and on a market day: %s" % " ".join(by_m))
	var noon_market := near_square(out_at(11 * 60.0))
	var guests := (tw.cast["residents"] as Array).filter(func(r: Dictionary) -> bool: return r.has("visitor"))
	var gk := {}
	for r: Dictionary in guests:
		gk[String(r["id"])] = r
	var here := out_at(12 * 60.0).filter(func(x: Dictionary) -> bool: return gk.has(x["key"])).size()
	var late := out_at(20 * 60.0).filter(func(x: Dictionary) -> bool: return gk.has(x["key"])).size()
	var by_gate := 0
	for r: Dictionary in guests:
		var a := sc.agent(String(r["id"]))
		var gp: Vector2 = CityDay.gates_of(tw.rec)[int(r["gate"])]["pos"]
		for rt: Dictionary in a.routes.values():
			var near := INF
			for i in range(1, (rt["pts"] as PackedVector2Array).size()):
				near = minf(near, Geometry2D.get_closest_point_to_segment(gp, rt["pts"][i - 1], rt["pts"][i]).distance_to(gp))
			by_gate += int(near < 0.6)
			break
	var true_folk := true
	var missed := 0
	for vid: String in (sc.guests.get(tw.idx, {}) as Dictionary).keys():
		for vt: SettlementCrowd.Town in sc.towns:
			if String(vt.rec["id"]) == vid:
				var names := {}
				for r2: Dictionary in vt.cast["residents"]:
					names[String(r2["id"])] = String(r2["name"])
				for of: String in (sc.guests[tw.idx][vid] as Dictionary).keys():
					true_folk = true_folk and names.has(of) and guests.any(func(g: Dictionary) -> bool: return String(g["name"]) == names[of])
				var gone: Dictionary = sc.guests[tw.idx][vid]
				for ri in (vt.cast["residents"] as Array).size():
					var r3: Dictionary = vt.cast["residents"][ri]
					if gone.has(String(r3["id"])):
						missed += int(String(CityDay.hours_of_day(r3, ri, {}, {"absent": gone})[12][0]) == "home")
	CityDay.planted = "no_market"
	give(st_on(md))
	var noon_none := near_square(out_at(11 * 60.0))
	CityDay.planted = ""
	give(st_on(pd))
	var off_day := out_at(12 * 60.0).filter(func(x: Dictionary) -> bool: return gk.has(x["key"])).size()
	_ok(noon_market >= noon_plain * 3 / 2 + 5 and noon_none < noon_market - 5, "CD3 a market day fills the square at eleven", "%d there, %d on a plain day, %d with the day forgotten" % [noon_market, noon_plain, noon_none])
	_ok(guests.size() > 0 and here == guests.size() and late == 0 and off_day == 0 and by_gate == guests.size() and true_folk and missed == guests.size(),
		"CD3 %d people of the villages come in by the gate, are gone by eight, and are missed at home" % guests.size(), "%d there at noon, %d at eight, %d on a plain day, %d by the gate, %d missed" % [here, late, off_day, by_gate, missed])

	# ---- CD4
	give(st_on(pd, ["famine"]))
	var line := at(7.75 * 60.0).filter(func(x: Dictionary) -> bool: return x["kind"] == "queue" and x["phase"] == "at")
	var apart := INF
	for i in line.size():
		for j in i:
			apart = minf(apart, (line[i]["pos"] as Vector2).distance_to(line[j]["pos"]))
	give(st_on(pd, ["siege"]))
	var manned := {}
	for x: Dictionary in out_at(15 * 60.0):
		for gi in CityDay.gates_of(tw.rec).size():
			if (x["pos"] as Vector2).distance_to(CityDay.gates_of(tw.rec)[gi]["pos"]) < 7.0:
				manned[gi] = true
	var idle_out := out_at(15 * 60.0).size()
	give(st_on(pd, ["unrest"]))
	var late_ones := out_at(22.0 * 60.0).size() - want * 2
	var from_where := {}
	for x9: Dictionary in out_at(22.0 * 60.0):
		if not watch.has(x9["key"]):
			var a9 := sc.agent(x9["key"])
			var was := String(a9.spots[a9.hours[20]]["kind"]) + ">" + String(a9.spots[a9.hours[21]]["kind"]) + ">" + String(a9.spots[a9.hours[22]]["kind"])
			from_where[was] = int(from_where.get(was, 0)) + 1
	print("NOTE on the road at ten under the curfew, by what they did at eight, nine and ten: %s; the curfew is from %d" % [str(from_where), int(tw.day.get("curfew_from", -1))])
	var broke := out_at(23.0 * 60.0).filter(func(x: Dictionary) -> bool: return not watch.has(x["key"]))
	var curfew := broke.size()
	for x2: Dictionary in broke.slice(0, 5):
		print("NOTE abroad under the curfew: %s %s, %s, works at %s, hours %s" % [x2["name"], x2["phase"], x2["kind"], shops.get(String(sc.agent(x2["key"]).r["work"]), sc.agent(x2["key"]).r["work"]), str(sc.agent(x2["key"]).hours)])
	var doubled := out_at(23.75 * 60.0).size()
	give(st_on(pd))
	var free_night := out_at(21.5 * 60.0).size()
	give(st_on(pd).merged({"law_from": 22, "law_until": 5}, true))
	var by_law := out_at(23.0 * 60.0).filter(func(x: Dictionary) -> bool: return not watch.has(x["key"])).size()
	var in_law := at(22.5 * 60.0).filter(func(x: Dictionary) -> bool: return x["kind"] == CityDay.INN and String(sc.agent(x["key"]).r.get("role", "")) != "innkeep").size()
	CityDay.planted = "blind"
	give(st_on(pd, ["famine"]))
	var no_line := at(7.75 * 60.0).filter(func(x: Dictionary) -> bool: return x["kind"] == "queue").size()
	CityDay.planted = ""
	_ok(line.size() >= 8 and apart >= 0.7 and no_line == 0, "CD4 a dearth: %d stand in line before the baker's at a quarter to eight" % line.size(), "nearest two %.2f m apart; planted: %d" % [apart, no_line])
	var has_guards := kinds.has("gatehouse") or kinds.has("barracks") or kinds.has("guard_tower")
	_ok(not has_guards or manned.size() > 0, "CD4 a siege: %d of %d gates manned at three in the afternoon" % [manned.size(), CityDay.gates_of(tw.rec).size()], "%d out in the whole town, garrison houses: %s" % [idle_out, has_guards])
	# (the watch gives whoever says he is on his way home an hour: RealmLaws grace_min)
	_ok(by_law * 8 < free_night and in_law >= 1 and in_law <= (tw.ctx["regulars"] as Dictionary).size(), "CD4 a curfew by the realm's law, from ten: hardly anybody but the watch is abroad at eleven, and the inns keep their regulars till morning", "%d abroad, %d in the inns" % [by_law, in_law])
	_ok(late_ones * 4 < free_night and curfew <= 2 and doubled == want * 2, "CD4 a curfew: the last who had far to go are home by eleven, the watch alone is about, and that twice as strong", "%d others at ten, %d at eleven, %d of the watch; without one %d are out at half past nine" % [late_ones, curfew, doubled, free_night])

	var burns := CityFire.house_of(tw.rec, 77)
	give(st_on(pd, ["fire"], {"fire_at": String(burns["id"])}))
	var hands := at(23.5 * 60.0).filter(func(x: Dictionary) -> bool: return x["kind"] == "queue" and (x["pos"] as Vector2).distance_to(burns["door"]) < 14.0).size()
	var other := 0
	for e in 20:
		other += int(String(CityFire.house_of(tw.rec, e)["id"]) != String(burns["id"]))
	var seen_fire := CityFire.raise(w, burns, 3.0)
	_ok(hands >= 8 and other >= 15 and CityFire.house_of(tw.rec, 77) == burns and seen_fire.bodies == 5 and absf(seen_fire.global_position.x - (burns["pos"] as Vector2).x) < 0.01,
		"CD4 a fire: one dwelling in flames, the same for the same fire, %d with buckets before it at half past eleven at night" % hands)
	seen_fire.free()
	give(st_on(pd, [], {"crier": true}))
	var bell := out_at(12.9 * 60.0)
	var stands := bell.filter(func(x: Dictionary) -> bool: return CityDay.is_crier(sc.agent(x["key"]).r, tw.rec) and x["phase"] == "at").size()
	var round_him := near_square(bell)
	give(st_on(pd))
	var no_bell := near_square(out_at(12.9 * 60.0))
	_ok(stands == 1 and round_him > no_bell * 3 / 2 + 5, "CD4 news: the crier stands on the square, and people come to hear it", "%d there at one, %d on any day" % [round_him, no_bell])

	give(st_on(pd))
	sc.sky(&"hard", 600.0, true)
	var wet := out_at(10.5 * 60.0).filter(func(x: Dictionary) -> bool: return x["phase"] == "at" and not sc.agent(x["key"]).on_duty).size()
	var kept_in := 0
	var trades := 0
	for a: SettlementCrowd.Agent in tw.agents:
		var wid := CityDay.work_of(a.r, tw.ctx)
		if String((a.spots[a.by_hour[10]] as Dictionary)["kind"]) == "work" and String((a.spots[a.by_hour[10]] as Dictionary)["anchor"]) == "b:" + wid:
			trades += 1
			kept_in += int(String((a.spots[a.hours[10]] as Dictionary)["anchor"]) == "b:" + wid)
	give(st_on(pd, ["famine"]))
	var wet_line := at(7.75 * 60.0).filter(func(x: Dictionary) -> bool: return x["kind"] == "queue" and x["phase"] == "at").size()
	sc.sky(&"", 600.0, true)
	_ok(trades > 20 and kept_in == trades and wet == 0 and wet_line >= 8, "CD4 a cloudburst: nobody without a duty stands in it, and each of the %d at work goes into his own shop, not home" % trades, "%d there, %d stand in the street; the hungry stay in their line: %d" % [kept_in, wet, wet_line])

	# ---- CD9
	give(st_on(pd))
	var rows0 := _days()
	var marks := SettlementPlanner.ruin_marks(tw.rec, 0.12, seed_v)
	SettlementPlanner.apply_marks(dz, tw.rec, func(_s: int, house: String) -> String: return String(marks.get(house, "")))
	var burnt := _moved(rows0, marks)
	SettlementPeople.planted = "by_role"
	var old_way := _moved(rows0, marks)
	SettlementPeople.planted = ""
	var in_ruins := PackedStringArray()                # and nobody lives, works or minds a shop in one, however much has burnt
	for share: float in [0.12, 0.3, 0.5, 0.7]:
		var more := SettlementPlanner.ruin_marks(tw.rec, share, seed_v)
		SettlementPlanner.apply_marks(dz, tw.rec, func(_s: int, house: String) -> String: return String(more.get(house, "")))
		for row: Array in _days().values():
			for m: String in more:
				if str(row[2]).contains("\"%s\"" % m):
					in_ruins.append("%s in %s" % [row[0], m])
	SettlementPlanner.apply_marks(dz, tw.rec, func(_s: int, _h: String) -> String: return "")
	_ok(in_ruins.is_empty(), "CD9 nobody is sent into a ruin", "%d: %s" % [in_ruins.size(), ", ".join(in_ruins.slice(0, 4))])
	_ok(marks.size() >= 6 and burnt[0] > 20 and burnt[1].is_empty() and old_way[1].size() > 50, "CD9 %d homes in ruins: %d people live next door, and nobody else has another house, name or day" % [marks.size(), burnt[0]],
		"%d others: %s; planted: %d others" % [burnt[1].size(), ", ".join(PackedStringArray(burnt[1].slice(0, 4))), old_way[1].size()])

	# ---- whoever knocks finds them at home by today's hours: TownCity.household_today over the crowd (a host with it alone)
	give(st_on(md))
	var host := Host.new()
	root.add_child(host)
	host.ai_director = Director.new()
	host.ai_director.settlements = sc
	var empty_today := 0
	var empty_plain := 0
	var agree := true
	var rows := at(11.5 * 60.0)
	var where := {}
	for x3: Dictionary in rows:
		where[x3["key"]] = x3
	for b3: Dictionary in tw.rec["buildings"]:
		if String(b3["role"]) != "home":
			continue
		var bid3 := String(b3["id"])
		var today := TownCity.household_today(host, tw.rec, bid3, {})
		var door := {"id": bid3, "kind": "house"}
		var open := bool(SettlementDoors.open_for(door, today, 11)["open"])
		empty_today += int(not open)
		empty_plain += int(not bool(SettlementDoors.open_for(door, tw.cast, 11)["open"]))
		var in_now := (today["residents"] as Array).any(func(r4: Dictionary) -> bool: return String(r4["home"]) == bid3 and String((where[String(r4["id"])] as Dictionary)["kind"]) == "home")
		agree = agree and open == in_now
	_ok(agree and empty_today != empty_plain, "CD3 a door opens on a market day where somebody is at home that day", "%d of the houses stand empty at eleven, %d by the plain day" % [empty_today, empty_plain])
	host.ai_director = null
	host.free()

	# ---- CD5
	give(st_on(pd, [], {"feast": true}))
	var party := near_square(out_at(17 * 60.0))
	give(st_on(pd, ["famine"], {"feast": true}))
	var lean := near_square(out_at(17 * 60.0))
	give(st_on(pd))
	var usual := near_square(out_at(17 * 60.0))
	_ok(party * 2 > (tw.cast["residents"] as Array).size() - guests.size() and lean <= usual + 5 and party > usual * 3 / 2, "CD5 a feast: %d of %d on and about the square at five" % [party, (tw.cast["residents"] as Array).size() - guests.size()], "%d in a hungry year, %d on any day" % [lean, usual])

	# ---- CD6
	give(st_on(pd))
	at(9.0 * 60)
	give(st_on(md))
	var one := str([at(8.3 * 60), at(12.6 * 60), at(20.2 * 60)]).md5_text()
	var sc2 := SettlementCrowd.new()
	root.add_child(sc2)
	sc2.setup(w, clock, dz, {"visuals": false, "world_seed": seed_v})
	var t2: SettlementCrowd.Town = sc2.towns[tw.idx]
	sc2.day_of_town(t2.idx, st_on(md), CityDay.context(t2.rec, t2.cast, shops, sc2.seed_val))
	sc2._wake(t2)
	var two := str([sc2.roster_at(8.3 * 60), sc2.roster_at(12.6 * 60), sc2.roster_at(20.2 * 60)]).md5_text()
	_ok(one == two, "CD6 the same day in another crowd, to the bit")
	sc2.teardown()

	# ---- CD7: a siege begins at noon on a market day, seen by one who stands on the square
	give(st_on(md))
	var c: Vector2 = (tw.rec["square"] as Rect2).get_center() if tw.rec.get("square", null) is Rect2 else tw.rec["pos"]
	var eye := [Vector3(c.x, 0, c.y)]
	var minute := 12.2 * 60.0
	var before := {}
	var worst := 0.0
	var turned := 0
	var full := 0
	var dt := 1.0 / 30.0
	for f in 3400:
		_set_clock(clock, minute)
		sc.tick(dt, eye)
		minute += dt * clock.time_scale / 60.0
		if f == 400:
			sc.day_of_town(tw.idx, st_on(md, ["siege"]))
		var now := {}
		for a: SettlementCrowd.Agent in sc._drawn:
			if a.drawn and a.synced:
				now[a.key] = a.pos2
				if before.has(a.key):
					worst = maxf(worst, (a.pos2 as Vector2).distance_to(before[a.key]))
		if f == 400:
			turned = now.size()
		before = now
		if f == 400:
			full = near_square(sc.live_towns()[0].agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.phase != &"indoors").map(func(a: SettlementCrowd.Agent) -> Dictionary: return {"pos": a.pos2}))
	var left := near_square(tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.phase != &"indoors").map(func(a: SettlementCrowd.Agent) -> Dictionary: return {"pos": a.pos2}))
	_ok(worst < 0.25 and turned >= 15 and left * 2 < full, "CD7 word of a siege at noon: whoever is seen walks off, nobody jumps", "longest step %.2f m in a thirtieth of a second; %d drawn; on the square %d before, %d half an hour later" % [worst, turned, full, left])

	# ---- houses that grow after the town has woken: the doors are asked again, everybody is laid out anew and nobody is seen to jump
	give(st_on(md))
	minute = 11.0 * 60.0
	for _i in 200:
		_set_clock(clock, minute)
		sc.tick(dt, eye)
		minute += dt * clock.time_scale / 60.0
	var rev := tw.day_rev
	tw.unhung = 5
	worst = 0.0
	before = {}
	for f2 in 300:
		_set_clock(clock, minute)
		sc.tick(dt, eye)
		minute += dt * clock.time_scale / 60.0
		var now2 := {}
		for a: SettlementCrowd.Agent in sc._drawn:
			if a.drawn and a.synced:
				now2[a.key] = a.pos2
				if before.has(a.key):
					worst = maxf(worst, (a.pos2 as Vector2).distance_to(before[a.key]))
		before = now2
	_ok(tw.unhung == 0 and tw.day_rev > rev and tw.agents.all(func(a: SettlementCrowd.Agent) -> bool: return a.day_rev == tw.day_rev) and worst < 0.25,
		"CD7 doorways that come late: the town is laid out by them, and nobody jumps", "longest step %.2f m" % worst)

	# ---- CD13: children at play on a market day's square, half a minute of it
	var still: Dictionary = await _children(eye, clock, "still_child", st_on(md))
	var play: Dictionary = await _children(eye, clock, "", st_on(md))
	_ok(int(play["n"]) > 0 and float(play["run"]) > 1.0 and float(play["far"]) < 2.4 and int(play["in_house"]) == 0 and float(play["step"]) < 0.25 and float(still["run"]) < 1.0,
		"CD13 %d children near him play beside their places" % play["n"], "each ran %.1f m on the mean in half a minute, never more than %.1f m from its place, %d times in a house, longest step %.2f m; planted: %.1f m" % [play["run"], play["far"], play["in_house"], play["step"], still["run"]])

	# ---- CD8
	var cost := {}
	for turn in 8:
		for which: String in ["plain", "city"]:
			CityDay.planted = "seven_to_six" if which == "plain" else ""
			give(st_on(md))
			minute = 10.0 * 60.0
			_set_clock(clock, minute)
			for _i in 120:
				sc.tick(dt, eye)
			var us: Array[int] = []
			for _i in 200:
				minute += dt * clock.time_scale / 60.0
				_set_clock(clock, minute)
				var t0 := Time.get_ticks_usec()
				sc.tick(dt, eye)
				us.append(Time.get_ticks_usec() - t0)
			us.sort()
			cost[which] = minf(float(cost.get(which, INF)), us[us.size() / 2] / 1000.0)
			cost[which + "_walk"] = int(cost.get(which + "_walk", 0)) + sc._drawn.filter(func(a: SettlementCrowd.Agent) -> bool: return a.walk != null).size()
			cost[which + "_out"] = int(cost.get(which + "_out", 0)) + sc._all.filter(func(a: SettlementCrowd.Agent) -> bool: return a.phase == &"walk").size()
			cost[which + "_p99"] = us[int(us.size() * 0.99)] / 1000.0
			cost[which + "_drawn"] = sc.counts["drawn"]
	CityDay.planted = ""
	give(st_on(pd))
	var lay_us: Array[int] = []
	for _i in 200:
		var t1 := Time.get_ticks_usec()
		sc.tick(dt, eye)
		lay_us.append(Time.get_ticks_usec() - t1)
	lay_us.sort()
	_ok(float(cost["city"]) <= float(cost["plain"]) + 0.3, "CD8 the crowd's tick costs what it cost with the plain day", "%.2f ms with %d drawn, %.2f with %d; the median tick of the quietest of eight rounds; worst while everybody takes up a new day %.2f ms" % [
		cost["plain"], cost["plain_drawn"], cost["city"], cost["city_drawn"], lay_us[-1] / 1000.0])
	print("NOTE of the drawn, walking: %d by the plain day, %d (sums of eight rounds); in the whole town %d and %d" % [cost["plain_walk"], cost["city_walk"], cost["plain_out"], cost["city_out"]])
	sc.teardown()
	print("N_CITY_DAY_SUMMARY: passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)


static func _set_clock(clock: ValleyClock, minute: float) -> void:
	clock._minute = fposmod(minute, 1440.0)      # lived through, not jumped
