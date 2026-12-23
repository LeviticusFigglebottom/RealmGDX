class_name HandRests
extends RefCounted
## Where a sitter's hands lie when they do nothing: on the thigh, on the edge of the table before him, or round his tankard.
## The pose says how much a hand rests (`rest_r`, `rest_l`: 1 wholly; RigAnimator, less of it while the hand has something to
## do) and that he drinks (`cup`: more than 0 while the tankard is off the table). The places are the body's own, whatever its
## size: the drawn thigh, the board's height. After the pose (VoxelRig.set_pose), like the hands on a haft.
## His tankard is one of the table's (TableThings): in his hand it is gone from there, and it comes back to where it stood.
## Who has no table has one of his own, on his knee between the draughts.

const S := 1.0 / 16.0
const ALONG := 0.60                # how far down the thigh the palm lies
const PALM := 0.055                # from the wrist to the middle of the palm
const THIGH := 0.085               # from the thigh's bone to the palm, cloth between
const REACH := 0.36                # a table further before him than this is not his
const BOARD := 0.035               # the wrist over the board
const EASE_S := 0.4
const DRINKS_S := 0.02

var rig: VoxelRig
var edge := INF                    # how far before him his table begins, and how high its board is (metres, his own frame)
var board := 0.0
var left_on_table := false         # one hand on the board, or both on his knees
var table: TableThings
var cup := -1                      # his tankard among the table's things
var _item: Node3D                  # a tankard in his hand that this put there
var _own := false                  # it is not from any table
var _from: Array[Transform3D] = [Transform3D(), Transform3D()]     # where the hands were when their place changed (his frame)
var _last: Array[Transform3D] = [Transform3D(), Transform3D()]
var _eased := 1.0
var _ms := 0
static var _fit := Transform3D(Basis.from_scale(Vector3.ONE))
static var _fit_known := false


func _init(p_rig: VoxelRig) -> void:
	rig = p_rig


## He sits: `p_edge`, `p_board` as above (INF: no table), `who` he is, for his tankard. `drinks`: he has one.
func sit(who: int, p_edge: float, p_board: float, p_table: TableThings, drinks: bool) -> void:
	rise()
	edge = p_edge
	board = p_board
	left_on_table = who % 3 != 0
	table = p_table
	if drinks and table != null and edge < REACH and is_instance_valid(rig) and rig.is_inside_tree():
		var g := rig.global_transform
		var yaw := g.basis.get_euler().y
		for at: Vector3 in [Vector3(-0.17, board, edge + 0.17), Vector3(-0.10, board, edge + 0.20), Vector3(-0.24, board, edge + 0.15),
				Vector3(-0.02, board, edge + 0.15), Vector3(-0.15, board, edge + 0.10)]:
			cup = table.claim(maxi(1, who), g * at, yaw + 0.55)
			if cup >= 0:
				break


## He gets up, or something else happens to him: the tankard is back on its table.
func rise() -> void:
	put_down()
	if cup >= 0 and is_instance_valid(table):
		table.release(cup)
	cup = -1
	edge = INF
	_own = false


## Takes the tankard. False when there is none.
func lift() -> bool:
	if is_instance_valid(_item):
		return true
	if rig.held(&"weapon_r") != null or (cup < 0 and not _own):
		return false
	_item = AiProps.make_prop(&"tankard")
	if _item == null:
		return false
	rig.hold(&"weapon_r", _item)
	if cup >= 0:
		table.take(cup, true)
	return true


func put_down() -> void:
	if is_instance_valid(_item) and rig.held(&"weapon_r") == _item:
		rig.hold(&"weapon_r", null)
	_item = null
	if cup >= 0 and is_instance_valid(table):
		table.take(cup, false)


func lifted() -> Node3D:
	return _item if is_instance_valid(_item) else null


## Round a tankard that stands: the hand is closed though nothing hangs in it (VoxelRig._hands_step).
var round_cup := false


## The hands go to a new place from where they are now, and do not jump there.
func ease_from_here() -> void:
	_from = _last.duplicate()
	_eased = 0.0


