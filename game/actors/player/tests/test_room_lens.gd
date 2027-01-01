extends "res://actors/player/tests/test_whole_or_gone.gd"
## The third-person lens under a roof (RoomLens): two steady states, ROOM and OUT.
##   RL1  he goes round a small house (4.4 by 5 m, a chimney, a table, a post, a stair) and round the Flagon's upper floor (passage, four small
##        rooms): at most CHANGES changes, and none while he stands and looks round once ROOM or OUT is settled there
##   RL2  while he is in the picture his hips and crown are, and with a short arm he stands to the left or right (but while the lens changes shoulders)
##   RL3  the lens moves evenly: at most LEAP_M in a tick
##   RL4  with his back to a wall he is still in the picture, and between him and the lens is no stone but what is no thicker than a post
##   RL8  the lens is never in a wall or past one; planted (RoomLens.into_walls): seen
##   RL9  a door's leaf gives way before the lens where a room is behind it, not with the open there; a thin wall does not
##   RL10 the lens never turns his view: his yaw is as he left it, and the picture looks along it ("forward" goes into it); planted (turns): seen
##   RL5  a post behind him does not move the lens
##   RL6  a niche that leaves no room: his own eyes, once, and ROOM again only a stride away and a second later
##   RL7  planted (RoomLens.on false): RL1 or RL2 is red; and the three ways of before (RoomLens.before), each by the row that saw it
## Run: godot --headless --path game --script res://actors/player/tests/test_room_lens.gd   (exit = failed checks)

const RoomLens := preload("res://actors/player/room_lens.gd")
const Film := preload("res://tools/visual_audit/close_lens_film.gd")
const CHANGES := 3
const STEP_M := 0.45
var _s := {}


func _reset() -> void:
	_s = {"ticks": 0, "out": 0, "changes": 0, "turning": 0, "cut": 0, "wall": 0, "wall_at": "", "middle": 0, "mid_at": "", "leap": 0.0, "askew": 0.0, "where": "", "cut_at": "", "leap_at": "", "was": -1}


func _look(pc: PlayerController, was: Vector3, own: float, where: String) -> void:
	var rig := pc.actor.rig
	var seen := pc.own_view_t <= 0.0 and rig.fade < 0.5
	_s.ticks += 1
	_s.out += int(pc.own_view_t >= 1.0)
	var state := 1 if pc.own_view_t >= 1.0 else (0 if seen else int(_s.was))
	if int(_s.was) >= 0 and state != int(_s.was):
		_s.changes += 1
		_s.where += "%s: %s; " % [where, "his eyes" if state == 1 else "in the picture"]
		if "looks round" in where:
			_s.turning += 1
	_s.was = state
	if pc._mix <= 0.0:
		var z := pc.cam.global_basis.z
		_s.askew = maxf(_s.askew, absf(rad_to_deg(angle_difference(pc.steps_yaw(), atan2(z.x, z.z)))))
	if Film.past_a_wall(pc):
		_s.wall += 1
		if String(_s.wall_at).length() < 300:
			_s.wall_at += "%s arm %.2f own %.1f mix %.1f; " % [where, pc.cam_hit_distance, pc.own_view_t, pc._mix]
	if seen:
		var inv := pc.cam.global_transform.affine_inverse()
		var k := tan(deg_to_rad(pc.cam.fov) * 0.5)
		var hips := inv * (rig.bones[&"torso"] as Node3D).global_position
		var head := inv * ((rig.bones[&"head"] as Node3D).global_transform * Vector3(0, 0.2, 0))
		var y := func(v: Vector3) -> float: return v.y / (k * maxf(-v.z, 0.01))
		if y.call(hips) < -1.0 or y.call(head) > 1.0 or hips.z > 0.0:
			_s.cut += 1
			_s.cut_at = "%s (hips %.2f, crown %.2f, arm %.2f)" % [where, y.call(hips), y.call(head), pc.cam_hit_distance]
		if pc.cam_hit_distance < 2.4 and absf(head.x / (k * 16.0 / 9.0 * maxf(-head.z, 0.01))) < 0.2:
			_s.middle += 1
			if int(_s.middle) % 40 == 1 and String(_s.mid_at).length() < 400:
				_s.mid_at += "%s arm %.2f raised %.2f side %.2f narrow %.1f; " % [where, pc.cam_hit_distance, pc.room_lens._raise, pc.room_lens.side, pc.room_lens._narrow]
	if was.is_finite() and own <= 0.0 and pc.own_view_t <= 0.0:
		var d := was.distance_to(pc.cam.global_position)
		if d > float(_s.leap):
			_s.leap = d
			_s.leap_at = "%s, arm %.2f of %.2f, raised %.2f, side %.2f, by %s" % [where, pc.cam_hit_distance, pc.room_lens.room_m, pc.room_lens._raise, pc.room_lens.side, (pc.cam.global_position - was).snappedf(0.01)]


