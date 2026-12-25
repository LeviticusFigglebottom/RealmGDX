extends "res://world/region/tests/test_wide_journey.gd"
## Cloud W (FC, 25 December; the lead's order of 07:05 UTC): one measure of time for the road post and for one who rides himself.
## New Journey as it stands, seed 1; from home to the nearest town by the country's own road, by keys, on horseback.
##   OT1  the waystone's kilometres to every town are those of the road there, and its hours those of the ground
##   OT2  he rides there by keys, never stopped, and the clock the player sees has run a like time: he is there sooner than the
##        post would be, and not in less than half its hours
##   OT3  the trip itself runs the clock on by what its line said
##   OT5  the post's pace is her own trot on a road less a rest (mounts.json): 0.75 to 1 of it; planted: the old horse's 4.2 is not
##   OT4  planted: with the kilometres of the Chronicle's map the two are not alike
##   godot --headless --path game --script res://tests/w_travel/test_w_one_time_live.gd -- [seed=1]


func _run() -> void:
	var seed_v := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
	var j := await LJ.begin(self, "w_one_time", "old_empire", seed_v)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok(false, "OT0 New Journey lays the country", String(j.get("error", "")))
		quit(1)
		return
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0      # the staged encounters stay out of the way
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await _frames(20)
	var dz: RegionDesign = v.world.region.design
	var m := ValleyMounts.of(v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await _frames(60)
	var rr: Object = RR.new()                    # its shortest ways only; it never runs
	rr.set(&"v", v)
	var ways: Dictionary = rr.call(&"_ways", dz, "hub")
	var rt := ValleyRoadTravel.of(v)
	var said := PackedStringArray()
	var wrong := PackedStringArray()
	var pick := {}
	for d: Dictionary in rt.destinations(0):
		var pid := String(v.session.valley_map.hamlets[int(d["idx"])].get("plan_id", ""))
		var plan: Dictionary = d["plan"]
		var road_m := float((ways.get(pid, {}) as Dictionary).get("d", -1.0))
		said.append("%s %.1f km %.1f h (road %.0f m)" % [d["name"], plan["distance_km"], plan["travel_hours"], road_m])
		if int(plan["round_id"]) == 0 and absf(float(plan["distance_km"]) * 1000.0 - road_m) > 60.0:
			wrong.append(String(d["name"]))
		if road_m > 0.0 and (pick.is_empty() or road_m < float(pick["m"])):
			pick = {"m": road_m, "id": pid, "idx": int(d["idx"]), "sid": int(d["settlement_id"]), "hours": float(plan["dry_hours"]), "name": String(d["name"])}
	_ok(not pick.is_empty() and wrong.is_empty(), "OT1 the post's kilometres are the road's", "%s; wrong: %s" % ["; ".join(said), ", ".join(wrong)])
	if pick.is_empty():
		quit(1)
		return
	var her: Dictionary = DataRoot.load_json("ai/mounts.json")
	var trot := float(her["gaits"]["trot"]["speed"]) * float(her["ride"]["road_bonus"])
	var pace := float((DataRoot.load_json("travel/road_travel_live.json") as Dictionary)["way"]["ride_mps"])
	_ok(pace <= trot and pace >= trot * 0.75 and 4.2 < trot * 0.75, "OT5 the post reckons with the horse he has", "%.1f m/s, her trot on a road %.1f" % [pace, trot])
	var road: PackedVector2Array = RR._points(dz, ways[pick["id"]]["legs"])
	rr.free()
	var first := 0                                # past the basin's own lanes, as test_wide_journey: his start on the road is the harness's
	while first < road.size() - 1 and maxf(absf(road[first].x), absf(road[first].y)) < RegionDesign.HALF_B + 6.0:
		first += 1
	ValleyOrientation.pass_minutes(v, posmod(9 * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(20)
	var why := await _mount(m)
	LJ.stand(v, Vector3(road[first].x, 0, road[first].y), Vector3(road[first + 4].x, 0, road[first + 4].y))
	await _frames(40)
	var t0 := ValleyOrientation.visible_minute(v)
	var out := await _by_keys(road.slice(first))
	var took := (ValleyOrientation.visible_minute(v) - t0) / 60.0
	var whole := took * float(pick["m"]) / maxf(float(out["rode_m"]), 1.0)      # the yards of Belorgard's own lanes at the same pace
	_ok(m.is_mounted(0) and (out["stopped"] as Array).is_empty() and whole < float(pick["hours"]) and whole > float(pick["hours"]) * 0.5,
		"OT2 he rides to %s himself in a like time, and sooner" % pick["name"], "%.1f h for %.0f m, so %.1f h the whole way; the post %.1f h; %s %s" % [took, out["rode_m"], whole, pick["hours"], str(out), why])
	# planted: the Chronicle's kilometres again
	RoadWays.planted_blind = true
	var home := int(v.session.valley_map.hamlets[0]["settlement_id"])
	var old_km := v.session._road_km(home, int(pick["sid"]))
	RoadWays.planted_blind = false
	_ok(absf(old_km * 1000.0 - float(pick["m"])) > 1000.0, "OT4 planted: by the Chronicle's map it is another way", "%.1f km there, %.0f m on the ground" % [old_km, pick["m"]])
	# home again by the post
	if m.is_mounted(0):
		m.dismount(0)
	await _frames(60)
	var plan2 := v.session.plan_settlement_travel(0, home)
	var t1 := ValleyOrientation.visible_minute(v)
	var trip := rt.travel(0, 0)
	var ran := ValleyOrientation.visible_minute(v) - t1
	var want := roundi(float(plan2.get("travel_hours", 0.0)) * 60.0 / rt._pace_of(0, plan2))
	_ok(bool(trip.get("ok", false)) and absi(ran - want) <= 5, "OT3 the post's trip home runs the clock on by what it said", "%d min, said %d" % [ran, want])
	print("ONE TIME: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
