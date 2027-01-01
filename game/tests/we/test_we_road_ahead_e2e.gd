extends SceneTree
## Cloud WE, the road ahead in this weather, by the player's keys from New Journey in the open country (docs/cloud/we/road_ahead.md).
##   RA1  on a road some way before a land whose ways are bad: he is told what lies there and what he can do, before he is in it, once
##   RA4  he waits as long as he was told: the road is good and nobody speaks of it. (fault) three hours less and it is not
##   RA2  F9 to before the waiting: the same road, the same words
##   RA3  W: he goes on along the road, and what he was told of lies under his feet; nothing barred the way
##   RA5  (fault) with the weather's consequences at 0 the same road has no word
##   RA6  two days of rain: before a river in flood he is told where the next bridge is, and it is there; looking the other way, nothing
##   RA7  a traveller who comes from bad ground says so when he is asked (E's card); one who comes along a good road does not
## REALM_REGION is set here. Run: godot --headless --path game --script res://tests/we/test_we_road_ahead_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")
const RegionWater := preload("res://world/region/region_water.gd")
const SEED := 15

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1100.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog: past 1100 s")
		quit(2))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _until(cond: Callable, limit_s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) < limit_s * 1000.0:
		if bool(cond.call()):
			return true
		await _frames(4)
	return bool(cond.call())


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "we_road_ahead", "old_empire", SEED)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("RA0", false, "New Journey boots with the country on", String(j.get("error", "")))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		await _frames(20)
		await _story()
		await _river()
		await _traveller()
	await LJ.finish(self, j)
	print("WE ROAD AHEAD JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _sky() -> ValleyOpenSky:
	return ValleyOpenSky.of(v)


func _pass_h(h: float) -> void:
	ValleyOrientation.pass_minutes(v, int(h * 60.0))
	await _frames(3)
	v.apply_live_weather_to_scene()


## A place on a road from which a bad stretch lies `lo` to `hi` metres on: {p, dir, a} or {}. Good ground under him, no river.
func _spot(lo: float, hi: float, tight := false) -> Dictionary:
	var ra := _sky().road
	var n := ra.net_for(v)
	var bad := ra.bad_of(v.session)
	var lands := {}
	for l in n.land:
		lands[l] = bad.call(l)
	if lands.values().all(func(k: StringName) -> bool: return not (k in [WeRoadAhead.SNOW, WeRoadAhead.MUD, WeRoadAhead.CLAY])):
		return {}
	var home := v.session.weather_sim.surface_land()
	for p in n.land.size():
		var at := n.star.get_point_position(p)
		if StringName(lands[n.land[p]]) != WeRoadAhead.NONE or n.town[p] >= 0 or maxf(absf(at.x), absf(at.y)) < 300.0 or maxf(absf(at.x), absf(at.y)) > v.world.region.design.half - 90.0 or n.land[p] == home:
			continue
		for q: int in n.star.get_point_connections(p):
			var dir := (n.star.get_point_position(q) - at).normalized()
			var s := WeRoadAhead.stretch(n, WeRoadAhead.along(n, at, dir), bad)
			if s.is_empty() or float(s["m"]) < lo or float(s["m"]) > hi or not (s["kind"] in [WeRoadAhead.SNOW, WeRoadAhead.MUD, WeRoadAhead.CLAY]):
				continue
			var over := WeRoadAhead.over_in_h(v.session.weather_sim, String(s["land"]), s["kind"])
			if tight and (over < 5.0 or over > 60.0):
				continue
			return {"p": at, "dir": dir, "a": s, "over": over}
	return {}


func _stand(p: Vector2, dir: Vector2) -> void:
	var at := Vector3(p.x, 0.0, p.y)
	LJ.stand(v, at, at + Vector3(dir.x, 0.0, dir.y) * 5.0)
	await _until(func() -> bool: return not v.world.is_held(v.player_actor), 60.0)
	_face(dir)
	await _frames(20)


func _face(dir: Vector2) -> void:
	LJ.face(v, v.player_actor.global_position + Vector3(dir.x, 0.0, dir.y) * 5.0)
	v.player_ctrl.cam_yaw = atan2(-dir.x, -dir.y)


func _heard(o: ValleyOpenSky, t: String) -> bool:
	return await _until(func() -> bool:
		o._quiet = 0.0                       # HARNESS: the nine seconds between two signs are not waited out
		return o.said.has(t), 40.0)


func _story() -> void:
	var o := _sky()
	var ra := o.road
	var sp := {}
	for _i in 160:                           # the clock is run on, half a day at a time, till some road goes into bad ground and out of it again
		sp = _spot(60.0, 150.0, true)
		if not sp.is_empty():
			break
		await _pass_h(12.0)
	_gate("RA0", not sp.is_empty(), "a road that goes from good ground into bad", "day %d: %s, over in %s h" % [v.session.weather_sim.day, str(sp.get("a", {})).left(120), str(sp.get("over"))])
	if sp.is_empty():
		return
	o.said.clear()
	o._told.clear()
	o._picture_at = -INF                 # and that he was shown a sky a moment ago (they stand four minutes apart)
	await _stand(sp["p"], sp["dir"])
	var n := ra.net_for(v)
	var p2 := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
	var now := ra.before(v.session, n, p2, sp["dir"])
	var want := ra.tell(v, n, now, p2) if not now.is_empty() else "?"
	var kind := String((sp["a"] as Dictionary)["kind"])
	var opening := String((ValleyRoadAhead.words()["lies"] as Dictionary)[kind]).get_slice("{", 0)
	await _until(func() -> bool:
		o._quiet = 0.0
		return o.said.any(func(t: String) -> bool: return t.begins_with(opening)), 40.0)
	await _frames(300)
	var said := o.said.filter(func(t: String) -> bool: return t.begins_with(opening))
	var land := String((sp["a"] as Dictionary)["land"])
	var here := v.world.region.design.biome_at(p2.x, p2.y)
	_gate("RA1", said.size() == 1 and here != land, "he is told of it once, before he is in it", "%s | reckoned: %s | %s" % [str(o.said), want, here])
	_gate("RA1", said.size() == 1 and (String(said[0]).length() > opening.length() + 40) and not String(said[0]).contains("{"), "and what he can do about it", "%.1f ms the longest look" % ra.look_ms)
	# ---- he waits the time out, where he stands
	await LJ.press(self, v, &"quick_save")
	await _frames(40)
	var over := float(sp["over"])
	_gate("RA5", not ra.before(v.session, n, p2, sp["dir"]).is_empty(), "the word stands")
	v.session.weather_sim.knob_consequences = 0.0
	_gate("RA5", ra.before(v.session, n, p2, sp["dir"]).is_empty(), "(fault) with the weather harmless there is none")
	v.session.weather_sim.knob_consequences = 1.0
	await _pass_h(over - 3.0)
	_gate("RA4", String(WeRoadAhead.trouble(v.session.weather_sim, land)) == kind, "(fault) three hours too soon it still lies there", kind)
	await _pass_h(5.0)
	var still := ra.before(v.session, n, p2, sp["dir"])
	_gate("RA4", WeRoadAhead.trouble(v.session.weather_sim, land) == WeRoadAhead.NONE and String(still.get("land", "")) != land, "he waited as long as he was told: the road is good, and nothing is said of it", "%.1f h, ground %s" % [over, str(v.session.weather_sim.ground_seen(land))])
	# ---- F9 to before it
	var ch := v.session.chronicle.get_instance_id()
	await LJ.press(self, v, &"quick_load")
	for _i in 2400:
		await process_frame
		if v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch and v._ready_done and not v.world.is_held(v.player_actor):
			break
	await _frames(40)
	o = _sky()
	ra = o.road
	o.said.clear()
	_face(sp["dir"])
	var again := await _heard(o, String(said[0]) if not said.is_empty() else "?")
	_gate("RA2", again, "after F9 the same words", str(o.said))
	# ---- on along the road
	var a := v.player_actor
	var path := WeRoadAhead.along(ra.net_for(v), Vector2(a.global_position.x, a.global_position.z), sp["dir"])
	var into := int(WeRoadAhead.stretch(ra.net_for(v), path, ra.bad_of(v.session)).get("i", 0)) + 3
	_gate("RA2", into > 3, "and the same stretch before him", str(into))
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var came := true
	for k in range(1, mini(into, path.size())):
		var to := ra.net.star.get_point_position(path[k])
		var steps := 0
		while Vector2(a.global_position.x, a.global_position.z).distance_to(to) > 2.5 and steps < 900:
			var d := to - Vector2(a.global_position.x, a.global_position.z)
			v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
			await physics_frame
			steps += 1
		if steps >= 900:
			came = false
			break
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	await _until(func() -> bool: return v.session.weather_sim.surface_land() == land, 20.0)
	var ws := v.session.weather_sim
	var under := WeRoadAhead.trouble(ws, ws.surface_land())
	_gate("RA3", came and ws.surface_land() == land and String(under) == kind, "he walks into it, and it is as he was told", "%s: %s, snow %.2f mud %.2f" % [ws.surface_land(), under, WeatherActs.snow01(ws), WeatherActs.mud01(ws)])


func _river() -> void:
	v.set_live_weather("rain")
	await _pass_h(30.0)
	await _pass_h(24.0)
	var o := _sky()
	var ra := o.road
	var d := v.world.region.design
	var n := ra.net_for(v)
	_gate("RA6", WeatherActs.river_state(v.session) == &"flood", "two days of rain: the river is in flood", "%.2f" % WeatherActs.river01(v.session))
	var at := Vector2.INF
	var dir := Vector2.ZERO
	for i in range(3, d._rx.size() - 3, 2):
		var c := Vector2(d._rx[i], d._rz[i])
		if maxf(absf(c.x), absf(c.y)) > d.half - 120.0 or maxf(absf(c.x), absf(c.y)) < 420.0 or WeRoadAhead.bridge_near(n, c).distance_to(c) < 120.0:
			continue
		var side := (Vector2(d._rx[i + 1], d._rz[i + 1]) - c).normalized().orthogonal()
		for sg: float in [1.0, -1.0]:
			var p := c + side * sg * 55.0
			var w := ra.river_before(v, n, p, -side * sg)
			if d.water_at(p.x, p.y) < -900.0 and v.world.hamlet_containing(Vector3(p.x, 0.0, p.y)) < 0 and not w.is_empty() and d.woods(p.x, p.y) < 0.4:
				at = p
				dir = -side * sg
		if at.is_finite():
			break
	_gate("RA6", at.is_finite(), "a bank of the country's river with no bridge by it", str(at))
	if not at.is_finite():
		return
	await _stand(at, dir)
	o.said.clear()
	o._told.clear()
	o._picture_at = -INF                 # and that he was shown a sky a moment ago (they stand four minutes apart)
	var open := String((ValleyRoadAhead.words()["river"] as Dictionary)["flood"])
	var told := await _until(func() -> bool:
		o._quiet = 0.0
		return o.said.any(func(t: String) -> bool: return t.begins_with(open)), 40.0)
	var b := WeRoadAhead.bridge_near(n, at)
	var real := d.bridges.any(func(g: Dictionary) -> bool: return (g["pos"] as Vector2).distance_to(b) < 1.0) or b == ValleyLandscapeBuilder.BRIDGE_CENTER
	var line := String(o.said.filter(func(t: String) -> bool: return t.begins_with(open))[0]) if told else ""
	_gate("RA6", told and real and line.contains(ValleyRoadAhead.compass(Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z), b) + "."), "he is told of it from %.0f m off, and where the next bridge is" % float(ra.river.get("m", -1.0)), line)
	_gate("RA6", ra.river_before(v, n, at, -dir).is_empty(), "(fault) walking away from it nothing is said")
	v.set_live_weather("auto")


