extends SceneTree
## The far city as a player has it: New Journey, home to the city on horseback by the plan's own roads and in at its gate, its people by
## day, the quick save's key there, the quick load's, the same country to the bit, and out of the gate again for home.
##   WJ0  New Journey lays the wide country, from the plan the menu began while he made his character
##   WJ1  town and city are places of this journey (roster, names, tiers) and there is a road to the city
##   WJ2  the keys take him from home onto the road
##   WJ3  the last KEYS_M to the city and through its gate by keys, never stopped, never held out of a city that is not there yet
##   WJ4  he stands in the city: its name, its prices' place, its people out of doors at eleven in the morning
##   WJ5  saved and loaded by keys: his place, the country's plan and the houses round him are the same
##   WJ6  by keys out of the gate and on the road home (whole=1: the whole way there and the whole way back by keys, some 35 minutes)
##   WJ7  planted: the save read as one from before the wide country opens the near one
## The road between is ridden STEP_M a physics frame (as test_region_ride does), held where the ground is not up; `whole=1` rides all of
## it by keys. The horse is given and mounted by the harness (test_valley_mounts has the stable).
##   REALM_REGION=1 godot --headless --path game --script res://world/region/tests/test_wide_journey.gd -- [preset=old_empire] [seed=1] [whole=1]

const LJ := preload("res://tests/life/life_journey.gd")
const RR := preload("res://tests/roadlife/test_region_ride.gd")
const Ways := preload("res://world/region/tests/test_ways_ridden.gd")
const Shelf := preload("res://world/region/region_plan_shelf.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")
const KEYS_M := 320.0
const HOLD_MAX_MS := 300000
const GALLOP_MPS := 18.1               # the fastest horse on a road (test_no_unseen_wall)

var passed := 0
var failed := 0
var v: LivingValley = null
var stops: Array = []


var _near_since := 0


func _ok(c: bool, what: String, detail := "") -> void:
	passed += 1 if c else 0
	failed += 0 if c else 1
	print("%s %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else "  [" + detail + "]"])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _press(action: StringName) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			for down: bool in [true, false]:
				var k := (ev as InputEventKey).duplicate() as InputEventKey
				k.pressed = down
				root.push_input(k)
				await _frames(2)
			return


func _at() -> Vector2:
	return Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)


func _look(to: Vector2) -> void:
	var d := to - _at()
	if v.player_ctrl != null and d.length() > 0.01:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, Vector3(to.x, 0, to.y))


## Along `pts` with W and Shift held, the lens on the road ahead. {rode_m, s, held_ms, stopped}: stopped where the road's next point came
## no nearer for eight seconds while nothing held him.
func _by_keys(pts: PackedVector2Array) -> Dictionary:
	var out := {"rode_m": 0.0, "held_ms": 0, "stopped": []}
	var i := 0
	var best := INF
	var best_t := Time.get_ticks_msec()
	var last := _at()
	var last_t := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while i < pts.size() - 1:
		while i < pts.size() - 1 and _at().distance_to(pts[i]) < 5.0:
			i += 1
			best = INF
		for k in range(mini(i + 4, pts.size() - 1), i, -1):      # past it at a canter, with few frames: on to the next, not round and round this one
			if _at().distance_to(pts[k]) <= _at().distance_to(pts[i]):
				i = k
				best = INF
				break
		if not Input.is_action_pressed(&"move_forward"):      # the card over a hold lets go of every key when it goes (LoadingVeil): he presses again
			out["pressed_again"] = int(out.get("pressed_again", 0)) + 1
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
		_look(pts[i])
		await process_frame
		var now := Time.get_ticks_msec()
		if v.world.is_held(v.player_actor):
			out["held_ms"] = int(out["held_ms"]) + now - last_t
			best_t = now
		last_t = now
		out["rode_m"] = float(out["rode_m"]) + _at().distance_to(last)
		last = _at()
		if last.distance_to(pts[i]) < best - 0.2:
			best = last.distance_to(pts[i])
			best_t = now
		var hb := ValleyMounts.of(v).body(0)
		if now - best_t > 2500 and int(out.get("reined_back", 0)) < 2 and hb != null and is_instance_valid(hb) and hb.refusal == &"wall":
			out["reined_back"] = int(out.get("reined_back", 0)) + 1       # turned into a stall on a full square: a step back, as anyone does, and no more than twice
			Input.action_release(&"move_forward")
			Input.action_release(&"sprint")
			Input.action_press(&"move_back")
			await _frames(75)
			Input.action_release(&"move_back")
			await _frames(5)
			best = INF
			best_t = Time.get_ticks_msec()
			last_t = best_t
			continue
		if v._is_any_modal_open() or now - best_t > 8000:
			(out["stopped"] as Array).append("%s, %d m along: %s" % [str(last.round()), int(out["rode_m"]), "a page is open" if v._is_any_modal_open() else _before(pts[i])])
			if (out["stopped"] as Array).size() > 3:
				break
			if v._is_any_modal_open():
				await _press(&"ui_cancel")
			i = mini(i + 3, pts.size() - 1)
			best = INF
			best_t = now
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	return out


