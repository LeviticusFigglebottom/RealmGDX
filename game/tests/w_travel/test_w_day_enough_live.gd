extends "res://world/region/tests/test_wide_journey.gd"
## Cloud W (the lead, 25 December): does a day still hold enough? New Journey, seed 1, the middle of a summer: from the hour he wakes, on
## horseback by keys to the second nearest place of the country, a letter to somebody there, and home again, by the clock the player sees.
## test_w_day_enough_winter_live.gd plays the same in the middle of winter, and the night he stays.
##   DE0  the season's middle day; the second nearest place has a road
##   DE1  he rides there by keys, never stopped, and is there while people are about
##   DE2  the letter is brought by keys (E, the row of the talk), and paid: the minutes an errand takes
##   DE3  the road post there says when he would be home, and says "after dark" exactly when the sun would be down
##   DE4  he rides home by keys and is there before the sun is down
##   DE5  (winter) at half past five the post there says that it would be after dark, by E at the stone
##   DE6  (winter) he stays: people at the inn's table, a bed he can pay from the letter, and he wakes at the game's own hour
##   DE7  planted: the post as it was (ValleyRoadTravel.planted_no_dark) says nothing of the dark, and DE5's reading catches it
## By the harness: the season's middle (the days go by), the horse, the notice (hung for that place), the step into the saddle and onto the road's end.
##   godot --headless --path game --script res://tests/w_travel/test_w_day_enough_live.gd -- [seed=1]

const TD := preload("res://tests/townlife/town_drive.gd")
const PL := preload("res://tests/hamlets/hamlet_play_lib.gd")

var season := "summer"
var p: Variant = null
var D: Variant = null
var rt: ValleyRoadTravel = null
var to := {}                    # his row in the roster, with its index
var rec := {}                   # its record in the country's plan


func _hour() -> float:
	return posmod(ValleyOrientation.visible_minute(v), 1440) / 60.0


static func _clock(h: float) -> String:
	return "%02d:%02d" % [int(h), int(fposmod(h, 1.0) * 60.0)]


func _to_hour(h: float) -> void:
	ValleyOrientation.pass_minutes(v, posmod(roundi(h * 60.0) - ValleyOrientation.visible_minute(v), 1440))
	await _frames(30)


static func _dark(h: float) -> bool:
	return AtmosphereRig.sun_altitude_deg_for(h) <= 0.0


## Whether a line of the post says that he would arrive after dark, in the words of the data.
static func _warns(line: String) -> bool:
	return line.contains(String((ValleyRoadTravel.cfg("words") as Dictionary)["trip_arrive_dark"]).get_slice("{clock}", 1))


func _day_of_season() -> int:
	var ws := v.session.weather_sim
	var d := ws.current_tick / 1440
	var n := 0
	while n < 200 and ws.season_on_day(d - n - 1) == ws.season_on_day(d):
		n += 1
	return n


func _boot(sd: int) -> bool:
	OS.set_environment("REALM_REGION", "1")
	D = TD.new(self, "w_day_enough_" + season)
	var info: Dictionary = await D.boot("", sd, {"time.start_season": season, "travel.encounter_rate": 0.0})
	v = D.v
	if v == null or v.world == null or v.world.region == null:
		_ok(false, "DE0 New Journey lays the country", str(info))
		return false
	p = PL.new(self, "w_day_enough")
	p.v = v
	p.launcher = D.launcher
	v.world.arrival_timeout_s = 300.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await _frames(20)
	rt = ValleyRoadTravel.of(v)
	var t0 := Time.get_ticks_msec()
	while _day_of_season() < 45 and v.session.weather_sim.season_on_day(v.session.weather_sim.current_tick / 1440) == season:
		ValleyOrientation.pass_minutes(v, 1440)
		await _frames(2)
	await _to_hour(ValleyOrientation.WAKE_HOUR)
	await p.close_all()
	print("NOTE day %d of the %s, %s, %d ms for the days; snow %d mud %d of 10000, sky %s" % [_day_of_season(), v.session.weather_sim.season, _clock(_hour()), Time.get_ticks_msec() - t0,
		v.session.weather_sim.ground_snow_bps, v.session.weather_sim.ground_soak_bps, v.session.weather_sim.weather_state])
	return v.session.weather_sim.season.to_lower() == season


