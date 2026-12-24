class_name ValleyWindAim
extends RefCounted
## The wind at the drawn bow (cloud WE, docs/cloud/we/fire.md). A shot is solved to land under the crosshair in still
## air (AimSolver) and the wind then carries it off (RangedArrowProjectile.wind_drift). So that he sees it before he
## lets go, a small feather hangs beside the crosshair while he draws or makes to throw: it stands where this shot, at
## this draw, will come down, in first and in third person. To hit, he lays the feather on the mark.
## It is there only when the wind would carry the shot further than SHOW_M; near things and still days have none.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const EVERY_S := 0.1             # the shot is solved anew this often while drawn
const SHOW_M := 0.08

var mark := {}                   # {drift, land, aim, flight_s} of the last solve, {} when no feather stands (tests)
var _t := 0.0
var _told := false


## The wind on what `variant` the host's player looses now (m/s2).
static func push(host: Object, variant: String) -> Vector3:
	return WeatherActs.arrow_push(host) * RangedArrowProjectile.wind_take(variant)


## Where the shot `shot` (LivingValley._solve_shot) lands in this wind: {drift, land, aim, flight_s}.
static func landing(shot: Dictionary, accel: Vector3) -> Dictionary:
	var vel: Vector3 = shot["velocity"]
	var aim: Vector3 = shot["aim_point"]
	var away: Vector3 = aim - (shot["muzzle"] as Vector3)
	var t := Vector2(away.x, away.z).length() / maxf(1.0, Vector2(vel.x, vel.z).length())
	var drift := RangedArrowProjectile.wind_drift(accel, vel, t)
	return {"drift": drift, "land": aim + drift, "aim": aim, "flight_s": t}


## Every frame of a fight's tick. `ready` {speed, variant} is what he is about to loose, {} when nothing is drawn.
func tick(host: LivingValley, dt: float, ready: Dictionary) -> void:
	if ready.is_empty() or host.aim_hud == null:
		_clear(host)
		_t = 0.0
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = EVERY_S
	var accel := push(host, String(ready["variant"]))
	if accel == Vector3.ZERO:
		_clear(host)
		return
	mark = landing(host._solve_shot(float(ready["speed"]), RangedArrowProjectile.GRAVITY), accel)
	if (mark["drift"] as Vector3).length() < SHOW_M:
		_clear(host)
		return
	host.aim_hud.set_wind_mark(true, mark["land"])
	if not _told and host.hud != null:
		_told = true
		host.hud.show_toast(ScreenWords.w("valley.wind_aim.the_wind_takes_your_shots"))


func _clear(host: LivingValley) -> void:
	if mark.is_empty():
		return
	mark = {}
	if host.aim_hud != null:
		host.aim_hud.set_wind_mark(false)
