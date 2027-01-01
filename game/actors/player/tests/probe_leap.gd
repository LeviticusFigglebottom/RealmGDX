extends "res://actors/player/tests/test_room_lens.gd"
## Every leap of the lens over 0.3 m, and why (FAIL lines).
var _n_end := 0
var _why := ["", "", ""]


func _look(pc: PlayerController, was: Vector3, own: float, where: String) -> void:
	super(pc, was, own, where)
	_why.append(pc.room_lens.why)
	if "looks round at the other corner" in where and RoomLens.before == 0 and RoomLens.on and not pc.in_interior_view():
		_n_end += 1
		if _n_end > 105 and _n_end < 245 and _n_end % 3 == 0:
			print("  [FAIL] END %d yaw %.0f :: %s" % [_n_end, rad_to_deg(pc.cam_yaw), pc.room_lens.why])
	_why.pop_front()
	if was.is_finite() and own <= 0.0 and pc.own_view_t <= 0.0 and was.distance_to(pc.cam.global_position) > 0.45 and RoomLens.before == 0 and RoomLens.on:
		print("  [FAIL] LEAP %.2f %s at %s yaw %.0f :: %s || %s >> %s" % [was.distance_to(pc.cam.global_position), where, pc.actor.global_position.snappedf(0.01), rad_to_deg(pc.cam_yaw), _why[0], _why[1], _why[2]])


func _judge(name: String, planted := false) -> int:
	print("  [FAIL] SUM %s before %d: eyes %d of %d, changes %d (%d turning), middle %d, wall %d, cut %d, leap %.2f; %s" % [name, RoomLens.before, _s.out, _s.ticks, _s.changes, _s.turning, _s.middle, _s.wall, _s.cut, _s.leap, _s.where])
	return super(name, planted)


func _done(pc: PlayerController) -> void:
	if RoomLens.before != 0 or _s.ticks < 910 and _s.ticks > 890:
		print("  [FAIL] SUM plant %d: eyes %d of %d, changes %d (%d turning), middle %d, leap %.2f; %s" % [RoomLens.before, _s.out, _s.ticks, _s.changes, _s.turning, _s.middle, _s.leap, _s.where])
	await super(pc)