## The points of the road from home to it, past Belorgard's own lanes, and the whole length of the way.
func _road() -> Array:
	var rr: Object = RR.new()                    # its shortest ways only; it never runs
	rr.set(&"v", v)
	var way: Dictionary = (rr.call(&"_ways", v.world.region.design, "hub") as Dictionary).get(String(to["plan_id"]), {})
	var pts: PackedVector2Array = RR._points(v.world.region.design, way["legs"]) if not way.is_empty() else PackedVector2Array()
	rr.free()
	var first := 0
	while first < pts.size() - 1 and maxf(absf(pts[first].x), absf(pts[first].y)) < RegionDesign.HALF_B + 6.0:
		first += 1
	return [pts.slice(first), float(way.get("d", -1.0))]


## Along `pts` on horseback by keys. {ok, h: the hours of the whole way at this pace, said}: the yards inside Belorgard are passed at the end or
## the start by the clock alone, so that what he does next is done at the hour he would do it.
func _ride(pts: PackedVector2Array, way_m: float) -> Dictionary:
	var m := ValleyMounts.of(v)
	var why := await _mount(m)
	LJ.stand(v, Vector3(pts[0].x, 0, pts[0].y), Vector3(pts[4].x, 0, pts[4].y))
	await _frames(40)
	var t0 := ValleyOrientation.visible_minute(v)
	var out := await _by_keys(pts)
	var took := ValleyOrientation.visible_minute(v) - t0
	var whole := roundi(took * way_m / maxf(float(out["rode_m"]), 1.0))
	if whole > took:
		ValleyOrientation.pass_minutes(v, whole - took)
	var on := m.is_mounted(0)
	if on:
		m.dismount(0)
	await _frames(60)
	return {"ok": on and (out["stopped"] as Array).is_empty(), "h": whole / 60.0, "said": "%.0f m ridden of %.0f, %d min on the clock; %s %s" % [out["rode_m"], way_m, took, str(out), why]}


## A letter from the board for somebody of that place: hung by the harness, taken by the board's own call.
func _letter() -> Dictionary:
	var b := ValleyHamlets.book(v)
	var ctx := ValleyHamlets.of(v).context(v, String(to["plan_id"]))
	var n := int(b.posts(0)["n"])
	b._post_errand(0, [ctx], {String(to["plan_id"]): "north"}, ValleyHamlets.today(v), v.session.world_seed, n)
	var e: Dictionary = b.errands(0).back() if not b.errands(0).is_empty() else {}
	if not e.is_empty():
		v.session.quest_board.accept(0, HamletBook.QUEST + String(e["id"]))
	return e


## Up to the town's road post, E, and what its line for home says.
func _read_post() -> String:
	var post := rt.town_post(int(to["idx"]))
	var use: Vector3 = post["use"]
	LJ.stand(v, use + Vector3(use.x - (post["pos"] as Vector3).x, 0, use.z - (post["pos"] as Vector3).z).normalized() * 3.0)
	await _frames(20)
	await p.walk_keys(use, 0.6, 20.0)
	p.look_at(post["pos"])
	await _frames(20)
	await p.key(KEY_E)
	await _frames(10)
	var line := ""
	for c: Dictionary in p.card_spec().get("choices", []):
		if String(c["id"]) == ValleyRoadTravel.TRIP_PREFIX + "0":
			line = String(c["text"]) + " " + String(c["hint"])
	if line == "":
		line = "no line: prompt \"%s\", card %s" % [p.prompt(), p.card_line()]
	await p.close_all()
	await _frames(10)
	return line