func _cottage(at: Vector3, into: Node3D, floor_too := false) -> void:
	for sx: float in [-1.0, 1.0]:
		_wall(at + Vector3(sx * 2.35, 1.3, 0), Vector3(0.3, 2.6, 5.6), into)
		_wall(at + Vector3(0, 1.3, sx * 2.65), Vector3(5.0, 2.6, 0.3), into)
	_wall(at + Vector3(0, 2.75, 0), Vector3(5.0, 0.3, 5.6), into)
	if floor_too:
		_wall(at + Vector3(0, -0.15, 0), Vector3(5.0, 0.3, 5.6), into)
	_wall(at + Vector3(1.8, 1.3, -1.0), Vector3(0.8, 2.6, 1.4), into)            # the chimney
	_wall(at + Vector3(0.2, 0.4, -0.2), Vector3(0.9, 0.8, 1.3), into)            # a table
	_wall(at + Vector3(-0.9, 1.3, 1.0), Vector3(0.2, 2.6, 0.2), into)            # a post
	_wall(at + Vector3(-1.95, 0.9, -1.9), Vector3(0.5, 1.8, 1.0), into)          # a cupboard


func _player(arena: Node3D, at: Vector3, view: bool) -> PlayerController:
	var pc: PlayerController = RigWorld.spawn_player(arena, at, 0.0, arena.get(&"mat"), arena.get(&"glow"))
	for i in 10:
		await physics_frame
	pc.set_view(&"tp")
	pc.set_process(false)
	if view:
		pc.enter_interior(InteriorView.new())
	for i in 30:
		await physics_frame
		pc.update_camera(DT)
	return pc


func _done(pc: PlayerController) -> void:
	pc.enter_interior(null)
	pc.actor.queue_free()
	pc.queue_free()
	await physics_frame


func _judge(name: String, planted := false) -> int:
	var says := "%s: %d ticks, his own eyes %.0f %%, %d changes (%d while he looks round) %s" % [name, _s.ticks, 100.0 * _s.out / maxf(_s.ticks, 1), _s.changes, _s.turning, _s.where]
	var bad := int(_s.changes > CHANGES) + int(_s.cut > 0)
	if planted:
		print("       planted: %s cut %d" % [says, _s.cut])
		return bad
	_ok("RL1", _s.changes <= CHANGES and _s.turning <= 1, says)
	_ok("RL2", _s.cut == 0, "%s: cut in %d ticks %s" % [name, _s.cut, _s.cut_at])
	_ok("RL2", _s.middle * 10 <= _s.ticks, "%s: in the middle of the picture in %d of %d ticks %s" % [name, _s.middle, _s.ticks, _s.mid_at])
	_ok("RL8", _s.wall == 0, "%s: in or behind a wall in %d of %d ticks %s" % [name, _s.wall, _s.ticks, _s.wall_at])
	_ok("RL10", _s.askew <= 4.0, "%s: the picture looks at most %.1f degrees beside where he looks" % [name, _s.askew])
	_ok("RL3", _s.leap <= STEP_M, "%s: at most %.2f m in a tick (%s)" % [name, _s.leap, _s.leap_at])
	return bad


func _round_the_house(arena: Node3D, at: Vector3, view: bool) -> void:
	var pc := await _player(arena, at + Vector3(0.0, 0, 2.0), view)
	_reset()
	pc.cam_yaw = 0.0
	pc.update_camera(0.0)
	for leg: Array in [["the door", Vector2(0, 1.6)], ["the corner by the post", Vector2(-1.6, 1.8)], ["the long wall", Vector2(-1.5, -0.8)], ["the end wall", Vector2(-0.6, -2.0)], ["the chimney", Vector2(0.9, -1.4)],
			["the table", Vector2(1.2, 0.6)], ["the other corner", Vector2(1.7, 2.0)], ["the door again", Vector2(0, 1.6)]]:
		await _to(pc, at, leg[1] * 16.0, "to " + String(leg[0]))
		if String(leg[0]) in ["the corner by the post", "the end wall", "the other corner", "the door again"]:
			for i in 40:                          # he comes to rest
				await physics_frame
				pc.update_camera(DT)
			await _go(pc, Vector3.ZERO, TAU / 5.0, 5.0, "looks round at " + String(leg[0]))
	await _done(pc)


