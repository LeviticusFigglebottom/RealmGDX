class_name LedWalk
extends RefCounted
## He goes somewhere by himself, on his feet and round what stands there: RigActor steps it instead of the keys. A step of the
## player's own, any act or a blow ends it, and it gives up where he gets no further.

const NEAR := 0.14
const MPS := 2.4
const MOST_S := 6.0
const STUCK_S := 0.6

var way: Array[Vector3] = []
var then := Callable()            # called with true when he is there, with false when he could get no further

var _t := 0.0
var _best := INF
var _best_t := 0.0
var _hit: Dictionary = {}
var _let_go := false


func _init(a: RigActor, way_: Array[Vector3], then_: Callable) -> void:
	way = way_
	then = then_
	_hit = a.last_hit


## One tick. False: it is over.
func step(a: RigActor, dt: float) -> bool:
	var asks := a.move_dir.length_squared() > 0.01
	_let_go = _let_go or not asks
	if asks and _let_go or not is_same(_hit, a.last_hit) or a.is_down() or a.is_swimming or a.carrier != null:
		return false
	_t += dt
	var to := Vector3(way[0].x - a.global_position.x, 0.0, way[0].z - a.global_position.z)
	if to.length() < NEAR:
		way.remove_at(0)
		_best = INF
		_best_t = _t
		if way.is_empty():
			then.call_deferred(true)
			return false
		to = Vector3(way[0].x - a.global_position.x, 0.0, way[0].z - a.global_position.z)
	if to.length() < _best - 0.03:
		_best = to.length()
		_best_t = _t
	if _t > MOST_S or _t - _best_t > STUCK_S:
		then.call_deferred(false)
		return false
	var v := to.normalized() * minf(MPS, to.length() / dt)
	a.velocity = Vector3(v.x, a.velocity.y - 9.8 * dt if not a.is_on_floor() else -0.5, v.z)
	a.move_and_slide()
	a.face_yaw = atan2(to.x, to.z)
	a.rotation.y = rotate_toward(a.rotation.y, a.face_yaw, 8.0 * dt)
	return true
