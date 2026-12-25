extends SceneTree
## Cloud WE, the wind on arrows (docs/cloud/we/fire.md): quick, no valley.
##   W1  no wind up to a light breeze; a gale pushes downwind, under thunder half as much; the knob at 0 pushes nothing
##   W2  the drift is the same at 24, 60 and 240 steps a second (closed form). PLANTED: stepped by Euler it is not
##   W3  what a player learns: next to nothing at 10 m, a third of a metre to a metre at 30 m at a full and at a half draw
##   W4  still air: the flight is exactly the old one
##   W5  the mark (ValleyWindAim.landing) stands where the arrow comes down. PLANTED: a mark that forgets the wind misses
##   W6  a spell bolt takes no wind, a thrown thing less than an arrow; an arrow that has struck is not carried on
##   godot --headless --path game --script res://scenes/valley/we/tests/test_we_wind_shot.gd

var _n := 0
var _bad := 0


func _init() -> void:
	_run()
	RangedArrowProjectile.clear_lodged_pool(true)
	print("test_we_wind_shot: %d/%d" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	_n += 1
	if not cond:
		_bad += 1
	print(("  ok   " if cond else "  FAIL ") + what)


## Flies a shot at a target `dist` m to the north until it has gone that far: where it is abreast of the target.
func _fly(dist: float, speed: float, accel: Vector3, hz: float, what := "arrow") -> Vector3:
	var from := Vector3(0.0, 1.3, 0.0)
	var vel := AimSolver.launch_velocity(from, Vector3(0.0, 1.3, -dist), speed, RangedArrowProjectile.GRAVITY)
	var p := RangedArrowProjectile.create_launched(from, vel, what)
	p.wind = accel * RangedArrowProjectile.wind_take(what)
	p.gravity = RangedArrowProjectile.GRAVITY
	var was := p.position
	while p.position.z > -dist and p.flight_time < 8.0:
		was = p.position
		p.step_ballistic(1.0 / hz)
	var at := was.lerp(p.position, inverse_lerp(was.z, p.position.z, -dist))
	p.free()
	return at


func _run() -> void:
	var ws := WeatherClimateSim.new(11, "temperate_meadow", 720, true)
	ws.set_weather_override("clear", null, -1, 50, 270)
	_ok(WeatherActs.arrow_push(ws) == Vector3.ZERO, "W1 a light breeze moves no arrow")
	ws.set_weather_override("overcast", null, -1, 213, 270)   # 11 m/s out of the west
	var a := WeatherActs.arrow_push(ws)
	_ok(a.x > 2.5 and a.x < 5.5 and absf(a.z) < 0.1, "W1 a gale out of the west pushes east, %.2f m/s2" % a.x)
	# The same wind under thunder: one hard condition at a time (WeatherActs.bears, the lead's rule of 23 Dec), so the archer
	# is left half of it.
	ws.set_weather_override("storm", null, -1, 213, 270)
	var under := WeatherActs.arrow_push(ws)
	_ok(WeatherActs.lead(ws) == &"thunder" and under.x > 0.0 and absf(under.x - a.x * 0.5) < 0.05, "W1 under thunder half of it, %.2f m/s2" % under.x)
	ws.apply_knobs({"weather.consequences": 0.0})
	_ok(WeatherActs.arrow_push(ws) == Vector3.ZERO, "W1 with the weather's consequences off nothing is pushed")

	var d := [_fly(30.0, 46.0, a, 24.0), _fly(30.0, 46.0, a, 60.0), _fly(30.0, 46.0, a, 240.0)]
	_ok((d[0] as Vector3).distance_to(d[2]) < 0.02 and (d[1] as Vector3).distance_to(d[2]) < 0.01, "W2 the same drift at any step rate (%.3f %.3f %.3f)" % [d[0].x, d[1].x, d[2].x])
	var e24 := _euler(a, 24.0)
	var e240 := _euler(a, 240.0)
	_ok(absf(e24 - e240) > 0.02, "W2 PLANTED: stepped by Euler the drift hangs on the step rate (%.3f against %.3f)" % [e24, e240])

	var near_full := _fly(10.0, 58.0, a, 60.0).x
	var near_half := _fly(10.0, 43.0, a, 60.0).x
	var far_full := _fly(30.0, 58.0, a, 60.0).x
	var far_half := _fly(30.0, 43.0, a, 60.0).x
	_ok(near_full < 0.06 and near_half < 0.1, "W3 at 10 m next to nothing: %.2f m full, %.2f m half drawn" % [near_full, near_half])
	_ok(far_full > 0.3 and far_half < 1.0 and far_half > far_full, "W3 at 30 m in a gale: %.2f m full, %.2f m half drawn" % [far_full, far_half])
	_ok(absf(_fly(30.0, 58.0, Vector3.ZERO, 60.0).x) < 1e-4 and absf(_fly(30.0, 58.0, Vector3.ZERO, 60.0).y - 1.3) < 0.02, "W4 in still air it lands where it was aimed")

	var from := Vector3(0.0, 1.3, 0.0)
	var to := Vector3(0.0, 1.3, -40.0)
	var shot := {"muzzle": from, "aim_point": to, "velocity": AimSolver.launch_velocity(from, to, 40.0, RangedArrowProjectile.GRAVITY)}
	var mark: Vector3 = ValleyWindAim.landing(shot, a)["land"]
	var land := _fly(40.0, 40.0, a, 60.0)
	_ok(mark.distance_to(land) < 0.06, "W5 the feather stands where the arrow comes down (%.3f m off)" % mark.distance_to(land))
	_ok((ValleyWindAim.landing(shot, Vector3.ZERO)["land"] as Vector3).distance_to(land) > 0.5, "W5 PLANTED: a mark that forgets the wind is off by more than half a metre")

	_ok(absf(_fly(30.0, 34.0, a, 60.0, "spell_bolt").x) < 1e-4, "W6 a spell bolt takes no wind")
	_ok(_fly(20.0, 24.0, a, 60.0, "javelin").x < _fly(20.0, 24.0, a, 60.0).x * 0.6, "W6 a javelin takes less than an arrow")
	var j := RangedArrowProjectile.create_launched(from, Vector3(0, 0, -24), "javelin")
	j.wind = a
	j.lodge_at(Vector3(0, 1, -5), Vector3.BACK, null, "metal")
	_ok(j.wind == Vector3.ZERO, "W6 what has struck and falls is not carried on")
	j.free()

	# The feather leaves the crosshair free, points the way the shot goes and moves out with the wind.
	var wm := load("res://scenes/valley/valley_hud.gd").get_script_constant_map()["_WindMark"] as GDScript
	var clear: float = wm.get_script_constant_map()["CLEAR"]
	var free_of := INF
	var astray := 0.0
	var last := 0.0
	var falls_back := 0
	for k in 120:
		var o := Vector2.from_angle(k * 0.7) * k * 0.5
		var tip: Vector2 = wm.call(&"tip_at", o, clear)
		free_of = minf(free_of, tip.length())
		if k > 0:
			astray = maxf(astray, absf(tip.angle_to(o)))
		if o.length() >= clear * 2.0:
			astray = maxf(astray, tip.distance_to(o))
		falls_back += int(k > 0 and tip.length() < last + 0.1)
		last = tip.length()
	_ok(free_of >= TICKS_END + 2.0 and astray < 0.001 and falls_back == 0, "W7 the feather's tip is never nearer the middle than %.1f (the ticks end at %.0f), on the shot's side, further out with every bit of wind, and in the end on the place itself" % [free_of, TICKS_END])
	_ok((wm.call(&"tip_at", Vector2(4.0, 0.0), 0.0) as Vector2).length() < TICKS_END, "W7 PLANTED: without its distance it lies on the ticks")
	_ok(ValleyWindAim.SHOW_M >= 0.1 and ValleyWindAim.SHOW_M <= 0.12, "W7 less than a hand's breadth is not shown (%.2f m)" % ValleyWindAim.SHOW_M)


const TICKS_END := 14.0            # du: as the art is drawn (hud_iron/crosshair, 28 du wide)

## The planted flight: velocity and place stepped one after the other.
func _euler(a: Vector3, hz: float) -> float:
	var v := Vector3(0.0, 0.0, -46.0)
	var p := Vector3.ZERO
	while p.z > -30.0:
		v += a / hz
		p += v / hz
	return p.x + v.x * ((-30.0 - p.z) / v.z)