func _run() -> void:
	var seed_v := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
	if not await _boot(seed_v):
		quit(1)
		return
	var dests := rt.destinations(0)
	dests.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["plan"]["distance_km"]) < float(b["plan"]["distance_km"]))
	to = (v.session.valley_map.hamlets[int(dests[1]["idx"])] as Dictionary).duplicate()
	to["idx"] = int(dests[1]["idx"])
	for r: Dictionary in v.world.region.design.settlement_recs:
		if String(r["hamlet_id"]) == String(to["plan_id"]):
			rec = r
	var m := ValleyMounts.of(v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await _frames(60)
	var way := _road()
	var pts: PackedVector2Array = way[0]
	var plan := v.session.plan_settlement_travel(0, int(to["settlement_id"]))
	var e := _letter()
	_ok(pts.size() > 10 and not e.is_empty(), "DE0 the middle of the %s; %s is the second nearest place" % [season, to["name"]], "%s, tier %s, %.1f km, the post says %.1f h (%.1f dry)%s; a letter for %s, %d copper" % [
		rec.get("biome", ""), rec.get("tier", ""), plan["distance_km"], plan["travel_hours"], plan["dry_hours"], plan["slow_why"], e.get("name", "nobody"), int(e.get("pay", 0))])
	if pts.size() <= 10 or e.is_empty():
		quit(1)
		return
	var woke := _hour()
	# ---- there
	var out := await _ride(pts, way[1])
	var there := _hour()
	_ok(bool(out["ok"]) and there > woke and there < 18.0, "DE1 he rides to %s in %.1f h and is there at %s" % [to["name"], out["h"], _clock(there)], out["said"])
	# ---- the letter
	var purse: int = p.purse()
	var said := ""
	var where: Dictionary = ValleyHamlets.quest_at(v, 0, HamletBook.QUEST + String(e["id"])).get("at", {})
	var legs := PackedStringArray()                  # how near he came, and by when: a walk that ran to its end of time is the driver's, not the errand's
	legs.append("%.0f m from the door at %s" % [await p.travel(where.get("pos", Vector3(rec["pos"].x, 0, rec["pos"].y)), 6.0, 90.0), _clock(_hour())])
	if await p.talk_with(String(e["key"])):
		said = await p.say(ValleyHamlets.ERRAND + String(e["id"]))
	legs.append("spoken to at " + _clock(_hour()))
	if p.rows().has("farewell"):
		await p.say("farewell")
	await p.close_all()
	var c := Vector3(pts[-1].x, 0, pts[-1].y)
	legs.append("%.0f m from his horse at %s" % [await p.travel(c, 14.0, 90.0), _clock(_hour())])
	var errand := _hour() - there
	_ok(said != "" and p.purse() == purse + int(e["pay"]), "DE2 the letter is brought and paid: %d minutes, and back at his horse" % roundi(errand * 60.0), "%s; %d copper; %s" % [", ".join(legs), p.purse() - purse, said.left(160)])
	# ---- the post
	var now := _hour()
	var home_plan := v.session.plan_settlement_travel(0, int(v.session.valley_map.hamlets[0]["settlement_id"]))
	var line := await _read_post()
	var by_post := fposmod(now + float(home_plan["travel_hours"]), 24.0)
	_ok(line.contains("You would be there") and _warns(line) == _dark(by_post), "DE3 at %s the road post says when he would be home, and is right about the dark" % _clock(now), line)
	# ---- home
	pts.reverse()
	var back := await _ride(pts, way[1])
	var home := _hour()
	_ok(bool(back["ok"]) and home > there and not _dark(home), "DE4 he rides home in %.1f h and is there at %s, before the sun is down" % [back["h"], _clock(home)], back["said"])
	print("DAY | seed %d | %s | wakes %s | there %.1f h | errand %d min | back %.1f h | home at %s | sun down 19:00" % [seed_v, season, _clock(woke), out["h"], roundi(errand * 60.0), back["h"], _clock(home)])
	await _more(int(e["pay"]))
	print("DAY ENOUGH: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


## What the winter's test plays after it.
func _more(_pay: int) -> void:
	pass
