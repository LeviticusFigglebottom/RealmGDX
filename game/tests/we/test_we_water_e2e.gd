extends SceneTree
## Cloud WE, the river of the open country (docs/cloud/we/water.md), from New Journey with the country on, by the player's keys: W
## held at the water, jump at a bank, E at the horse, F5 and F9. The weather is the live sim's, run on by the valley's own clock.
##   WA1  low water: W held takes him over, and a little way down; he is told what the river is, once
##   WA2  low water: the horse swims it under him and climbs out on the other side
##   WA3  after two days of rain the same water stands higher where it is drawn and where it is asked, brown and twice as fast
##   WA4  in flood: W held carries him down much farther; he comes out alive on a bank; he is told what has him
##   WA5  in flood the horse will not go in, and says so once
##   WA6  who stands at the water's edge, or whose horse stands in it, when it rises gets out
##   WA7  F5 in the middle of the flood, F9: the river stands and pulls as it did, and he swims out
##   WA8  the bridge stands over the flood; Belorgard's river and pond are where they were
##   WA9  two dry days after it is low again
## Planted faults are marked (fault) beside the check that has to catch them.
##   REALM_REGION is set here. godot --headless --path game --script res://tests/we/test_we_water_e2e.gd      (some 4 min)

const LJ := preload("res://tests/life/life_journey.gd")
const RegionWater := preload("res://world/region/region_water.gd")
const SEED := 11
const OVER_S := 26.0

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _ticks(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "we_water", "old_empire", SEED)
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("WA0", false, "New Journey boots", String(j.get("error", "")))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		await _frames(20)
		await _story()
	Input.action_release(&"move_forward")
	Input.action_release(&"jump")
	await LJ.finish(self, j)
	print("WE WATER: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _weather_for(state: String, hours: int) -> void:
	v.session.set_weather_mode(state)
	for _i in ceili(float(hours) / 12.0):
		ValleyOrientation.pass_minutes(v, 720)
		await _frames(2)
	v.session.sync_weather_to_world("", -1, true)
	await _frames(20)
	for _i in 300:                          # the last of the rise is a slow one
		if absf(ValleyWeWater.of(v).level - WeatherActs.river01(v.session)) < 0.0001:
			break
		await physics_frame


func _depth(p: Vector3) -> float:
	var g := v.world.ground_y_at(p.x, p.z)
	var w := v.world.query_water_y(Vector3(p.x, g, p.z))
	return maxf(0.0, w - g) if is_finite(w) else 0.0


## A place on the river north of Belorgard to cross at: {mid, dir (downstream), side (across), near, far: dry ground by it}.
## With `hb`: where she can go straight over by her own answer, on the ground that stands there.
func _place(hb: HorseBody = null) -> Dictionary:
	var d := v.world.region.design
	for half: int in range((d._rx.size() - 2) * 4, 8, -1):
		@warning_ignore("integer_division")
		var i := half / 4
		var mid := Vector2(d._rx[i], d._rz[i]).lerp(Vector2(d._rx[i + 1], d._rz[i + 1]), float(half % 4) / 4.0)
		if mid.y > -330.0 or mid.y < -600.0:
			continue
		var fl := v.world.region.water_flow.at(mid.x, mid.y)
		var side := fl.normalized().orthogonal()
		var ends: Array[Vector3] = []
		for sg: float in [1.0, -1.0]:
			for k in range(4, 40):
				var q := mid + side * (sg * float(k) * 0.5)
				var h := d.sample_height(q.x, q.y)
				if h > d.water_at(mid.x, mid.y) + 0.5:
					ends.append(Vector3(q.x + side.x * sg * 1.5, 0.0, q.y + side.y * sg * 1.5))
					break
		if ends.size() == 2 and fl.length() > 0.8 and (hb == null or _straight(hb, ends[0], ends[1])):
			return {"mid": Vector3(mid.x, 0.0, mid.y), "dir": Vector3(fl.x, 0.0, fl.y).normalized(), "side": Vector3(side.x, 0.0, side.y), "near": ends[0], "far": ends[1]}
	return {}


func _straight(hb: HorseBody, a: Vector3, b: Vector3) -> bool:
	var d := (b - a).normalized()
	var was := hb.global_position
	var mode := hb.mode
	hb.mode = &"ridden"
	hb._wet_at = Vector2.INF
	var ok := true
	var n := int(a.distance_to(b) * 2.0)
	for k in n:
		var q := a + d * (float(k) * 0.5)
		hb.global_position = Vector3(q.x, hb.foot_y(q.x, q.z), q.z)
		if hb._blocked_along(d, 1.0) != &"":
			ok = false
			break
	hb.global_position = was
	hb.mode = mode
	return ok


func _set_down(p: Vector3, to: Vector3) -> void:
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	v.player_actor.vitals.stamina = 100.0
	LJ.stand(v, p, to)
	for _i in 1800:
		await physics_frame
		if not v.world.is_held(v.player_actor):
			break
	await _ticks(20)


func _look(d: Vector3) -> void:
	v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)


