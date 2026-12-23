extends "res://tools/motion/walk_film.gd"
## The climb out of the water, filmed in Belorgard's river: from behind his shoulder and through his own eyes, in cloth and in plate.
##   godot --path game --fixed-fps 60 --script res://tools/motion/climb_film.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir>
## Writes <jetty|bank>_<tp|side|fp>_<kg>_<n>.jpg, one every 5th tick from the wall to standing, and CLIMB lines.

var _from := Vector2.INF             # in the river, two metres or so from a bank he can climb
var _bank := Vector2.INF
var _level := 0.0
var _where := ""
var _touch := Vector2.ZERO           # at the wall itself: from where plate begins, or it takes him to the bottom


func _belorgard(_ai: AiDirector) -> void:
	_hour(12.5)
	for earth: bool in [false, true]:                 # a jetty, then the mill race's earth dyke
		if ("only=bank" if not earth else "only=jetty") in OS.get_cmdline_user_args():
			continue
		_from = Vector2.INF
		if earth:
			_level = _world.water_level
			_from = Vector2(-83.85, 23.2)
			_touch = Vector2(-83.85, 22.1)
			_bank = Vector2(-83.85, 21.3)
		else:
			await _find_bank()
		print("CLIMB: from %s to the bank %s, the water at %.2f" % [_from, _bank, _level])
		if _from == Vector2.INF:
			continue
		_where = "bank" if earth else "jetty"
		for a: Array in ([[&"side", 0.0], [&"side", 45.0], [&"tp", 45.0]] if earth else [[&"tp", 0.0], [&"side", 0.0], [&"fp", 0.0]]):
			await _climb(a[0], a[1])


## The first wall by the valley's own river he can climb straight up out of deep water, by the game's own rule.
func _find_bank() -> void:
	var spots := []
	for c: Vector2 in _world.landscape.river_spline:
		for k in 16:
			var way := Vector2.from_angle(TAU * float(k) / 16.0)
			for r in range(2, 60):
				var q := c + way * float(r) * 0.25
				var g: float = _world.ground_y_at(q.x, q.y)
				var w: float = _world.query_water_y(Vector3(q.x, g, q.y))
				if not is_finite(w) or w - g < 1.1:
					var back := q - way * 0.45
					var gb: float = _world.ground_y_at(back.x, back.y)
					if g > w + 0.4 and w - gb > 1.1:
						spots.append([back, way, w])
					break
	print("CLIMB: ", spots.size(), " walls over deep water")
	for s: Array in spots:
		var at: Vector2 = s[0]
		_world.teleport_player(_rider, Vector3(at.x, float(s[2]) - 1.05, at.y))
		await physics_frame
		var way: Vector2 = s[1]
		var e := SwimController.edge_over(_rider, Vector3(way.x, 0.0, way.y), s[2], RigActor.RADIUS)
		if not e.is_empty() and float(e.rise) > 1.5 and float(e.rise) < 1.95:
			_level = s[2]
			_bank = at + way * 0.5
			_from = at - way * 1.2
			_touch = at
			return


func _climb(eye: StringName, kg: float) -> void:
	var level := _level
	_world.teleport_player(_rider, Vector3(_from.x, level - 1.0, _from.y))
	await _seconds(0.5)
	if kg > 0.0:
		_world.teleport_player(_rider, Vector3(_touch.x, level - 1.05, _touch.y))
	_lv.get("session").get("swim").call("set_armour_mass", 0, kg)
	_pc.call("set_view", &"fp" if eye == &"fp" else &"tp")
	var d := (_bank - _from).normalized()
	_rider.set("face_yaw", atan2(d.x, d.y))
	_pc.set("cam_yaw", atan2(-d.x, -d.y))
	if kg == 0.0:
		await _seconds(1.0)
	var cam: Camera3D = null
	if eye == &"side":
		cam = Camera3D.new()
		cam.fov = 45.0
		root.add_child(cam)
	var n := 0
	var over := -1
	for i in 700:
		_rider.set("face_yaw", atan2(d.x, d.y))
		_rider.move_dir = Vector3(d.x, 0.0, d.y) if over < 0 else Vector3.ZERO
		if cam != null:
			var c := _rider.global_position + Vector3(0.0, 1.0, 0.0)
			cam.look_at_from_position(c + Vector3(-d.y, 0.12, d.x) * 3.0 - Vector3(d.x, 0.0, d.y) * 0.6, c)
			cam.current = true
		await process_frame
		if _rider.climbing() or over >= 0:
			if i % 4 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(_out.path_join("%s_%s_%02d_%02d.jpg" % [_where, eye, int(kg), n]), 0.9)
				n += 1
		if n > 0 and not _rider.climbing() and not _rider.in_water and _rider.is_on_floor():
			over = over + 1 if over >= 0 else 0
		if over > 30:
			break
	print("CLIMB %s %.0f kg: %d pictures, ends at %s, the water at %.2f" % [eye, kg, n, _rider.global_position, level])
	if cam != null:
		cam.queue_free()
		_pc.get("cam").set("current", true)
