extends Node3D
## A thing carried by a ring or a bail (a lantern, a pail): it hangs plumb from the fist whatever the arm does, and
## turns with its bearer. AiProps puts the model under this node.


func _process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var hand := get_parent() as Node3D
	zzt = LoadTrace.zz(zzt, "hanging_prop.gd _process:8")
	if hand == null:
		return
	zzt = LoadTrace.zz(zzt, "hanging_prop.gd _process:10")
	var fwd := hand.global_basis.z
	zzt = LoadTrace.zz(zzt, "hanging_prop.gd _process:11")
	fwd.y = 0.0
	zzt = LoadTrace.zz(zzt, "hanging_prop.gd _process:12")
	if fwd.length_squared() < 1e-4:
		fwd = hand.global_basis.y
		fwd.y = 0.0
	zzt = LoadTrace.zz(zzt, "hanging_prop.gd _process:15")
	if fwd.length_squared() < 1e-4:
		return
	zzt = LoadTrace.zz(zzt, "hanging_prop.gd _process:17")
	var s := global_basis.get_scale()
	zzt = LoadTrace.zz(zzt, "hanging_prop.gd _process:18")
	global_basis = Basis.looking_at(-fwd.normalized(), Vector3.UP).scaled(s)
