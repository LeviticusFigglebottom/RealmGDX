extends "res://tests/world/test_out_of_the_water.gd"
## The millpond's jetty on the ground of an older journey (land revision 1), where the river shoals under the boards: a man of
## 1.6 m stood jammed there between the bed and the deck, and no stroke moved him. He stoops by himself now (RigActor `stoops`).
##   J1  from the places by it that an old journey may be saved in he is ashore as a player steers him, in cloth and in plate
##   J2  under the boards the bank closes in on him like any corner: pressed home into it he can always go back the way he came; and
##       from deep under the head, which its fender posts close all round but at the shore's corner, he is out by that corner and ashore
##   J3  (fault) with the stoop taken from him one of the places of J1 holds him again
## godot --headless --fixed-fps 60 --path game --script res://tests/world/test_old_jetty.gd

const JETTY := Vector2(-64.4, 31.9)
const UNDER: Array[Vector2] = [Vector2(-62.5, 30.2), Vector2(-61.9, 29.6)]
const BACK_M := 1.5                    # so far he must come in three seconds


func _put(p: Vector2, kg: float) -> void:
	_lv.world.teleport_player(_a, Vector3(p.x, _lv.world.water_level - FEET_M + 0.05, p.y))
	_lv.session.swim.set_armour_mass(_lv.local_slot, kg)
	await _wait(20)


## Holds the stick `way` for `n` ticks, jumping while he is wet. How far that took him.
func _press(way: Vector2, n: int) -> float:
	var from := _a.global_position
	Input.action_press(&"move_forward")
	_lv.player_ctrl.cam_yaw = atan2(-way.x, -way.y)
	_lv.player_ctrl.cam_pitch = -0.09
	for _i in n:
		if _a.in_water:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		await physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"jump")
	return Vector2(_a.global_position.x - from.x, _a.global_position.z - from.z).length()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var tmp := OS.get_user_data_dir().path_join("test_old_jetty")
	DirAccess.make_dir_recursive_absolute(tmp)
	_lv = await preload("res://tests/saves/home_land_lib.gd").open(self, tmp, {"seed": 1, "home_land_seed": 1, "home_land_rev": 1})
	var o := ValleyOrientation.of(_lv)
	if o != null:
		if ValleyOrientation.is_asking(_lv):
			o.call("_on_road_choice", "skip")
		o.choose("skip")
	_a = _lv.player_actor
	_ok("J0", _lv.world.landscape.voxel_field.land_rev == 1, "the ground of an older journey: revision %d" % _lv.world.landscape.voxel_field.land_rev)
	var near: Array[Vector2] = PLACES.filter(func(p: Vector2) -> bool: return p.distance_to(JETTY) < 14.0)
	near.append_array([JETTY, Vector2(-62.5, 28.4), Vector2(-66.0, 34.0)])
	for kg: float in [0.0, PLATE_KG]:
		var st := await _player_round(kg, near)
		_ok("J1", near.size() >= 5 and int(st[0]) == 0, "%.0f kg: ashore from %d places by the jetty, %d of them later than %.0f s (longest %.1f)" % [kg, near.size(), st[0], PLAYER_S, st[1]])
		for p in UNDER:
			await _put(p, kg)
			var home := _bank(p)
			await _press(home - p, 200)
			var at := _a.global_position
			var back := await _press(p - home, 180)
			var out := 180
			while out < 480 and Vector2(_a.global_position.x - at.x, _a.global_position.z - at.z).length() < 6.0:
				await _press(p - home, 15)
				out += 15
			var from := Vector2(_a.global_position.x, _a.global_position.z)
			var ticks := 0                      # the row of fender posts round the head is closed but at the shore's corner: out by that
			while ticks < 480 and Vector2(_a.global_position.x, _a.global_position.z).distance_to(JETTY) > 0.8:
				await _press(JETTY - Vector2(_a.global_position.x, _a.global_position.z), 10)
				ticks += 10
			var s := ticks / 60.0 + await _steered(_bank(JETTY), _lv.world.water_level)
			_ok("J2", back > BACK_M and s < 20.0, "%.0f kg, under the boards at %s, pressed home at %s: %.1f m back in three seconds, at %s after %.1f, ashore by the open corner %.1f s later at %s" % [kg, p, at.snappedf(0.01), back, from.snappedf(0.1), out / 60.0, s, _a.global_position.snappedf(0.1)])
	_a.stoops = false
	var held := await _player_round(0.0, near)
	_ok("J3", int(held[0]) > 0, "(fault) without the stoop %d of the %d places keep him longer than %.0f s (longest %.1f)" % [held[0], near.size(), PLAYER_S, held[1]])
	print("SUMMARY test_old_jetty: %d failed" % _fails)
	quit(0 if _fails == 0 else 1)
