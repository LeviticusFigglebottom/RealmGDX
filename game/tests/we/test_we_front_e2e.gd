extends SceneTree
## Cloud WE: weather one can read from afar, in play (ValleyFront, docs/cloud/we/afar.md). New Journey with the country on.
##   FJ1  some minutes before harder weather a front stands on the side its wind will blow from, and he is told so once
##   FJ2  it comes nearer all the time and never leaps, while he runs with W
##   FJ3  F5, F9 on the way: the same front in the same place
##   FJ4  people are on their way in before it is here, and it is fair yet; blind to it (planted) they are not
##   FJ5  it is here in its hour, from that side: the weather he stands in; the sky's light goes over by degrees
##   FJ6  over a land with a weather of its own a bank stands on that land's side; he walks over the border with W and that same bank is
##        the front that comes on: no leap, and it is what he then stands in
##   FJ8  what it costs the main thread
##   FJ7  no SCRIPT ERROR (the log), nothing drawn in a cellar's stead: a load leaves none behind
## REALM_REGION is set here. godot --headless --path game --script res://tests/we/test_we_front_e2e.gd -- [part=front|lands]   (some minutes)

const LJ := preload("res://tests/life/life_journey.gd")
const SEED := 15
const THERE_M := 6.0                      # so near the seat or the bed he goes to he is in: a walk that ends a step short of a taken seat is no walk in the rain

var checks := 0
var fails := 0
var v: LivingValley = null
var _late_who := {}                      # who was still walking when last asked, and where to


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1100.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog: past 1100 s")
		quit(2))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(700)])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		await process_frame


