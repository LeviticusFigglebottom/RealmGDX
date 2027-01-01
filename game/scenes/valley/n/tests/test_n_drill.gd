extends SceneTree
## Lane N, the drill yard of every town (docs/cloud/n/DRILL.md), on a country of towns of quarters as a new journey lays it, no window.
## Every town and city of one world whose plan laid a yard; the name of no place is asked.
##   DY1 DRILL    at the hour several drill there: one leads, the rest stand in line before him or at a straw man, all within the rail,
##                none in another, in the bench, the rack or a straw man; whoever looks on stands outside it. A town without a yard: nobody
##   DY2 HOURS    nobody at night, in the afternoon they are at their own day again; none on a day of rest or a feast, in a siege, under a
##                curfew; in summer sooner than in winter
##   DY3 MISSED   who drills is met nowhere else then (SettlementCrowd.whereabouts), and every house whose card says open has somebody in it
##   DY4 GAP      they come and go by the gap in the rail, and no step of a walk there leads through it elsewhere
##   DY5 SKY      plain rain does not stop them; a cloudburst does, and sends nobody of the night's watch in
##   DY6 COST     the crowd's tick beside the yard at the hour, with the drill and without
## Planted: DrillYard.planted "empty" (DY1), "always" (DY2), "no_lead" (DY1), "twice" (DY3): each is found red.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_drill.gd [-- preset=free_cities seed=1 rev=5]: a world without a yard fails

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
const CityTest := preload("res://scenes/valley/n/tests/test_n_city_day.gd")
const RAIL := Vector2(5.4, 5.2)
const GAP_X := [-3.5, -1.0]

var passed := 0
var failed := 0
var sc: SettlementCrowd = null
var clock: ValleyClock = null


func _ok(c: bool, what: String, detail := "") -> void:
	passed += 1 if c else 0
	failed += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func st(season := 1, more := {}) -> Dictionary:
	return {"market": false, "rest": false, "feast": false, "curfew_from": -1, "curfew_until": 6, "crises": [], "season": season, "lot": 3}.merged(more, true)


func give(tw: SettlementCrowd.Town, shops: Dictionary, s: Dictionary) -> void:
	sc.day_of_town(tw.idx, s, CityDay.context(tw.rec, tw.cast, shops, sc.seed_val))
	var c: Vector2 = tw.rec["pos"]
	sc._rebuild_all([Vector3(c.x, 0.0, c.y)])


## {row: [places]} of everybody of the drill who stands at `hour`.
func yard_at(tw: SettlementCrowd.Town, hour: float) -> Dictionary:
	var out := {}
	for x: Dictionary in sc.roster_at(hour * 60.0):
		var a := sc.agent(x["key"])
		if a.town != tw or x["phase"] != "at" or x["kind"] != "part":
			continue
		var row := String((tw.ctx["parts"] as Array)[int((tw.ctx["drill"]["rows"] as Dictionary)[a.key])]["row"])
		(out.get_or_add(row, []) as Array).append({"key": a.key, "pt": x["spot"]})
	return out


func local(yard: Dictionary, p: Vector2) -> Vector2:
	var d: Vector2 = yard["dir"]
	var q := p - (yard["pos"] as Vector2)
	return Vector2(q.dot(Vector2(d.y, -d.x)), q.dot(d))


## What is wrong with who stands in the yard, "" for nothing.
func look(yard: Dictionary, rows: Dictionary) -> String:
	var all: Array = []
	for row: String in rows:
		for p: Dictionary in rows[row]:
			all.append([row, local(yard, p["pt"])])
	if (rows.get(DrillYard.LEAD, []) as Array).size() != 1:
		return "%d lead" % (rows.get(DrillYard.LEAD, []) as Array).size()
	if (rows.get(DrillYard.LINE, []) as Array).is_empty():
		return "no line"
	for i in all.size():
		var q: Vector2 = all[i][1]
		var within := absf(q.x) < RAIL.x - 0.4 and absf(q.y) < RAIL.y - 0.4
		if within == (all[i][0] == DrillYard.WATCH):
			return "%s at %s, the rail is %s" % [all[i][0], q, RAIL]
		for straw: float in [-3.4, -0.75, 1.9]:
			if q.distance_to(Vector2(straw, -3.2)) < 0.9:
				return "%s in a straw man" % all[i][0]
		if q.y > 3.6 and q.x > -0.4 and within:
			return "%s in the bench or the rack" % all[i][0]
		for j in i:
			if q.distance_to(all[j][1]) < 0.9:
				return "%s and %s in one place" % [all[i][0], all[j][0]]
	return ""