## What stands within three metres before him, towards `to`: the bodies a box of a horse's bulk strikes, and where.
func _before(to: Vector2) -> String:
	var a := v.player_actor
	var dir := (to - _at()).normalized()
	var said := PackedStringArray()
	for h: float in [0.4, 1.0, 1.8]:
		var from := a.global_position + Vector3(0, h, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(dir.x, 0, dir.y) * 3.0)
		q.exclude = [a.get_rid()]
		var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			said.append("%.1f m up: %s at %s" % [h, Ways._what(hit, _at()), str((hit["position"] as Vector3).snappedf(0.1))])
	var near := ""
	for st: Dictionary in v.world.region.design.sites:
		for part: Dictionary in st.get("parts", []):
			var pp: Variant = part.get("pos")
			var p2: Vector2 = Vector2((pp as Vector3).x, (pp as Vector3).z) if pp is Vector3 else (pp if pp is Vector2 else Vector2.INF)
			if p2.distance_to(_at() + dir * 2.0) < 6.0:
				near += " %s %.1f m;" % [part.get("type", part.get("id", "?")), p2.distance_to(_at())]
	var fence := ""
	for run: RegionPager.SiteRun in v.world.region.site_runs:
		if run.fence != null and run.rect.grow(2.0).has_point(_at() + dir * 2.0):
			var grown := run.keys.filter(func(k: String) -> bool: return int(v.world.region._key_state.get(k, 0)) == 3).size()
			fence += " a quarter not there yet: %d of its %d kinds ready, site state %d, %d steps waiting;" % [grown, run.keys.size(), run.state, v.world.region._misc_steps.size()]
	var hb := ValleyMounts.of(v).body(0)
	if hb != null and is_instance_valid(hb):
		fence += " horse %s %s at %.1f m/s, %.1f m from him, refuses %s %s;" % [hb.mode, hb.gait, hb.speed, hb.global_position.distance_to(a.global_position), hb.refusal, str(hb.refusals)]
	return fence + "%s | near:%s | towards %s" % ["; ".join(said) if not said.is_empty() else "nothing", near.left(300), str(to.round())]


## Along `pts` a step a physics frame; false when the ground never came.
func _along(pts: PackedVector2Array) -> bool:
	for i in pts.size():
		LJ.stand(v, Vector3(pts[i].x, 0, pts[i].y), Vector3(pts[mini(i + 1, pts.size() - 1)].x, 0, pts[mini(i + 1, pts.size() - 1)].y))
		await physics_frame
		var rg := v.world.region
		if _near_since == 0 and (pts.size() - i) * RR.STEP_M + KEYS_M <= rg.load_m + rg.HOLD_MORE_M + rg.AHEAD_M:
			_near_since = Time.get_ticks_msec()
		var t0 := Time.get_ticks_msec()
		while v.world.is_held(v.player_actor):
			if Time.get_ticks_msec() - t0 > HOLD_MAX_MS:
				return false
			await physics_frame
	return true


## Into the saddle where she stands (the harness: the stable and its card have a test of their own); why not, or "".
func _mount(m: ValleyMounts) -> String:
	var err := "no horse"
	for _k in 5:
		if m.is_mounted(0):
			return ""
		var hb := m.body(0)
		if hb != null and is_instance_valid(hb):
			LJ.stand(v, hb.global_position + Vector3(1.3, 0, 0), hb.global_position)
			await _frames(10)
			err = String(m.mount(0).get("error", ""))
			await _frames(40)
	return "" if m.is_mounted(0) else err


func _city() -> Dictionary:
	for h: Dictionary in v.session.valley_map.hamlets:
		if String(h.get("part", "")) == "city":
			return h
	return {}


func _houses(plan_id: String) -> String:
	for rec: Dictionary in v.world.region.design.settlement_recs:
		if String(rec["hamlet_id"]) == plan_id:
			return str((rec["buildings"] as Array).map(func(b: Dictionary) -> Array: return [b["id"], b["pos"], b["type"]])).md5_text()
	return ""


