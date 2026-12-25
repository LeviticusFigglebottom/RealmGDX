extends Node3D
## A thing carried by a ring or a bail (a lantern, a pail): it hangs plumb from the fist whatever the arm does, and
## turns with its bearer. AiProps puts the model under this node.


func _process(_dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q16(_dt)
	ValleyLife.QE("hanging_prop._process", _qt)


func _process_q16(_dt: float) -> void:
	var hand := get_parent() as Node3D
	if hand == null:
		return
	var fwd := hand.global_basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 1e-4:
		fwd = hand.global_basis.y
		fwd.y = 0.0
	if fwd.length_squared() < 1e-4:
		return
	var s := global_basis.get_scale()
	global_basis = Basis.looking_at(-fwd.normalized(), Vector3.UP).scaled(s)