## Somebody on some road who has bad ground behind him, and somebody who has not, asked by the card.
func _traveller() -> void:
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	var ra := _sky().road
	var found := {}
	var plain := {}
	for _i in 60:
		if WeatherActs.shelter(v.session) == &"":
			for p: Dictionary in rl.parties_near(v, Vector3.ZERO, 3000.0):
				if String(p["state"]) != "moving" or not bool(rl.roads(v)[String(p["road"])].get("region", false)):
					continue
				var pp := Vector2((p["pos"] as Vector3).x, (p["pos"] as Vector3).z)
				var t := ra.says_from(v, ra.net_for(v), pp, ValleyRoadAhead.back_dir(rl.roads(v)[String(p["road"])], float(p["s"]), float(p["heading"])))
				if t != "" and found.is_empty():
					found = p
				elif t == "" and plain.is_empty():
					plain = p
		if not found.is_empty():
			break
		plain = {}
		await _pass_h(5.0)
	_gate("RA7", not found.is_empty(), "somebody comes along a road from bad ground", str(found.get("kind", "")))
	if found.is_empty():
		return
	var sid := String(found["sid"])
	LJ.stand(v, (found["pos"] as Vector3) + Vector3(2.0, 0.0, 0.0), found["pos"])
	await _until(func() -> bool: return not v.world.is_held(v.player_actor), 60.0)
	var met := await _until(func() -> bool: return not rl.party(sid).is_empty(), 20.0)
	if not met:
		_gate("RA7", false, "he is met", sid)
		return
	rl.open_card(v, rl.party(sid))
	await _frames(4)
	var pressed := LJ.press_card(v, "sky")
	await _frames(4)
	var text := String(rl.last_outcome.get("text", ""))
	var says: Dictionary = ValleyRoadAhead.words()["says"]
	_gate("RA7", pressed and says.values().any(func(w: Variant) -> bool: return text.contains(String(w).get_slice("{", 0))), "asked, he tells how the road is that he has come along", text)
	LJ.press_card(v, "leave")
	if not plain.is_empty():
		var t2 := ValleyRoadAhead.says(v, 987654321)
		_gate("RA7", t2 == "", "(fault) one who is not of the road says nothing of it", t2)