## Steps of a walk to or from the yard that cross the rail anywhere but in its gap.
func over_rail(tw: SettlementCrowd.Town, yard: Dictionary) -> Array:
	var out: Array = []
	var n := 0
	for a: SettlementCrowd.Agent in tw.agents:
		var row := DrillYard.row_at(a.r, a.ri, tw.ctx, tw.day, 9)
		if row == "" or row == DrillYard.WATCH:
			continue
		var part := a.hours[9]
		for h in [7, 8, 10, 11, 12]:
			for pair: Array in [[a.hours[h], part], [part, a.hours[h]]]:
				if pair[0] == pair[1]:
					continue
				var pts: PackedVector2Array = sc._route(a, pair[0], pair[1], false)["pts"]
				n += 1
				for k in range(1, pts.size()):
					var p := local(yard, pts[k - 1])
					var q := local(yard, pts[k])
					for e: Array in [[Vector2(-1, -1), Vector2(1, -1)], [Vector2(1, -1), Vector2(1, 1)], [Vector2(1, 1), Vector2(-1, 1)], [Vector2(-1, 1), Vector2(-1, -1)]]:
						var x: Variant = Geometry2D.segment_intersects_segment(p, q, (e[0] as Vector2) * RAIL, (e[1] as Vector2) * RAIL)
						if x != null and not ((x as Vector2).y > RAIL.y - 0.1 and (x as Vector2).x > GAP_X[0] and (x as Vector2).x < GAP_X[1]):
							out.append("%s at %s" % [a.name, x])
	return [n, out]


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var preset := String(args.get("preset", "free_cities"))
	var seed_v := int(args.get("seed", "1"))
	var t0 := Time.get_ticks_msec()
	var dz: RegionDesign = JourneyCountry.lay(seed_v, preset, int(args.get("rev", str(RegionSwitch.TOWNED))))
	var w := CityTest.FakeWorld.new()
	var rg := CityTest.FakeRegion.new()
	rg.design = dz
	w.region = rg
	root.add_child(w)
	clock = ValleyClock.new()
	clock.set_minute(300.0)
	sc = SettlementCrowd.new()
	root.add_child(sc)
	sc.setup(w, clock, dz, {"visuals": false, "world_seed": seed_v})
	print("NOTE %s seed %d, %d places, laid in %d ms" % [preset, seed_v, sc.towns.size(), Time.get_ticks_msec() - t0])
	var with := 0
	for tw: SettlementCrowd.Town in sc.towns:
		if not CityDay.has_day(tw.rec):
			continue
		var town := TownSizes.from_record(tw.rec, {})
		town["own_people"] = true
		town["people"] = TownSizes.people_of(tw.cast)
		var shops := {}
		for b: Dictionary in TownModel.plan_town(seed_v, town):
			shops[String(b["building_id"])] = String(b["kind"])
		var yard := DrillYard.yard_of(tw.rec)
		var nm := "%s (%s)" % [tw.rec["name"], tw.rec["tier"]]
		if yard.is_empty():
			var c0 := CityDay.context(tw.rec, tw.cast, shops, sc.seed_val)
			_ok((c0["drill"] as Dictionary).is_empty(), "DY1 %s has no yard, and nobody drills" % nm)
			continue
		with += 1
		_town(tw, shops, yard, nm, with == 1)
	_ok(with > 0, "this world has a town with a yard", "%d" % with)
	sc.teardown()
	print("N_DRILL_SUMMARY: passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _town(tw: SettlementCrowd.Town, shops: Dictionary, yard: Dictionary, nm: String, cost: bool) -> void:
	sc._wake(tw)
	give(tw, shops, st())
	var spans: Array = DrillYard.hours(tw.ctx, st())
	var mid := (float(spans[0][0]) + float(spans[0][1])) * 0.5 + 0.4
	var h := int(mid)
	var rows := yard_at(tw, mid)
	var bad := look(yard, rows)
	var n := 0
	for k: String in rows:
		n += (rows[k] as Array).size()
	for id: String in tw.ctx["drill"]["rows"]:
		var a := sc.agent(id)
		var wid := CityDay.work_of(a.r, tw.ctx)
		if bad != "":
			print("NOTE %s %s: works %s hand %s, watch %s, opens '%s', %s at %s; by the hour %s" % [a.name, id, shops.get(wid, wid), str(tw.ctx["hand"].get(id)), str(a.r.get("watch")), a.opens, a.phase, a.place_kind,
				" ".join(range(5, 14).map(func(x: int) -> String: return String((a.spots[a.hours[x]] as Dictionary)["kind"])))])
	DrillYard.planted = "no_lead"
	give(tw, shops, st())
	var headless := look(yard, yard_at(tw, mid))
	DrillYard.planted = "empty"
	give(tw, shops, st())
	var empty := look(yard, yard_at(tw, mid))
	DrillYard.planted = ""
	give(tw, shops, st())
	var want := (tw.ctx["drill"]["rows"] as Dictionary).values().filter(func(k: int) -> bool: return String(tw.ctx["parts"][k]["row"]) != DrillYard.WATCH).size()
	var early := yard_at(tw, float(spans[0][0]) + 0.9)
	var there := 0
	for k2: String in early:
		there += (early[k2] as Array).size() if k2 != DrillYard.WATCH else 0
	_ok(bad == "" and n >= 2 and there == want and headless != "" and empty != "", "DY1 %s, %s: at %02d:%02d %d are in the yard, one leads" % [nm, yard["people"], h, int(mid * 60) % 60, n],
		"%s all %d of the men before the first hour is out: %d; %s; planted: %s / %s" % [bad, want, there, str(rows.keys().map(func(k: String) -> String: return "%s %d" % [k, rows[k].size()])), headless, empty])

	# ---- DY2
	give(tw, shops, st())
	var night := 0
	for h2: float in [0.5, 3.5, 13.5, 20.5, 22.5]:
		night += yard_at(tw, h2).size()
	var kept := PackedStringArray()
	var spare := {"rest": {"rest": true}, "feast": {"feast": true}, "siege": {"crises": ["siege"]}, "curfew": {"curfew_from": 21, "crises": ["unrest"]}}
	for why: String in spare:
		give(tw, shops, st(1, spare[why]))
		if not yard_at(tw, mid).is_empty():
			kept.append(why)
	DrillYard.planted = "always"
	give(tw, shops, st(1, spare["siege"]))
	var mad := yard_at(tw, 3.5).size() + yard_at(tw, mid).size()
	DrillYard.planted = ""
	var summer := int(DrillYard.hours(tw.ctx, st(1))[0][0])
	var winter := int(DrillYard.hours(tw.ctx, st(3))[0][0])
	give(tw, shops, st(3))
	var cold := look(yard, yard_at(tw, winter + 1.7))
	_ok(night == 0 and kept.is_empty() and mad > 0 and summer < winter and cold == "", "DY2 %s: from %d in summer and %d in winter, and none at night, on a feast, a day of rest, in a siege or under a curfew" % [nm, summer, winter],
		"%d at night; %s; in winter: %s; planted: %d" % [night, str(kept), cold, mad])

	# ---- DY3
	give(tw, shops, st())
	var elsewhere := _elsewhere(tw, yard, h)
	var shut := _untended(tw, shops, h)
	DrillYard.planted = "empty"
	give(tw, shops, st())
	var before := _untended(tw, shops, h)
	for bid: String in before:
		var b: Dictionary = (tw.rec["buildings"] as Array).filter(func(x: Dictionary) -> bool: return String(x["id"]) == bid.get_slice(" ", 1))[0]
		print("NOTE left alone without any drill too: %s, a %s (%s); %s" % [bid, b["type"], b["role"], str((tw.cast["residents"] as Array).filter(func(r: Dictionary) -> bool: return CityDay.work_of(r, tw.ctx) == String(b["id"])).map(func(r: Dictionary) -> String:
			return "%s, %s, hand %s%s%s" % [r["name"], r.get("role", ""), str(tw.ctx["hand"].get(String(r["id"]))), ", at a stall" if (tw.ctx["sellers"] as Dictionary).has(String(r["id"])) else "", ", of the watch" if r.has("watch") else ""]))])
	shut = shut.filter(func(x: String) -> bool: return not before.has(x))
	DrillYard.planted = ""
	give(tw, shops, st())
	DrillYard.planted = "twice"
	var twice := _elsewhere(tw, yard, h)
	DrillYard.planted = ""
	_ok(elsewhere.is_empty() and shut.is_empty() and not twice.is_empty(), "DY3 %s: who drills is met there and nowhere else, and no open house is left alone by it" % nm, "%s %s; planted: %d met elsewhere" % [str(elsewhere.slice(0, 3)), str(shut.slice(0, 3)), twice.size()])

	# ---- DY4
	var walks := over_rail(tw, yard)
	_ok(int(walks[0]) > 0 and (walks[1] as Array).is_empty(), "DY4 %s: in and out by the gap in the rail" % nm, "%d walks; over the rail: %s" % [walks[0], str((walks[1] as Array).slice(0, 3))])

	# ---- DY5
	sc.sky(&"wet", mid * 60.0 - 200.0, true)
	var rain := yard_at(tw, mid)
	sc.sky(&"hard", mid * 60.0 - 200.0, true)
	var storm := yard_at(tw, mid)
	var guards := sc.roster_at(2.5 * 60.0).filter(func(x: Dictionary) -> bool: return sc.agent(x["key"]).r.has("watch") and x["phase"] != "indoors").size()
	sc.sky(&"", mid * 60.0 - 200.0, true)
	_ok((rain.get(DrillYard.LEAD, []) as Array).size() == 1 and storm.is_empty() and guards > 0, "DY5 %s: they drill in the rain and not in a cloudburst; the night's watch goes its round in both" % nm, "%d rows in rain, %d in a storm, %d of the watch out" % [rain.size(), storm.size(), guards])
	if cost:
		_cost(tw, shops, yard, mid)
	sc._sleep(tw)


func _elsewhere(tw: SettlementCrowd.Town, yard: Dictionary, h: int) -> Array:
	var out: Array = []
	for id: String in tw.ctx["drill"]["rows"]:
		if String(tw.ctx["parts"][int(tw.ctx["drill"]["rows"][id])]["row"]) == DrillYard.WATCH:
			continue
		var at := sc.whereabouts(int(tw.rec["settlement_id"]), id, h + 0.5)
		if at.is_empty() or String(at["kind"]) != "part" or bool(at["indoors"]) or (at["pos"] as Vector2).distance_to(yard["pos"]) > 8.0:
			out.append("%s %s" % [id, at.get("kind", "?")])
	return out


func _untended(tw: SettlementCrowd.Town, shops: Dictionary, h: int) -> Array:
	var out: Array = []
	var there := {}
	var staff := {}
	var res: Array = tw.cast["residents"]
	for ri in res.size():
		var wid := CityDay.work_of(res[ri], tw.ctx)
		if wid != "":
			staff[wid] = true
			if String(CityDay.hours_of_day(res[ri], ri, tw.ctx, tw.day)[h][0]) in ["work", "inside"]:
				there[wid] = true
	for bid: String in shops:
		if String(shops[bid]) in (CityDay._r("watch")["house_kinds"] as Array) and staff.has(bid) and CityDay.is_open(tw.ctx, tw.day, bid, h) and not there.has(bid):
			out.append("%s %s" % [shops[bid], bid])
	return out


func _cost(tw: SettlementCrowd.Town, shops: Dictionary, yard: Dictionary, mid: float) -> void:
	var p: Vector2 = yard["pos"]
	var eye := [Vector3(p.x, 0.0, p.y)]
	var dt := 1.0 / 30.0
	var ms := {}
	for turn in 6:
		for which: String in ["empty", ""]:
			DrillYard.planted = which
			give(tw, shops, st())
			var minute := mid * 60.0
			CityTest._set_clock(clock, minute)
			for _i in 90:
				sc.tick(dt, eye)
			var us: Array[int] = []
			for _i in 150:
				minute += dt * clock.time_scale / 60.0
				CityTest._set_clock(clock, minute)
				var t0 := Time.get_ticks_usec()
				sc.tick(dt, eye)
				us.append(Time.get_ticks_usec() - t0)
			us.sort()
			ms[which] = minf(float(ms.get(which, INF)), us[us.size() / 2] / 1000.0)
			ms[which + "_n"] = int(sc.counts["drawn"])
	DrillYard.planted = ""
	_ok(float(ms[""]) <= float(ms["empty"]) + 0.3, "DY6 the crowd's tick beside the yard at the hour", "%.2f ms with %d drawn, without the drill %.2f with %d; no bodies here, only the minds" % [ms[""], ms["_n"], ms["empty"], ms["empty_n"]])