## W held toward `d` until he stands dry on the other side of `pl`, or on any bank once the river has had him (`any`), or `s` are up. At a bank
## that stops him he presses jump, as one does. {out, s, down: metres carried down the river, wet: most depth, at}
func _over(pl: Dictionary, d: Vector3, s: float, any := false) -> Dictionary:
	_look(d)
	var from := v.player_actor.global_position
	var wet := 0.0
	var t := 0
	var dry := 0
	var swam := false
	var jumping := false
	var last := from
	Input.action_press(&"move_forward")
	while float(t) / 60.0 < s:
		await physics_frame
		t += 1
		var p := v.player_actor.global_position
		if v.player_actor.carrier != null:
			p = (v.player_actor.carrier as Node3D).global_position
		wet = maxf(wet, _depth(p))
		swam = swam or _depth(p) > 1.0
		var across := (p - (pl["mid"] as Vector3)).dot(d)
		if _depth(p) < 0.05 and swam and (any or across > 0.0):
			dry += 1
			if dry > 12:
				break
		else:
			dry = 0
		if t % 30 == 0:
			var want_jump := v.player_actor.carrier == null and swam and Vector2(p.x - last.x, p.z - last.z).length() < 0.4 and _depth(p) > 0.05
			if want_jump != jumping:
				jumping = want_jump
				if jumping:
					Input.action_press(&"jump")
				else:
					Input.action_release(&"jump")
			last = p
	Input.action_release(&"move_forward")
	Input.action_release(&"jump")
	await _ticks(10)
	var at := v.player_actor.global_position
	return {"out": dry > 12, "s": float(t) / 60.0, "down": (at - from).dot(pl["dir"]), "wet": wet, "at": at.snappedf(0.1)}


