extends Node
## The first picture inside the Flagon (first look, round four). From the doorway the fire stands 40 degrees to one side
## and the bar 40 to the other: no lens at the usual distance sees both without the door's posts filling a third of the
## picture. So the one who comes in is seen from closer, with a wider view, until they walk or look about; then the lens
## goes to where this player keeps it, in about a second and a half. One per player controller, presentation only.

const BOOM_M := 1.75
const WIDER_DEG := 15.0
const SETTLE_S := 1.5
const WALKED_MPS := 0.4
const LOOKED_RAD := 0.12

var pc: PlayerController = null
var k := 1.0                 # how much of the view is left
var _boom := 0.0
var _yaw := 0.0
var _going := false


static func start(p_pc: PlayerController, host: Node) -> Node:
	var old := host.get_node_or_null(^"ArrivalView")
	if old != null:
		old.call(&"finish")
		host.remove_child(old)
		old.queue_free()
	var v: Node = new()
	v.name = "ArrivalView"
	v.set(&"pc", p_pc)
	host.add_child(v)
	v.call(&"_take")
	return v


func _take() -> void:
	_boom = BOOM_M - pc.tp_distance
	_yaw = pc.cam_yaw
	pc.tp_distance += _boom
	pc.tp_fov_offset += WIDER_DEG
	pc._reset_tp_blend()


func _give(part: float) -> void:
	pc.tp_distance -= _boom * part
	pc.tp_fov_offset -= WIDER_DEG * part
	k -= part


func finish() -> void:
	if pc != null and is_instance_valid(pc) and k > 0.0:
		_give(k)
	k = 0.0
	set_process(false)


func _process(dt: float) -> void:
	if pc == null or not is_instance_valid(pc) or pc.actor == null:
		return queue_free()
	var v := pc.actor.velocity
	_going = _going or Vector2(v.x, v.z).length() > WALKED_MPS or absf(angle_difference(_yaw, pc.cam_yaw)) > LOOKED_RAD
	if _going:
		_give(minf(k, minf(dt, 0.05) / SETTLE_S))
		if k <= 0.0001:
			finish()
			queue_free()
