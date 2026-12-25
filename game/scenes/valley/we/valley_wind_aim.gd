class_name ValleyWindAim
extends RefCounted
## The wind at the drawn bow (cloud WE, docs/cloud/we/fire.md). A shot is solved to land under the crosshair in still
## air (AimSolver) and the wind then carries it off (RangedArrowProjectile.wind_drift). So that he sees it before he
## lets go, a small feather hangs beside the crosshair while he draws or makes to throw: it stands where this shot, at
## this draw, will come down, in first and in third person. To hit, he lays the feather on the mark.
## It is there only when the wind would carry the shot further than SHOW_M; near things and still days have none.
## A throw that does not get as far as the mark shows it too, in still air as well: there it comes down (`falls_short`).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const EVERY_S := 0.1             # the shot is solved anew this often while drawn
const SHOW_M := 0.08
const SHORT_M := 1.5             # a throw that comes down this far before the mark falls short of it
const FALL_S := 5.0
const FALL_STEP_S := 0.05

var mark := {}                   # {drift, land, aim, flight_s} of the last solve, {} when no feather stands (tests)
var _t := 0.0
var _told := false
var _told_far := false


## The wind on what `variant` the host's player looses now (m/s2).
static func push(host: Object, variant: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return WeatherActs.arrow_push(host) * RangedArrowProjectile.wind_take(variant)


## Where the shot `shot` (LivingValley._solve_shot) lands in this wind: {drift, land, aim, flight_s}.
static func landing(shot: Dictionary, accel: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vel: Vector3 = shot["velocity"]
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd landing:31")
	var aim: Vector3 = shot["aim_point"]
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd landing:32")
	var away: Vector3 = aim - (shot["muzzle"] as Vector3)
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd landing:33")
	var t := Vector2(away.x, away.z).length() / maxf(1.0, Vector2(vel.x, vel.z).length())
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd landing:34")
	var drift := RangedArrowProjectile.wind_drift(accel, vel, t)
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd landing:35")
	return {"drift": drift, "land": aim + drift, "aim": aim, "flight_s": t}


## Where a throw sent off with `vel` comes down, when that is clearly before the mark of `shot`; {} when it gets there. Its own
## way is followed, against whatever stands in it.
static func falls_short(shot: Dictionary, vel: Vector3, accel: Vector3, space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var from: Vector3 = shot["muzzle"]
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd falls_short:42")
	var aim: Vector3 = shot["aim_point"]
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd falls_short:43")
	var far := Vector2(aim.x - from.x, aim.z - from.z).length()
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd falls_short:44")
	var was := from
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd falls_short:45")
	var t := 0.0
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd falls_short:46")
	while t < FALL_S:
		t += FALL_STEP_S
		var at := from + vel * t + Vector3.DOWN * (0.5 * RangedArrowProjectile.GRAVITY * t * t) + RangedArrowProjectile.wind_drift(accel, vel, t)
		var hit := RangedArrowProjectile.shot_ray(space, PhysicsRayQueryParameters3D.create(was, at, AimSolver.AIM_MASK, exclude)) if space != null else {}
		if not hit.is_empty():
			at = hit["position"]
		var gone := Vector2(at.x - from.x, at.z - from.z).length()
		if gone >= far - SHORT_M:
			return {}
		if not hit.is_empty():
			return {"drift": Vector3.ZERO, "land": at, "aim": aim, "flight_s": t, "short_m": far - gone, "vel": vel, "from": from}
		was = at
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd falls_short:58")
	return {}


## Every frame of a fight's tick. `ready` {speed, variant} is what he is about to loose, {} when nothing is drawn.
func tick(host: LivingValley, dt: float, ready: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if ready.is_empty() or host.aim_hud == null:
		_clear(host)
		_t = 0.0
		return
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:67")
	_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:68")
	if _t > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:70")
	_t = EVERY_S
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:71")
	var accel := push(host, String(ready["variant"]))
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:72")
	var thrown := bool(ready.get("thrown", false))
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:73")
	if accel == Vector3.ZERO and not thrown:
		_clear(host)
		return
	# (asked as the body asks: while the button is down the shot follows the lens)
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:77")
	var shot := host._solve_shot(float(ready["speed"]), RangedArrowProjectile.GRAVITY, 0.55, not host.player_actor.fsm.charging)
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:78")
	if thrown:
		var short := falls_short(shot, host._throw_velocity(shot, String(ready["variant"])), accel, host.player_actor.get_world_3d().direct_space_state, host._player_shot_exclude())
		if not short.is_empty():
			mark = short
			host.aim_hud.set_wind_mark(true, mark["land"])
			if not _told_far and host.hud != null:
				_told_far = true
				host.hud.show_toast(UiStrings.new().tr_key("notice.throw_too_far"))
			return
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:87")
	mark = landing(shot, accel)
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:88")
	if (mark["drift"] as Vector3).length() < SHOW_M:
		_clear(host)
		return
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:91")
	host.aim_hud.set_wind_mark(true, mark["land"])
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd tick:92")
	if not _told and host.hud != null:
		_told = true
		host.hud.show_toast(ScreenWords.w("valley.wind_aim.the_wind_takes_your_shots"))


func _clear(host: LivingValley) -> void:
	var zzt := Time.get_ticks_usec()
	if mark.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd _clear:100")
	mark = {}
	zzt = LoadTrace.zz(zzt, "valley_wind_aim.gd _clear:101")
	if host.aim_hud != null:
		host.aim_hud.set_wind_mark(false)
