extends SceneTree
## Cloud WE, a driver and no gate: ten rides by day through the weather of four seasons in the open country, by the keys (W and Shift held, the mouse
## steering). Each begins on the first morning of foul weather in its part of the year. When a roof is told he turns off, goes in on foot, looks
## at the wait key's card and waits until it has gone by, when it can be waited out; then he rides on. Counts what he heard, saw, suffered and gained.
##   rides=10  first=0  m=2500 (metres a ride)  seed=1  preset=old_empire
## godot --headless --fixed-fps 60 --path game --script res://tests/we/we_ten_rides.gd -- rides=10

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const DAYS := 12                       # between two rides: ten of them go round the year of 120 days

var v: LivingValley = null
var opt := {"preset": "old_empire", "rides": "10", "first": "0", "m": "2500", "seed": "1"}
var said: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _hour() -> float:
	return WildEncounters.hour_of(v)


func _to_hour(h: float) -> void:
	ValleyOrientation.pass_minutes(v, int(fposmod(h - _hour(), 24.0) * 60.0))
	await _frames(20)
	v.apply_live_weather_to_scene()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## On foot to `to` by W, `near` metres short; false when he does not get there.
func _walk(to: Vector3, near: float, secs := 15.0) -> bool:
	var a := v.player_actor
	Input.action_press(&"move_forward")
	var n := 0
	while _flat(a.global_position, to) > near and n < int(secs * 60.0):
		v.player_ctrl.cam_yaw = atan2(-(to.x - a.global_position.x), -(to.z - a.global_position.z))
		await physics_frame
		n += 1
	Input.action_release(&"move_forward")
	await _frames(8)
	return _flat(a.global_position, to) <= near + 0.3


## To the outside of a place where its way in begins, round its walls and not through them.
func _round(mid: Vector3, far: float, to: Vector3) -> void:
	var a := v.player_actor
	var p := a.global_position - mid
	var q := to - mid
	var from := atan2(p.x, p.z)
	var turn := angle_difference(from, atan2(q.x, q.z))
	var n := ceili(absf(turn) / 0.5)
	for i in range(0, n + 1):
		var ang := from + turn * float(i) / float(maxi(n, 1))
		await _walk(mid + Vector3(sin(ang), 0.0, cos(ang)) * far, 1.0, 40.0 if i == 0 else 10.0)


func _mount(m: ValleyMounts) -> void:
	var a := v.player_actor
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		m.body(v.local_slot).mode = &"idle"
		m.body(v.local_slot).place(LJ.ground(v, a.global_position + side), 0.0)
		await _frames(10)
		if bool(m.mount(v.local_slot)["ok"]):
			return