func _settle(seconds: float) -> void:
	var until := Time.get_ticks_msec() + 60000
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() < until:
		await process_frame
	await _wait(seconds)


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.substr(5)
	var j := await LJ.begin(self, "we_front" + part, "old_empire", SEED)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("FJ0", false, "New Journey boots with the country on", j.get("error", ""))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		await _settle(3.0)
		if part != "lands":
			await _front()
		if part != "front":
			await _lands()
	await LJ.finish(self, j)
	print("RESULT test_we_front_e2e: %d of %d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _f() -> ValleyFront:
	return ValleyFront.of(v)


func _now() -> float:
	return ValleyFront.minute_f(v)


## The clock run on to `before` minutes ahead of the next hard or wet front that comes by day over a fair sky; {} when there is none.
func _to_front(before: int) -> Dictionary:
	for _i in 24 * 40:
		var c := WeFront.coming(v.session, 6)
		if not c.is_empty() and WeFront.rank(String(c["state"])) >= 2 and WeFront.rank(v.session.weather_sim.weather_state) == 0:
			var h := posmod(int(c["at"]), 1440) / 60
			var left := int(c["at"]) - int(_now())
			if h >= 10 and h <= 18 and left > before:
				ValleyOrientation.pass_minutes(v, left - before)
				v.apply_live_weather_to_scene()
				await _frames(3)
				return WeFront.coming(v.session, 6)
		ValleyOrientation.pass_minutes(v, 60)
		v.apply_live_weather_to_scene()
		if _i % 6 == 0:
			await process_frame
	return {}


var _set_out := {}                        # key -> [the minute they were first seen on their way in, metres they had to go]
var _gains := {}                          # key -> [minutes on the way, metres nearer]
const GAINS_M := 0.8                      # metres nearer a minute of the town's clock, as the crow flies: who hurries makes 1.5 to 1.9 of his way

## Whoever of `who` is on the way in and comes no nearer. Until 1 January the row counted heads, no more than a fifth still out; but who is
## browsing 137 m from his door when the sky turns cannot be in when it is here, however he hurries (Wendel, seed 15, the join after batch 13).
static func _dawdlers(who: Array, gains: Dictionary) -> Array:
	return who.filter(func(k: String) -> bool: return gains.has(k) and float(gains[k][0]) > 6.0 and float(gains[k][1]) < GAINS_M * float(gains[k][0]))


## The townspeople whom the weather sends under a roof now: [how many, how many of them are still on their way there, more than THERE_M off].
func _sent() -> Array:
	var d := v.ai_director
	var n := 0
	var late := 0
	_late_who.clear()
	for a: ValleyResidents.Agent in d.residents.agents:
		var plan := d.table.at_person(a.person, int(d.clock.minute_f()), d.clock.is_market_day())
		if String(plan.get("source", "")).begins_with("town:weather"):
			n += 1
			var to_go := Vector2(a.pos.x, a.pos.z).distance_to(a.target)
			late += 1 if a.phase == ValleyResidents.PH_WALK and to_go > THERE_M else 0
			if a.phase == ValleyResidents.PH_WALK:
				if not _set_out.has(a.key):
					_set_out[a.key] = [_now(), to_go]
				_gains[a.key] = [_now() - float(_set_out[a.key][0]), float(_set_out[a.key][1]) - to_go]
				_late_who[a.key] = "%s %s to %s (%s, then %s), %.0f m to go, %.1f m/s, step %d of %d" % [a.key, plan.get("was", ""), a.zone, a.activity, a.final_phase, to_go, a.speed_now, a.path_i, a.path.size()]
	return [n, late]


func _front() -> void:
	var c := await _to_front(100)
	_gate("FJ1a", not c.is_empty(), "a front is on its way over a fair sky", [c, _now()])
	if c.is_empty():
		return
	var f := _f()
	var town := v.player_actor.global_position
	LJ.face(v, town + (c["from"] as Vector3) * 50.0)
	await _wait(6.0)
	var life := v.ai_director.weather_life
	# ---- the way of it
	var ms: Array = []
	var was := f.m
	var was_ms := Time.get_ticks_msec()
	var up := 0.0
	var quick := 0.0
	var loaded := false
	var told := 0                             # before the load; what is told is not saved, so he hears it again after it, as he does every sign
	var ran := false
	var early := &""
	var early_at := -1.0
	var blind: StringName = &"?"
	var fair := true
	var under_way: Array = []                 # _sent() as time goes on
	var drawn: Array = []
	var arrived := false
	var last_m := INF
	var end := Time.get_ticks_msec() + 260000
	while Time.get_ticks_msec() < end:
		await process_frame
		if v.session.weather_sim.weather_state == String(c["state"]):
			arrived = true
			break
		var left := float(c["at"]) - _now()
		var t := Time.get_ticks_msec()
		if t - was_ms >= 500:
			if not f.front.is_empty():
				up = maxf(up, f.m - was)
				quick = maxf(quick, (was - f.m) / (float(t - was_ms) / 1000.0))
				last_m = f.m
				ms.append(roundi(f.m))
			was = f.m
			was_ms = t
			if early != &"":
				under_way.append(_sent())
			if drawn.is_empty():
				drawn = f.drawn().filter(func(r: Array) -> bool: return r[0] == "front" and float(r[3]) >= 1.0)
		if not ran and left < 92.0:
			ran = true
			v.player_ctrl.cam_yaw = atan2(-(c["from"] as Vector3).x, -(c["from"] as Vector3).z)
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
			var at := f.m
			var pos := v.player_actor.global_position
			await _wait(4.0)
			Input.action_release(&"move_forward")
			Input.action_release(&"sprint")
			print("  he ran %.0f m, it came %.0f m nearer" % [pos.distance_to(v.player_actor.global_position), at - f.m])
			was = f.m
			was_ms = Time.get_ticks_msec()
		if not loaded and left < 72.0:
			loaded = true
			await LJ.press(self, v, &"quick_save")
			await _frames(5)
			told = f.said.size()
			var kept := [f.front.duplicate(), f.m]
			var ch := v.session.chronicle.get_instance_id()
			await LJ.press(self, v, &"quick_load")
			var until := Time.get_ticks_msec() + 60000
			while Time.get_ticks_msec() < until and (v.session.chronicle == null or v.session.chronicle.get_instance_id() == ch or not v._ready_done or v.world.is_held(v.player_actor) or _f().front.is_empty()):
				await process_frame
			f = _f()
			life = v.ai_director.weather_life
			_gate("FJ3", not f.front.is_empty() and (f.front["from"] as Vector3).distance_to((kept[0] as Dictionary)["from"]) < 0.01 and int(f.front["at"]) == int((kept[0] as Dictionary)["at"])
				and absf(f.m - float(kept[1])) < 160.0, "F9 brings the same front in the same place", [kept[1], f.m, told, f.front])
			was = f.m
			was_ms = Time.get_ticks_msec()
		if early == &"" and life.shelter != &"":
			early = life.shelter
			early_at = left
			fair = WeatherActs.shelter(v) == &""
			life.planted_blind = true
			life.read()
			blind = life.shelter
			life.planted_blind = false
			life.read()
	var ws := v.session.weather_sim
	_gate("FJ1b", not drawn.is_empty() and String((drawn[0] as Array)[1]) == String(c["state"]), "it stands before his eyes", drawn)
	var way := ValleyFront.way_word(c["from"])
	_gate("FJ1c", told <= 1 and f.said.size() - told <= 1 and (ValleyOpenSky.of(v).said.any(func(t: String) -> bool: return t.contains(way) and t.length() > 30) or f.said.any(func(t: String) -> bool: return t.contains(way))),
		"he is told from which side, once", [way, told, f.said])
	_gate("FJ2", ms.size() > 40 and up < 5.0 and quick < 75.0 and int(ms[0]) > 900, "it comes nearer all the time and never leaps", ["up %.1f" % up, "quickest %.0f m/s" % quick, ms.slice(0, 4), ms.slice(ms.size() - 6)])
	_gate("FJ4", early != &"" and fair and early_at > 20.0 and early_at <= 46.0, "people go in before it is here, under a fair sky", [early, "%.0f min before" % early_at])
	_gate("FJ4p", blind == &"", "planted: blind to it they stay out", blind)
	var most: int = under_way.map(func(r: Array) -> int: return int(r[1])).max() if not under_way.is_empty() else 0
	var last: Array = under_way.back() if not under_way.is_empty() else [0, 99]
	_gate("FJ4c", most >= 2 and int(last[0]) >= 3 and int(last[1]) * 2 <= int(last[0]) and _dawdlers(_late_who.keys(), _gains).is_empty(), "whoever is sent in is under a roof when it is here, or nearer to it every minute",
		["most on the way at once", most, "sent and still on the way at the hour", last, _late_who, under_way.slice(0, 200).filter(func(r: Array) -> bool: return under_way.find(r) % 6 == 0)])
	_gate("FJ4q", _dawdlers(["a", "b"], {"a": [20.0, 1.0], "b": [20.0, 30.0]}) == ["a"], "planted: who stands about on the way is caught, who hurries is not")
	var wind := WeatherActs.wind_ms(v).normalized()
	_gate("FJ5a", arrived and absf(_now() - float(c["at"])) < 4.0 and last_m < 60.0, "it is here in its hour", ["%.1f min off" % (_now() - float(c["at"])), last_m])
	_gate("FJ5b", wind.distance_to(-(c["from"] as Vector3)) < 0.03, "and the wind blows from where it stood", [wind, c["from"]])
	var share := v.atmosphere_rig.turn_share()
	await _wait(ValleyFront.TURN_FADE_S + 4.0)
	_gate("FJ5c", share < 0.5 and v.atmosphere_rig.turn_share() >= 1.0 and String(v.atmosphere_rig.get_rig_telemetry()["weather_state"]) == String(c["state"]) and _f().front.is_empty(),
		"the light goes over by degrees", [share, v.atmosphere_rig.turn_share()])
	_gate("FJ5d", _f().drawn().filter(func(r: Array) -> bool: return r[0] == "front").is_empty(), "then only the weather he stands in is left", _f().drawn())
	_gate("FJ4b", life.shelter == WeatherActs.shelter(v), "and what is asked of them is what is here", [life.shelter, ws.weather_state])


## A stretch of a border in the country whose far side has a harder weather than the one above him, and hours to walk it in; {}.
func _border() -> Dictionary:
	var d := v.world.region.design
	var r := d.playable().grow(-260.0)
	for z in range(int(r.position.y), int(r.end.y), 70):
		for x in range(int(r.position.x), int(r.end.x), 70):
			var p := Vector3(x, 0.0, z)
			if maxf(absf(p.x), absf(p.z)) < 420.0 or v.world.hamlet_containing(p) >= 0:
				continue
			var here := d.biome_at(p.x, p.z)
			for w: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
				var q := p + w * 40.0
				var there := d.biome_at(q.x, q.z)
				if there == here or d.biome_at(p.x + w.x * 220.0, p.z + w.z * 220.0) != there or d.biome_at(p.x - w.x * 60.0, p.z - w.z * 60.0) != here:
					continue
				var flat := absf(d.sample_height(p.x, p.z) - d.sample_height(q.x + w.x * 60.0, q.z + w.z * 60.0)) < 9.0 and d.woods(q.x, q.z) < 0.3 and d.woods(p.x, p.z) < 0.3
				if not flat:
					continue
				var st := WeOpenSky.seen_over(v.session, there)
				if WeFront.rank(st) >= 2:
					return {"at": p, "way": w, "land": there, "state": st, "here": here}
	return {}


func _lands() -> void:
	var s := v.session
	var b := {}
	for _i in 200:
		if posmod(s.weather_sim.current_tick, 360) <= 60 and WeFront.rank(s.weather_sim.weather_state) == 0:
			b = _border()
			if not b.is_empty():
				break
		ValleyOrientation.pass_minutes(v, 60)
		v.apply_live_weather_to_scene()
		await process_frame
	_gate("FJ6a", not b.is_empty(), "a land with a weather of its own lies out in the country", b)
	if b.is_empty():
		return
	var way: Vector3 = b["way"]
	LJ.stand(v, b["at"], (b["at"] as Vector3) + way * 40.0)
	await _settle(12.0)
	var f := _f()
	var bank := {}
	for l: Dictionary in f.lands:
		if String(l["land"]) == String(b["land"]):
			bank = l
	_gate("FJ6b", not bank.is_empty() and ((bank["face"] as Vector3) - v.player_actor.global_position).normalized().dot(way) > 0.2, "its weather stands on its side", [b, f.lands, f.drawn()])
	if bank.is_empty():
		return
	# ---- what it costs the main thread, with a bank up and the ring looked round
	var sum := 0
	var top := 0
	for _i in 600:
		var us := Time.get_ticks_usec()
		f.on_valley_tick(v, 0.016)
		us = Time.get_ticks_usec() - us
		sum += us
		top = maxi(top, us)
	_gate("FJ8", sum / 600 < 250, "it costs a frame next to nothing", "%d us on average, %d at most, %d drawn" % [sum / 600, top, f.drawn().size()])
	v.player_ctrl.cam_yaw = atan2(-way.x, -way.z)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var from := v.player_actor.global_position
	var near := INF
	var leap := 0.0
	var turned := false
	var here := false
	var was_ms := Time.get_ticks_msec()
	var stood := from
	var end := was_ms + 170000
	var trace: Array = []
	while Time.get_ticks_msec() < end:
		await process_frame
		if v.player_actor.global_position.distance_to(from) > 95.0:
			Input.action_release(&"move_forward")
			Input.action_release(&"sprint")
		var t := Time.get_ticks_msec()
		if t - was_ms < 500:
			continue
		var gap := float(t - was_ms) / 1000.0
		was_ms = t
		if v.player_actor.global_position.distance_to(stood) < 0.4 and v.player_actor.global_position.distance_to(from) < 95.0:
			Input.action_press(&"move_right")
			await _wait(0.6)
			Input.action_release(&"move_right")
			was_ms = Time.get_ticks_msec()
		stood = v.player_actor.global_position
		var m := INF
		if not f.front.is_empty() and bool(f.front["land"]):
			turned = true
			m = f.m
		else:
			for l: Dictionary in f.lands:
				if String(l["land"]) == String(b["land"]):
					m = Vector2((l["face"] as Vector3).x - stood.x, (l["face"] as Vector3).z - stood.z).length()
		if is_finite(m):
			if is_finite(near):
				leap = maxf(leap, absf(near - m) / gap)
				if absf(near - m) / gap >= 70.0:
					print("  LEAP %.0f -> %.0f m, front %s, lands %s, sky %s" % [near, m, f.front, f.lands, [s.weather_sim.surface_land(), s.weather_sim.land_turn_tick, s.weather_sim.current_tick]])
			near = m
			trace.append(roundi(m))
		if s.weather_sim.surface_land() == String(b["land"]) and s.weather_sim.weather_state == String(b["state"]):
			here = true
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	_gate("FJ6c", turned and here, "he walks in with W, and what stood there is the front that comes on and is here", [turned, here, s.weather_sim.surface_land(), s.weather_sim.weather_state, b, "%.0f m" % from.distance_to(v.player_actor.global_position)])
	_gate("FJ6d", leap < 70.0 and near < 90.0, "that same bank, without a leap", ["quickest %.0f m/s" % leap, "last %.0f m" % near, trace.slice(0, 5), trace.slice(maxi(0, trace.size() - 25))])