func _round_upstairs(arena: Node3D, u: Vector3) -> void:
	var pc := await _player(arena, u + Vector3(-68, 0, -40) / 16.0, false)
	_reset()
	pc.cam_yaw = PI
	pc.update_camera(0.0)
	for leg: Array in [["the landing", [Vector2(-68, 4)]], ["the passage", [Vector2(12, 4)]], ["the drovers' room", [Vector2(12, -12), Vector2(4, -34)]], ["the passage's end", [Vector2(12, -10), Vector2(12, 4), Vector2(56, 4)]],
			["Marta's room", [Vector2(56, -12), Vector2(70, -36)]], ["the hero's room", [Vector2(56, -10), Vector2(56, 18), Vector2(56, 40)]], ["the merchant's room", [Vector2(56, 14), Vector2(50, 4), Vector2(0, 4), Vector2(0, 18), Vector2(-4, 44)]]]:
		for p: Vector2 in leg[1]:
			await _to(pc, u, p, "to " + String(leg[0]))
		await _go(pc, Vector3.ZERO, TAU / 4.0, 4.0, "looks round in " + String(leg[0]))
	await _done(pc)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var arena := RigArena.new()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	var at: Vector3 = arena.ground(60, 100, 0.0)
	var set_ := Node3D.new()
	arena.add_child(set_)
	_cottage(at, set_)
	await physics_frame
	for view: bool in [false, true]:
		await _round_the_house(arena, at, view)
		_judge("a small house, " + ("a host with its own view" if view else "a host without one"))

	# his back to the end wall, and to the post
	var pc := await _player(arena, at + Vector3(0.6, 0, 2.05), false)
	pc.actor.face_yaw = PI
	pc.cam_yaw = 0.0
	_reset()
	for i in 90:
		await physics_frame
		pc.update_camera(DT)
		_look(pc, Vector3.INF, pc.own_view_t, "his back to the wall")
	_ok("RL4", pc.own_view_t <= 0.0 and _s.cut == 0, "his back to the wall: arm %.2f, his own view %.1f, cut %d %s" % [pc.cam_hit_distance, pc.own_view_t, _s.cut, _s.cut_at])
	var space := pc.actor.get_world_3d().direct_space_state
	_ok("RL4", _s.wall == 0, "his back to the wall: the lens in or behind it in %d ticks" % _s.wall)
	# a door's leaf hung on a wall is a leaf, the wall itself, as thin as a leaf, is none
	var things := Node3D.new()
	arena.add_child(things)
	var far_off := at + Vector3(-14, 9, 0)
	_wall(far_off + Vector3(0, 1.3, -1.5), Vector3(5.0, 2.6, 0.10), things)
	_wall(far_off + Vector3(0.45, 1.0, 1.5), Vector3(0.9, 2.0, 0.06), things)
	_wall(far_off + Vector3(-0.05, 1.3, 1.5), Vector3(0.1, 2.6, 3.0), things)
	await physics_frame
	var was: Vector3 = pc.room_lens.lens
	pc.room_lens.lens = far_off + Vector3(0.5, 1.3, 0)
	pc.room_lens._last = far_off
	_ok("RL9", not pc.room_lens._is_leaf(space, Vector3.BACK, 2.2), "the leaf of a door stays where the open is behind it")
	_wall(far_off + Vector3(0, 3.4, 1.5), Vector3(6.0, 0.2, 6.0), things)
	_wall(far_off + Vector3(0, 1.3, 4.4), Vector3(6.0, 2.6, 0.2), things)        # (a room has a wall at its end)
	await physics_frame
	await physics_frame
	pc.room_lens.lens = far_off + Vector3(0.5, 1.3, 0)
	pc.room_lens._last = far_off
	_ok("RL9", pc.room_lens._is_leaf(space, Vector3.BACK, 2.2), "the leaf of a door on its wall gives way, with a room behind it")
	_ok("RL9", not pc.room_lens._is_leaf(space, Vector3.FORWARD, 2.2), "a wall as thin does not")
	pc.room_lens.lens = far_off + Vector3(2.0, 1.3, 0)
	_ok("RL9", not pc.room_lens._is_leaf(space, Vector3.FORWARD, 2.2), "nor does it beside its end, as at a doorway")
	pc.room_lens.lens = was
	things.queue_free()
	await _done(pc)
	pc = await _player(arena, at + Vector3(-0.9, 0, -0.2), false)
	pc.cam_yaw = 0.0
	for i in 90:
		await physics_frame
		pc.update_camera(DT)
	_ok("RL5", pc.cam_hit_distance > 1.6, "a post 1.1 m behind him: arm %.2f" % pc.cam_hit_distance)
	await _done(pc)

	# a niche: nothing is free behind him or beside him, and it is thin all about (beyond is the open)
	var niche := Node3D.new()
	arena.add_child(niche)
	var n := at + Vector3(12, 8, 0)
	_cottage(n, niche, true)
	for sx: float in [-1.0, 1.0]:
		_wall(n + Vector3(sx * 0.42, 1.3, 2.1), Vector3(0.04, 2.6, 0.9), niche)
	_wall(n + Vector3(0, 1.3, 2.42), Vector3(0.9, 2.6, 0.04), niche)
	await physics_frame
	pc = await _player(arena, n + Vector3(0, 0, 2.05), false)
	pc.cam_yaw = 0.0
	_reset()
	for i in 90:
		await physics_frame
		pc.update_camera(DT)
		_look(pc, Vector3.INF, pc.own_view_t, "in the niche")
	print("       in the niche: his own view %.1f, arm %.2f, changes %d" % [pc.own_view_t, pc.cam_hit_distance, _s.changes])
	await _to(pc, n, Vector2(0, -1.9 * 16.0), "out of the niche")
	for i in 90:
		await physics_frame
		pc.update_camera(DT)
		_look(pc, Vector3.INF, pc.own_view_t, "out of the niche")
	_ok("RL6", _s.changes <= 2 and pc.own_view_t <= 0.0, "into the niche and out: %d changes, now %.1f" % [_s.changes, pc.own_view_t])
	await _done(pc)

	var up := Node3D.new()
	arena.add_child(up)
	var u := at + Vector3.UP * 8.0
	set_.position.y = -60.0
	_upper(u, up)
	await physics_frame
	await _round_upstairs(arena, u)
	_judge("the Flagon's upper floor")
	RoomLens.before = 2
	await _round_upstairs(arena, u)
	RoomLens.before = 0
	_ok("RL7", _s.changes > CHANGES, "planted: room that counts while he turns is seen, %d changes upstairs" % _s.changes)
	up.position.y = -60.0
	set_.position.y = 0.0
	await physics_frame
	await physics_frame

	for way: int in [2, 8, 32]:
		RoomLens.before = way
		await _round_the_house(arena, at, false)
		print("       HOUSE way %d: his eyes %d of %d, %d changes, %d turning, leap %.2f %s" % [way, _s.out, _s.ticks, _s.changes, _s.turning, _s.leap, _s.where])
		if way == 32:
			_ok("RL7", _s.turning > 1, "planted: a lens that rises late over him loses him while he looks round, %d changes" % _s.turning)
	RoomLens.before = 4
	await _round_the_house(arena, at, false)
	RoomLens.before = 0
	_ok("RL7", _s.middle * 10 > _s.ticks, "planted: slow from shoulder to shoulder he is seen in the middle, %d of %d ticks" % [_s.middle, _s.ticks])
	for way: int in [0, 2, 8, 16]:
		RoomLens.before = way
		_reset()
		var in_corner := await _player(arena, at + Vector3(-1.6, 0, 1.8), false)
		await _go(in_corner, Vector3.ZERO, TAU / 5.0, 15.0, "looks round in the corner")
		print("       CORNER way %d: his eyes %d of %d, %d changes %s" % [way, _s.out, _s.ticks, _s.changes, _s.where])
		if way == 16:
			_ok("RL7", _s.leap > STEP_M, "planted: a post met at its corner is a wall, and the lens leaps %.2f m" % _s.leap)
		await _done(in_corner)
	RoomLens.before = 0

	RoomLens.on = false
	await _round_the_house(arena, at, false)
	var bad := _judge("a small house", true)
	RoomLens.on = true
	RoomLens.into_walls = true
	await _round_the_house(arena, at, false)
	RoomLens.into_walls = false
	var walls: int = _s.wall
	RoomLens.turns = 0.6
	_reset()
	pc = await _player(arena, at + Vector3(0.0, 0, 2.0), false)
	for i in 30:
		await physics_frame
		var his := pc.cam_yaw
		pc.update_camera(DT)
		_ok("RL10", is_equal_approx(his, pc.cam_yaw), "the lens turns his own yaw")
		_look(pc, Vector3.INF, pc.own_view_t, "turned")
	RoomLens.turns = 0.0
	_ok("RL10", _s.askew > 20.0, "planted: a picture turned 34 degrees is seen (%.1f)" % _s.askew)
	await _done(pc)
	_ok("RL8", walls > 0, "planted: a lens that goes into the wall behind him is seen in %d ticks" % walls)
	_ok("RL7", bad > 0, "planted: the lens of before is seen to change or to cut him")
	print("ROOM LENS: %d checks, %d failed" % [_n, _fails])
	quit(_fails)