## After the pose: `pose` as RigAnimator and those after it left it.
func step(pose: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	var dt := clampf((now - _ms) / 1000.0, 0.0, 0.1)
	_ms = now
	if not pose.has(&"rest_r"):
		if edge < INF or is_instance_valid(_item):
			rise()
		if round_cup:
			round_cup = false
			rig.hands_changed()
		return
	if cup >= 0 and not (is_instance_valid(table) and table.standing(cup)):
		put_down()                             # the table is gone from under it
		cup = -1
	_eased = minf(1.0, _eased + dt / EASE_S)
	var drinks := (pose.get(&"cup", Vector3.ZERO) as Vector3).x
	if pose.has(&"cup") and cup < 0 and edge == INF and not _own:
		_own = true                            # no table: he keeps it on his knee
	var wr := (pose[&"rest_r"] as Vector3).x
	if drinks > DRINKS_S or (_own and pose.has(&"cup")):
		lift()
	elif is_instance_valid(_item) and wr > 0.98 and _eased >= 1.0 and not rig.busy_with(_item):
		put_down()
	var closed := false
	for i in 2:
		var side: StringName = &"_r" if i == 0 else &"_l"
		var w := (pose.get(&"rest_r" if i == 0 else &"rest_l", Vector3.ZERO) as Vector3).x
		var it := rig.held(&"weapon_r" if i == 0 else &"weapon_l")
		var mine := i == 0 and (is_instance_valid(_item) or (it == null and cup >= 0) or (it != null and String(it.name).begins_with("Prop_tankard")))
		if it != null and not mine:
			w = 0.0
		var hand := rig.bones[StringName("hand" + side)] as Node3D
		var inv := rig.global_transform.affine_inverse()
		if w > 0.001 or _eased < 1.0:
			var was := inv * hand.global_transform
			var to := was
			if w > 0.001:
				var at := _cup_hand() if mine else _flat(-1.0 if i == 0 else 1.0)
				to = Transform3D(Basis(was.basis.get_rotation_quaternion().slerp(at.basis.get_rotation_quaternion(), w)).scaled(was.basis.get_scale()), was.origin.lerp(at.origin, w))
				closed = closed or (mine and it == null and w > 0.6)
			if _eased < 1.0:
				var k := smoothstep(0.0, 1.0, _eased)
				to = Transform3D(Basis(_from[i].basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), k)).scaled(was.basis.get_scale()), _from[i].origin.lerp(to.origin, k))
			var g := rig.global_transform * to
			var torso := rig.bones[&"torso"] as Node3D
			rig.reach(side, g.origin, torso.global_transform * Vector3(-0.55 if i == 0 else 0.55, -0.15, -0.30), 0.0, 1.4 * S)
			hand.global_basis = g.basis
		_last[i] = inv * hand.global_transform
	if closed != round_cup:
		round_cup = closed
		rig.hands_changed()


## An open hand lying palm down, in his frame: on the board, or on his thigh. `out`: -1 the right, 1 the left.
func _flat(out: float) -> Transform3D:
	var f: Vector3
	var up := Vector3.UP
	var at: Vector3
	if edge < REACH and (out > 0.0) == left_on_table:
		f = Vector3(-out * 0.42, 0, 1).normalized()
		at = Vector3(out * 0.19, board + BOARD, edge + 0.045)
	else:
		var inv := rig.global_transform.affine_inverse()
		var sfx := "r" if out < 0.0 else "l"
		var hip := inv * (rig.bones[StringName("upper_leg_" + sfx)] as Node3D).global_position
		var knee := inv * (rig.bones[StringName("lower_leg_" + sfx)] as Node3D).global_position
		var leg := knee - hip
		f = (leg.normalized() + Vector3(-out * 0.22, 0, 0)).normalized()
		up = (Vector3.UP - f * f.y).normalized()
		at = hip + leg * ALONG + up * THIGH - f * PALM
	# the hand hangs along -y with its thumb at +z; its palm is +x on the right, -x on the left
	var y := -f
	var x := up * out
	return Transform3D(Basis(x, y, x.cross(y)), at)


## The hand that holds his tankard where it stands on the table, or on his knee.
func _cup_hand() -> Transform3D:
	var inv := rig.global_transform.affine_inverse()
	var stands: Transform3D
	if cup >= 0:
		stands = inv * table.xf(cup)
	else:
		var hip := inv * (rig.bones[&"upper_leg_r"] as Node3D).global_position
		var knee := inv * (rig.bones[&"lower_leg_r"] as Node3D).global_position
		stands = AiProps.tankard_at(hip.lerp(knee, 0.72) + Vector3(0.02, THIGH - 0.02, 0), 0.55)
	return stands * _hold()


## From the tankard's mesh to the hand that holds it, as VoxelRig.hold hangs it there.
func _hold() -> Transform3D:
	if not _fit_known:
		var p := AiProps.make_prop(&"tankard")
		_fit = p.transform
		_fit_known = true
		p.free()
	var sock := rig.sockets[&"weapon_r"] as Node3D
	var hand := rig.bones[&"hand_r"] as Node3D
	var mesh := sock.global_transform * Transform3D(sock.basis.inverse(), Vector3.ZERO) * _fit
	return mesh.affine_inverse() * hand.global_transform


## Looks for the table before him: boards at a table's height within reach of his seat.
static func find_table(body: Node3D) -> Vector2:
	var space := body.get_world_3d().direct_space_state
	var g := body.global_transform.orthonormalized()
	for i in 14:
		var z := 0.10 + 0.02 * i
		var q := PhysicsRayQueryParameters3D.create(g * Vector3(0.12, 0.98, z), g * Vector3(0.12, 0.60, z), 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and (hit.normal as Vector3).y > 0.9:
			return Vector2(z, (g.affine_inverse() * (hit.position as Vector3)).y)
	return Vector2(INF, 0.0)
