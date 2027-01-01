extends "res://tests/world/test_out_of_the_water.gd"
## The millpond's jetty on the ground of an older journey (land revision 1), where the river shoals under the boards: a man of
## 1.6 m stood jammed there between the bed and the deck, and no stroke moved him. He stoops by himself now (RigActor `stoops`).
##   J1  from the places by it that an old journey may be saved in he is ashore as a player steers him, in cloth and in plate
##   J2  under the walk the bank closes in on him like any corner: pressed home into it he is never held, he goes out the way he came in
##   J3  (fault) with the stoop taken from him one of the places of J1 holds him again
## godot --headless --fixed-fps 60 --path game --script res://tests/world/test_old_jetty.gd

const JETTY := Vector2(-64.4, 31.9)
const UNDER: Array[Vector2] = [Vector2(-62.5, 30.2), Vector2(-61.9, 29.6)]
## The way he came in: the walk has fender posts on both its sides and the head all round; between them it is open at the head's corner
## by the shore. West along the walk, round that corner, out.
const WAY_OUT: Array[Vector2] = [Vector2(-65.4, 30.2), Vector2(-65.3, 31.9), Vector2(-63.5, 32.1)]
const LEG_S := 10.0
const OUT_S := 25.0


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


## Makes for `to` as one does who sees where he is going: straight, and when a second brings him no nearer, half a second to one side,
## then the other. Seconds until he is there, LEG_S if not.
func _make_for(to: Vector2) -> float:
	var t := 0
	var best := INF
	var vain := 0
	var side := 1.0
	while t < int(LEG_S * 60.0):
		var d := to - Vector2(_a.global_position.x, _a.global_position.z)
		if d.length() < 0.6:
			return t / 60.0
		if d.length() < best - 0.1:
			best = d.length()
			vain = 0
		else:
			vain += 10
		if vain >= 60:
			await _press(d.orthogonal() * side - d * 0.3, 30)
			t += 30
			side = -side
			vain = 0
			best = INF
		await _press(d, 10)
		t += 10
	return LEG_S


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
			var told := ""
			var s := 0.0
			for q in WAY_OUT.size():
				var t := await _make_for(WAY_OUT[q])
				s += t
				told += "%s %.1f s%s" % [", " if q > 0 else "", t, "" if t < LEG_S else " and not there, at %s" % _a.global_position.snappedf(0.01)]
			s += await _steered(_bank(WAY_OUT[-1]), _lv.world.water_level)
			_ok("J2", s < OUT_S, "%.0f kg, under the boards at %s, pressed home at %s: west, round the corner and out in %s; ashore after %.1f s at %s" % [kg, p, at.snappedf(0.01), told, s, _a.global_position.snappedf(0.1)])
	_a.stoops = false
	var held := await _player_round(0.0, near)
	_ok("J3", int(held[0]) > 0, "(fault) without the stoop %d of the %d places keep him longer than %.0f s (longest %.1f)" % [held[0], near.size(), PLAYER_S, held[1]])
	print("SUMMARY test_old_jetty: %d failed" % _fails)
	quit(0 if _fails == 0 else 1)
