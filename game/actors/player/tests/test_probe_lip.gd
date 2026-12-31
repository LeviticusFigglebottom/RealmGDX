extends "res://actors/player/tests/test_work_free.gd"
## godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_probe_lip.gd
func _rows() -> void:
	_notch(Vector3(0, 40, 0), 66.0, 1.0)
	_behind(Vector3(0, 40, 0), 66.0, 1.0)
	for way: int in [0]:
		for hop: bool in [false]:
			var a := RigWorld.spawn_actor(_host, Vector3(0, 40.42, 0), 0.0, _mat, _mat, RigParts.villager(), &"blade", 7902)
			a.collision_mask = 1
			a.collision_layer = 0
			a.standalone = false
			a.slot = 0
			for t in 180:
				a.move_dir = Vector3.LEFT.rotated(Vector3.UP, TAU * float(way) / 8.0)
				a.want_jump = hop and t % 25 == 5
				a.tick(1.0 / 60.0)
				if t % 8 == 0:
					var ups: Array = [0.12, 0.25, 0.4, 0.6].map(func(l: float) -> int: return int(a.test_move(a.global_transform, Vector3.UP * l, null, 0.001)))
					var lefts: Array = [0.3, 0.6, 1.0].map(func(l: float) -> int: return int(a.test_move(a.global_transform.translated(Vector3.UP * 0.6), Vector3.LEFT * l, null, 0.001)))
					print("FAIL-LIST O %d %s %d %s v %s floor %d t %.2f way %s freed %d stood %.2f low %.2f up %s left %s" % [way, hop, t, (a.global_position - Vector3(0, 40, 0)).snappedf(0.01), a.velocity.snappedf(0.1), int(a.is_on_floor()), a._wedge_t, a._wedge_way.map(func(w: Vector3) -> Vector3: return (w - Vector3(0, 40, 0)).snappedf(0.01)), a.freed, a._stood_y, a._wedge_low, ups, lefts])
				await physics_frame
			a.free()
	_fails = 1