func _story() -> void:
	var s := v.session
	var we := ValleyWeWater.of(v)
	var rg := v.world.region
	await _weather_for("clear", 48)
	var pl := _place()
	_gate("WA0", not pl.is_empty() and WeatherActs.river_state(s) == &"low", "a place to cross, low water", str(pl))
	if pl.is_empty():
		return
	var mid: Vector3 = pl["mid"]
	var near: Vector3 = pl["near"]
	var far: Vector3 = pl["far"]
	var on := (far - near).normalized()
	var pond := v.world.query_water_y(Vector3(-80.0, -3.0, 28.0))
	var home_river := v.world.query_water_y(Vector3(-82.0, 8.0, -200.0))
	await _set_down(near, far)
	we._state_said = ""
	we._told = {}
	we.said.clear()
	var low := await _over(pl, on, OVER_S)
	_gate("WA1", bool(low["out"]) and float(low["down"]) > 0.5 and float(low["down"]) < 16.0, "low water: he swims over, carried a little way down", str(low))
	_gate("WA1", we.said == [ValleyRoadTravel.word("river_low")] and not we.said[0].begins_with("river_"), "and he was told what the river is, once", str(we.said))
	var low_y := v.world.query_water_y(mid)
	var low_run := v.world.river_current(mid).length()
	# ---- the horse at low water
	var mounts := ValleyMounts.of(v)
	mounts.grant_horse(0)
	var hb := mounts.body(0)
	await _set_down(near, far)
	var ph := _place(hb)
	_gate("WA2", not ph.is_empty(), "a place where the banks let her go straight over", str(ph))
	if ph.is_empty():
		return
	var hn: Vector3 = ph["near"]
	var hon := ((ph["far"] as Vector3) - hn).normalized()
	await _set_down(hn, ph["far"])
	hb.place(hn, atan2(hon.x, hon.z))
	hb.mode = &"idle"
	await _ticks(5)
	var up := mounts.mount(0)
	var rode := await _over(ph, hon, OVER_S)
	_gate("WA2", bool(up["ok"]) and bool(rode["out"]) and float(rode["wet"]) > 1.1, "low water: the horse swims it under him", "%s %s refused %s" % [up, rode, hb.refusals])
	# ---- the flood
	mounts.dismount(0, true)
	await _weather_for("rain", 48)
	var hi_y := v.world.query_water_y(mid)
	var hi_quick := rg.river_quick
	var hi_run := v.world.river_current(mid).length()
	var mat := rg._water_mat
	var ways := WeatherActs.river_ways(WeatherActs.river01(s))
	_gate("WA3", WeatherActs.river_state(s) == &"flood" and absf(hi_y - low_y - float(ways["rise"])) < 0.002 and hi_y - low_y > 0.3 and absf(hi_run / low_run - hi_quick) < 0.02 and hi_quick > 1.6
		and is_equal_approx(float(mat.get_shader_parameter(&"rise")), hi_y - low_y) and float(mat.get_shader_parameter(&"quicker")) == hi_quick and float(mat.get_shader_parameter(&"silt")) > 0.9,
		"two days of rain: higher, faster and brown, in the water that is asked and in the one that is drawn",
		"%.2f m -> %.2f m, %.2f -> %.2f m/s" % [low_y, hi_y, low_run, hi_run])
	hb.place(near + (near - far).normalized() * 6.0, atan2(on.x, on.z))
	await _set_down(near, far)
	we.said.clear()
	we._told = {}
	we._state_said = ""
	var high := await _over(pl, on, OVER_S, true)
	_gate("WA4", bool(high["out"]) and absf(float(high["down"]) / float(low["down"]) - hi_quick) < 0.35 and v.player_actor.vitals.hp > 0.0 and not v.player_actor.is_down(),
		"in flood it carries him down as much farther as it runs faster, and he comes out alive", "%s, %d of %d hp" % [high, v.player_actor.vitals.hp, v.player_actor.vitals.max_hp])
	_gate("WA4", we.said == [ValleyRoadTravel.word("river_flood"), ValleyRoadTravel.word("river_carried")], "told of the flood at the bank, and in it what to do", str(we.said))
	s.swim.current_query = Callable()
	await _set_down(near, far)
	var still := await _over(pl, on, OVER_S, true)
	s.swim.current_query = v.world.river_current
	_gate("WA4", not (absf(float(still["down"]) / float(low["down"]) - hi_quick) < 0.35), "(fault) a flood that does not pull is caught", str(still))
	# ---- the horse in the flood
	await _set_down(hn, ph["far"])
	hb.place(hn, atan2(hon.x, hon.z))
	hb.refusals = {}
	we.said.clear()
	mounts.mount(0)
	var balk := await _over(ph, hon, 5.0)
	_gate("WA5", not bool(balk["out"]) and float(balk["wet"]) <= 1.1 and int(hb.refusals.get(&"water", 0)) > 0 and we.said.count(ValleyRoadTravel.word("river_horse_flood")) == 1,
		"in flood she balks at the edge and he is told why, once", "%s %s %s" % [balk, hb.refusals, we.said])
	hb.place(hn, atan2(hon.x, hon.z))
	var kept: Dictionary = WeatherActs.rules()["river"]
	WeatherActs.rules()["river"] = kept.merged({"flood": 2.0}, true)
	var bold := await _over(ph, hon, 5.0)
	WeatherActs.rules()["river"] = kept
	_gate("WA5", float(bold["wet"]) > 1.1, "(fault) a horse that is not told of the flood goes in", str(bold))
	mounts.dismount(0, true)
	# ---- it rises round them
	await _weather_for("clear", 60)
	_gate("WA9", WeatherActs.river_state(s) == &"low" and absf(v.world.query_water_y(mid) - low_y) < 0.08, "two dry days and it is low again", "%.2f" % WeatherActs.river01(s))
	var brink := near
	for k in 60:
		var q := near + on * (float(k) * 0.1)
		if _depth(q) > 0.3:
			brink = q
			break
	var ledge := near
	for k in 60:
		var q := near + on * (float(k) * 0.1)
		if _depth(q) > 0.8:
			ledge = q
			break
	hb.place(ledge, atan2(on.x, on.z))
	hb.mode = &"idle"
	await _set_down(brink, far)
	var was := _depth(v.player_actor.global_position)
	var hwas := _depth(hb.global_position)
	await _weather_for("rain", 48)
	await _ticks(60 * 8)
	_gate("WA6", hwas > 0.7 and _depth(hb.global_position) < 1.12, "the horse left standing in the river when it rose stands in no deeper water than she can", "%.2f m -> %.2f m at %s" % [hwas, _depth(hb.global_position), hb.global_position.snappedf(0.1)])
	var now := _depth(v.player_actor.global_position)
	var away: Variant = await _over(pl, -on, 14.0, true) if v.player_actor.is_swimming else await _walk_out(-on, 8.0)
	_gate("WA6", now > was + 0.2 and _depth(v.player_actor.global_position) < 0.05, "and he, who stood at its edge, walks out", "%.2f m -> %.2f m, %s" % [was, now, away])
	# ---- saved in the middle of it
	await _set_down(mid, far)
	await _ticks(30)
	var y0 := v.world.query_water_y(v.player_actor.global_position)
	var r0 := WeatherActs.river01(s)
	await LJ.press(self, v, &"quick_save")
	await _frames(60)
	s.weather_sim.ground_river_bps = 0
	we.on_loaded()
	_gate("WA7", rg.river_rise == 0.0, "(fault) a river that a load would not bring back is seen to be gone")
	var ch_was := s.chronicle.get_instance_id()
	await LJ.press(self, v, &"quick_load")
	for _i in 2400:
		await process_frame
		if v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch_was and v._ready_done and not v.world.is_held(v.player_actor):
			break
	await _ticks(20)
	s = v.session
	rg = v.world.region
	we = ValleyWeWater.of(v)
	var y1 := v.world.query_water_y(mid)
	_gate("WA7", absf(WeatherActs.river01(s) - r0) < 0.05 and absf(y1 - hi_y) < 0.05 and absf(rg.river_rise - float(WeatherActs.river_ways(we.level)["rise"])) < 0.001 and s.swim.current_query.is_valid(),
		"F9 in the flood: it stands and pulls as it did", "river %.2f was %.2f, water %.2f was %.2f" % [WeatherActs.river01(s), r0, y1, y0])
	var out := await _over(pl, on, OVER_S, true)
	_gate("WA7", bool(out["out"]) and v.player_actor.vitals.hp > 0.0, "and he swims out of it", str(out))
	# ---- the bridge and Belorgard
	var under := 9.0
	for bg: Dictionary in rg.design.bridges:
		var bp: Vector2 = bg["pos"]
		under = minf(under, float(bg["deck_y"]) - rg.design.water_at(bp.x, bp.y) - rg.river_up(bp.x, bp.y))
	_gate("WA8", under > 1.2, "the bridges stand over the flood", "%d, the lowest by %.2f m" % [rg.design.bridges.size(), under])
	_gate("WA8", v.world.query_water_y(Vector3(-80.0, -3.0, 28.0)) == pond and v.world.query_water_y(Vector3(-82.0, 8.0, -200.0)) == home_river
		and v.world.river_current(Vector3(-82.0, 8.0, -200.0)) == Vector3.ZERO, "Belorgard's water is where it was", "pond %.2f, river %.2f" % [pond, home_river])


func _walk_out(d: Vector3, s: float) -> String:
	_look(d)
	Input.action_press(&"move_forward")
	var t := 0
	while float(t) / 60.0 < s and _depth(v.player_actor.global_position) > 0.0:
		await physics_frame
		t += 1
	await _ticks(20)
	Input.action_release(&"move_forward")
	await _ticks(5)
	return "%.1f s on foot" % (float(t) / 60.0)