## Off the horse and in under the roof that was told: {in, dry, choices, waited, company}.
func _go_in(pl: ValleyPlaces, id: String, m: ValleyMounts) -> Dictionary:
	var sh := ValleyShelter.of(v)
	var out := {"in": false, "kind": String(pl.bodies.rows[id]["kind"]), "waited": 0, "company": "", "card": ""}
	for _i in 300:                                  # she comes to a stand before he gets down
		await physics_frame
		if absf(m.body(v.local_slot).speed) < 0.2:
			break
	if not bool(m.dismount(v.local_slot)["ok"]):
		m.dismount(v.local_slot, true)
	await _frames(40)
	var lie: Dictionary = pl.bodies.rows[id]["lie"]
	var mid := Vector3((lie["mid"] as Vector2).x, 0.0, (lie["mid"] as Vector2).y)
	var far := PoiBody.half_of(String(out["kind"])).length() + 1.5
	for t in 2:
		var dry := ValleyShelter.dry_spots(pl.bodies, id)
		if dry.is_empty():
			break
		var way: PackedVector3Array = dry[0].get("way", PackedVector3Array())
		await _round(mid, far, way[0] if not way.is_empty() else dry[0]["pos"])
		for n in way.size():
			if n % 2 == 1 or n == way.size() - 1:
				await _walk(way[n], 0.35, 5.0)
		sh._age = INF
		if bool(sh.read(v)["roof"]):
			out["in"] = true
			out["as"] = String(sh.now["kind"])
			var up := v.player_actor.global_position + Vector3(0.0, WeShelter.HEAD_M, 0.0)
			var hit := v.player_actor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(up, up + Vector3(0.0, WeShelter.ROOF_M, 0.0), 1))
			out["under"] = "%s, %.1f m up, he at %s, its middle %s" % [(hit["collider"] as Node).get_path() if hit.get("collider") is Node else "nothing", float((hit.get("position", up) as Vector3).y - up.y), v.player_actor.global_position.snappedf(0.1), mid.snappedf(0.1)]
			break
	out["left"] = snappedf(_flat(v.player_actor.global_position, ValleyShelter.dry_spots(pl.bodies, id)[0]["pos"]), 0.1)
	if sh.company.has(id):
		out["company"] = "%s: %s" % [(sh.company[id]["who"] as Dictionary)["name"], sh.answer(v, id, "weather")]
	if not bool(out["in"]):
		return out
	Input.parse_input_event(LJ.action_event(&"rest_wait", true))
	await _frames(2)
	Input.parse_input_event(LJ.action_event(&"rest_wait", false))
	await _frames(6)
	var rest := ValleyRest.of(v)
	out["card"] = ", ".join(rest.choice_ids())
	if "wait_fair" in Array(rest.choice_ids()):
		var t0 := ValleyOrientation.visible_minute(v)
		rest._on_choice("wait_fair")
		await _frames(400)
		v.apply_live_weather_to_scene()
		out["waited"] = ValleyOrientation.visible_minute(v) - t0
		out["then"] = WeatherActs.state(v)
	else:
		rest._on_choice("leave")
		await _frames(4)
	return out


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	for s: String in OS.get_cmdline_user_args():
		opt[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var j := await ZJ.begin(self, "we_ten_rides_" + String(opt["first"]), String(opt["preset"]), int(opt["seed"]), "market_craft", {"time.days_per_season": 30})
	v = j.get("v")
	if not bool(j["ok"]) or v.world.region == null:
		print("no journey: ", j.get("error"))
		quit(1)
		return
	await _frames(60)
	var hook := v.hud.shown_hook
	v.hud.shown_hook = func(t: String) -> void:
		said.append(t)
		if hook.is_valid():
			hook.call(t)
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var sh := ValleyShelter.of(v)
	var m := ValleyMounts.of(v)
	m.grant_horse(v.local_slot, "bramble", "earned")
	var roads := (ValleyLife.of(v).provider("wild") as WildEncounters).roads(v)
	var ids: Array = roads.keys()
	ids.sort_custom(func(x: String, y: String) -> bool: return float(roads[x]["s1"]) > float(roads[y]["s1"]))
	for _i in int(opt["first"]) * DAYS:
		ValleyOrientation.pass_minutes(v, 1440)       # HARNESS: the days before
		await _frames(2)
	var sum := {"foul": 0, "roof_told": 0, "went_in": 0, "waited_out": 0, "company": 0, "hurt": 0, "road_words": 0}
	for ride in range(int(opt["first"]), int(opt["first"]) + int(opt["rides"])):
		var day0 := ValleyOrientation.visible_minute(v) / 1440
		var a := v.player_actor
		var r: Dictionary = roads[ids[ride % mini(ids.size(), 6)]]
		var p0 := WildEncounters._road_xz(r, float(r["s0"]) + 4.0)
		if m.is_mounted(v.local_slot):
			m.dismount(v.local_slot, true)
		LJ.stand(v, Vector3(p0.x, 0, p0.y))           # HARNESS: set down where the road begins
		await _frames(5)
		while v.world.is_held(a):
			await process_frame
		await _to_hour(8.0)
		var days := 0
		while ValleyShelter.asks(v) == &"" and days < DAYS - 1:
			ValleyOrientation.pass_minutes(v, 1440)
			days += 1
			await _frames(5)
			v.apply_live_weather_to_scene()
		a.vitals.hp = a.vitals.max_hp
		v.session.needs.warm_and_dry(v.local_slot)
		said.clear()
		sh.said.clear()
		sh._told.clear()
		await _mount(m)
		var state0 := WeatherActs.state(v)
		sum["foul"] += int(ValleyShelter.asks(v) != &"")
		var low := a.vitals.hp
		var wet := 0.0
		var cold := 0.0
		var ridden := 0.0
		var stopped := {}
		var near_roofs := {}
		var s := float(r["s0"]) + 4.0
		var end := float(r["s1"]) - 6.0
		var last := a.global_position
		var stuck := 0
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		while s < end and ridden < float(opt["m"]):
			var q := WildEncounters._road_xz(r, s)
			if Vector2(a.global_position.x, a.global_position.z).distance_to(q) < 5.0:
				s += 2.0
			v.player_ctrl.cam_yaw = atan2(-(q.x - a.global_position.x), -(q.y - a.global_position.z))
			await physics_frame
			var step := _flat(a.global_position, last)
			last = a.global_position
			ridden += step if step < 2.0 else 0.0
			low = minf(low, a.vitals.hp)
			var st: Dictionary = v.session.needs.state_of(v.local_slot)
			wet = maxf(wet, float(st["wetness"]))
			cold = maxf(cold, float(st["cold"]))
			for id: String in pl.bodies.rows:
				if not near_roofs.has(id) and _flat(pl.bodies.rows[id]["pos"], a.global_position) < 160.0 and pl.bodies.is_up(id) and not ValleyShelter.dry_spots(pl.bodies, id).is_empty():
					near_roofs[id] = String(pl.bodies.rows[id]["kind"])
			if stopped.is_empty() and not sh._told.is_empty():
				Input.action_release(&"move_forward")
				Input.action_release(&"sprint")
				var id := String(sh._told.keys()[0]).get_slice(" ", 0)
				stopped = await _go_in(pl, id, m)
				LJ.stand(v, Vector3(q.x, 0, q.y))      # HARNESS: back on the road
				await _frames(10)
				await _mount(m)
				last = a.global_position
				Input.action_press(&"move_forward")
				Input.action_press(&"sprint")
			stuck = stuck + 1 if step < 0.01 else 0
			if stuck > 180:
				stuck = 0
				if v._is_any_modal_open():
					await LJ.press(self, v, &"ui_cancel")
				s += 8.0
				var on := WildEncounters._road_xz(r, s)
				v.world.teleport_player(a, Vector3(on.x, v.world.ground_y_at(on.x, on.y) + 0.1, on.y))      # HARNESS: he stuck
				last = a.global_position
			if a.is_down() or v._downed_t >= 0.0:
				break
		Input.action_release(&"move_forward")
		Input.action_release(&"sprint")
		var words: Dictionary = WeWeatherLife.doc().get("road_ahead", {})
		var road_said := said.filter(func(t: String) -> bool: return _from(words, t))
		sum["road_words"] += road_said.size()
		sum["roof_told"] += int(not sh._told.is_empty())
		sum["went_in"] += int(bool(stopped.get("in", false)))
		sum["waited_out"] += int(int(stopped.get("waited", 0)) > 0)
		sum["company"] += int(String(stopped.get("company", "")) != "")
		sum["hurt"] += int(low < a.vitals.max_hp - 0.5)
		if ridden < 100.0:
			var hb := m.body(v.local_slot)
			print("  held: mounted %s, a card %s, carrier %s, held %s, down %s %.1f, on her %s at %.0f m, her wind %.0f, blown %s, mode %s, last words %s" % [m.is_mounted(v.local_slot), v._is_any_modal_open(), a.carrier, v.world.is_held(a), a.is_down(), v._downed_t,
				m.active_horse(v.local_slot), _flat(hb.global_position, a.global_position), hb.stamina, hb.blown, hb.mode, said.slice(-5)])
		print("RIDE %d (%s, day %d): %s at first, %s at the end, %.0f m; wet %.0f cold %.0f, health at the lowest %.0f; roofs within 160 m: %s; stopped: %s; of the road: %s" % [ride + 1, v.session.weather_sim.season_on_day(v.session.weather_sim.day), day0 + days,
			state0, WeatherActs.state(v), ridden, wet, cold, low, near_roofs.values(), stopped, road_said])
		await _to_hour(20.0)
		var to_go := DAYS - days - 1
		for _i in maxi(to_go, 0):
			ValleyOrientation.pass_minutes(v, 1440)
			await _frames(2)
	print("TEN RIDES %s: %s" % [opt, sum])
	await LJ.finish(self, j)
	quit(0)


## Is `t` one of these words (a sentence with {holes} filled in)?
static func _from(words: Variant, t: String) -> bool:
	if words is String:
		var head := String(words).get_slice("{", 0)
		return head.length() > 8 and t.contains(head)
	for w: Variant in (words as Dictionary).values() if words is Dictionary else (words as Array if words is Array else []):
		if _from(w, t):
			return true
	return false