func _gate_near(rec: Dictionary, p: Vector2) -> float:
	var best := INF
	for w: Dictionary in rec.get("walls", []):
		if bool(w["gate"]):
			best = minf(best, (w["pos"] as Vector2).distance_to(p))
	return best


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	OS.set_environment("REALM_REGION", "1")
	OS.set_environment("REALM_COUNTRY", "wide")
	var hits0: int = Shelf.hits
	var t0 := Time.get_ticks_msec()
	var j := await LJ.begin(self, "wide_journey", String(args.get("preset", "old_empire")), int(args.get("seed", "1")))
	v = j.get("v")
	var up := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design.plan.has("wide")
	_ok(up and v.session.country_rev == RegionSwitch.WIDE, "WJ0 New Journey lays the wide country", "%s, %d ms, read from the shelf %d times" % [String(j.get("error", "")), Time.get_ticks_msec() - t0, Shelf.hits - hits0])
	if not up:
		quit(1)
		return
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0      # the staged encounters stay out of the way
	await _frames(20)
	var dz: RegionDesign = v.world.region.design
	var city := _city()
	var rr: Object = RR.new()                    # its shortest ways only; it never runs
	rr.set(&"v", v)
	var ways: Dictionary = rr.call(&"_ways", dz, "hub")
	var goal := String(city.get("plan_id", ""))
	_ok(not city.is_empty() and ways.has(goal), "WJ1 the city is a place of this journey, and a road leads there", "%s, tier %d, %.0f m by road" % [String(city.get("name", "?")), int(city.get("plan_tier", -1)), float((ways.get(goal, {}) as Dictionary).get("d", -1.0))])
	if city.is_empty() or not ways.has(goal):
		quit(1)
		return
	var road: PackedVector2Array = RR._points(dz, ways[goal]["legs"])
	rr.free()
	# ---- out of Belorgard: he begins where the region's road does, past the basin's own lanes
	var first := 0
	while first < road.size() - 1 and maxf(absf(road[first].x), absf(road[first].y)) < RegionDesign.HALF_B + 6.0:
		first += 1
	var m := ValleyMounts.of(v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await _frames(60)
	var why := await _mount(m)
	LJ.stand(v, Vector3(road[first].x, 0, road[first].y), Vector3(road[first + 4].x, 0, road[first + 4].y))
	await _frames(40)
	var total := road.size() - first
	var near_end := maxi(first, road.size() - int(KEYS_M / RR.STEP_M))
	var whole := args.has("whole")
	var out1 := await _by_keys(road.slice(first, near_end if whole else mini(first + int(KEYS_M / 2.0 / RR.STEP_M), near_end)))
	_ok(m.is_mounted(0) and (out1["stopped"] as Array).is_empty() and float(out1["rode_m"]) > 100.0, "WJ2 the keys take him along the road, mounted", "%s %s" % [str(out1), why])
	if not whole:
		var ok_mid := await _along(road.slice(first + int(KEYS_M / 2.0 / RR.STEP_M), near_end))
		_ok(ok_mid, "the ground came all the way there", "%d m" % int(total * RR.STEP_M))
		# A step a frame is faster than any horse: the houses ahead have the time the gallop takes over the way on which they are asked for, and no more.
		var rg := v.world.region
		var ahead_ms := int((rg.load_m + rg.HOLD_MORE_M + rg.AHEAD_M - KEYS_M) / GALLOP_MPS * 1000.0)
		while not rg.site_prefabs_ready() and Time.get_ticks_msec() - _near_since < ahead_ms:
			await process_frame
		print("    the houses before him %s: %.1f s after he came within reach of them, of the %.1f a gallop leaves (a matter of the machine; test_houses_ahead holds the rule)" % ["had grown" if rg.site_prefabs_ready() else "had NOT all grown", (Time.get_ticks_msec() - _near_since) / 1000.0, ahead_ms / 1000.0])
	# ---- morning, and in at the gate
	var now_min := v.session.weather_sim.hour * 60 + v.session.weather_sim.minute
	ValleyOrientation.pass_minutes(v, posmod(11 * 60 - now_min, 1440))
	await _frames(20)
	var rec := {}
	for r: Dictionary in dz.settlement_recs:
		if String(r["hamlet_id"]) == goal:
			rec = r
	var c: Vector2 = rec["pos"]
	var way_in := road.slice(near_end)
	var gate_m := INF
	for p: Vector2 in way_in:
		gate_m = minf(gate_m, _gate_near(rec, p))
	var out2 := await _by_keys(way_in)
	_ok((out2["stopped"] as Array).is_empty() and _at().distance_to(c) < 30.0 and gate_m < 4.0, "WJ3 by keys through the city's gate to its middle", "%s; the way runs %.1f m from a gate's middle; %.0f m from the middle at the end" % [str(out2), gate_m, _at().distance_to(c)])
	await _frames(120)
	var here := v.world.hamlet_index_at(v.player_actor.global_position)
	var crowd := SettlementTalk.crowd_of(v)
	var seen := 0
	var out_of_doors := 0
	if crowd != null:
		for tw: SettlementCrowd.Town in crowd.live_towns():
			if String(tw.rec.get("hamlet_id", "")) == goal:
				seen = tw.agents.size()
				for ag: SettlementCrowd.Agent in tw.agents:
					out_of_doors += 1 if ag.phase != &"indoors" else 0
	_ok(int(v.session.valley_map.hamlets[here]["settlement_id"]) == int(city["settlement_id"]) and v.session.active_settlement_id == int(city["settlement_id"]) and seen >= 40 and out_of_doors >= 12,
		"WJ4 he is in the city, and it is awake", "%s; %d people, %d of them out of doors at %02d:%02d" % [String(v.session.valley_map.hamlets[here]["name"]), seen, out_of_doors, v.session.weather_sim.hour, v.session.weather_sim.minute])
	# ---- the save
	var spot := _at()
	var digest := RegionPlan.compute_digest(dz.plan)
	var houses := _houses(goal)
	await _press(&"quick_save")
	await _frames(120)
	LJ.stand(v, Vector3(spot.x + 12.0, 0, spot.y + 5.0))
	await _frames(30)
	await _press(&"quick_load")
	await _frames(60)
	var launcher: Object = j["launcher"]
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < HOLD_MAX_MS:
		var w: Variant = launcher.get(&"active_world")
		if w is LivingValley and (w as LivingValley).world != null and (w as LivingValley).world.region != null and not (w as LivingValley).world.is_held((w as LivingValley).player_actor):
			v = w
			break
		await process_frame
	await _frames(30)
	var dz2: RegionDesign = v.world.region.design
	_ok(_at().distance_to(spot) < 3.0 and RegionPlan.compute_digest(dz2.plan) == digest and _houses(goal) == houses and v.session.country_rev == RegionSwitch.WIDE,
		"WJ5 saved and loaded by keys: the same place, the same country, the same houses", "%.1f m from where he saved, %d ms" % [_at().distance_to(spot), Time.get_ticks_msec() - t1])
	# ---- and home
	m = ValleyMounts.of(v)
	why = await _mount(m)
	LJ.stand(v, Vector3(spot.x, 0, spot.y), Vector3(way_in[-3].x, 0, way_in[-3].y))      # on the way he came by: the horse is brought beside a market stall
	await _frames(40)
	var back := road.slice(first) if whole else way_in.duplicate()
	back.reverse()
	var out3 := await _by_keys(back)
	_ok(m.is_mounted(0) and (out3["stopped"] as Array).is_empty() and (_at().distance_to(road[first]) < 30.0 if whole else _at().distance_to(c) > KEYS_M * 0.6), "WJ6 by keys out of the gate and %s" % ("all the way home" if whole else "on the road home"), "%s, mounted %s %s, %.0f m from where he set out" % [str(out3), str(m.is_mounted(0)), why, _at().distance_to(road[first])])
	# ---- planted
	var path := OS.get_user_data_dir().path_join("wide_journey_old.rlmsav")
	var s2 := ValleySession.new()
	s2.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 0, "player_slots": [0], "country_rev": 0})
	var saved: Dictionary = s2.save_valley(path)
	var s3 := ValleySession.new()
	s3.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 0, "player_slots": [0]})
	var before := s3.country_rev
	var loaded: Dictionary = s3.load_valley(path)
	var near := RegionDesign.plan_for(s3, s3.active_settlement_id, s3.world_seed, {})
	_ok(before == RegionSwitch.WIDE and bool(saved.get("ok", false)) and bool(loaded.get("ok", false)) and s3.country_rev == 0 and not near.has("wide") and float(near["bounds"]["size_m"]) == 2000.0,
		"WJ7 a journey of the near country keeps it when it is opened", "rev %d, %.0f m, %s%s" % [s3.country_rev, float(near["bounds"]["size_m"]), str(saved.get("error", "")), str(loaded.get("error", ""))])
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
