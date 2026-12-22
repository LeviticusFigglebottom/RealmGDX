extends "res://tools/motion/walk_film.gd"
## The climb out of the water, filmed in Belorgard's river: from behind his shoulder and through his own eyes, in cloth and in plate.
##   godot --path game --fixed-fps 60 --script res://tools/motion/climb_film.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir>
## Writes <tp|side|fp>_<kg>_<n>.jpg, one every 5th tick from the wall to standing, and CLIMB lines.

var _from := Vector2.INF             # in the river, two metres or so from a bank he can climb
var _bank := Vector2.INF
var _level := 0.0


func _belorgard(_ai: AiDirector) -> void:
	_find_bank()
	print("CLIMB: from %s to the bank %s, the water at %.2f" % [_from, _bank, _level])
	if _from == Vector2.INF:
		return
	for a: Array in [[&"tp", 0.0], [&"side", 0.0], [&"fp", 0.0], [&"side", 45.0]]:
		await _climb(a[0], a[1])


## A bank 0.4 to 0.9 m over deep water, by the valley's own river.
func _find_bank() -> void:
	for c: Vector2 in _world.landscape.river_spline:
		for k in 24:
			var way := Vector2.from_angle(TAU * float(k) / 24.0)
			var last := -INF
			for r in range(2, 60):
				var q := c + way * float(r) * 0.25
				var g: float = _world.ground_y_at(q.x, q.y)
				var w: float = _world.query_water_y(Vector3(q.x, g, q.y))
				if is_finite(w) and w - g > 1.2:
					last = w
					continue
				if last > -INF and g > last + 0.4 and g < last + 0.9:
					_level = last
					_bank = q
					_from = q - way * 2.0
					return
				if last == -INF or g > last + 0.9:
					break


func _climb(eye: StringName, kg: float) -> void:
	var level := _level
	_world.teleport_player(_rider, Vector3(_from.x, level - 1.0, _from.y))
	await _seconds(0.5)
	_lv.get("session").get("swim").call("set_armour_mass", 0, kg)
	_pc.call("set_view", &"fp" if eye == &"fp" else &"tp")
	var d := (_bank - _from).normalized()
	_rider.set("face_yaw", atan2(d.x, d.y))
	_pc.set("cam_yaw", atan2(-d.x, -d.y))
	await _seconds(1.0)
	var cam: Camera3D = null
	if eye == &"side":
		cam = Camera3D.new()
		cam.fov = 45.0
		root.add_child(cam)
	var n := 0
	var over := -1
	for i in 900:
		_rider.move_dir = Vector3(d.x, 0.0, d.y) if over < 0 else Vector3.ZERO
		if cam != null:
			var c := _rider.global_position + Vector3(0.0, 1.0, 0.0)
			cam.look_at_from_position(c + Vector3(-d.y, 0.25, d.x) * 3.4 - Vector3(d.x, 0.0, d.y) * 0.6, c)
			cam.current = true
		await process_frame
		if _rider.climbing() or over >= 0 or _rider.is_on_wall():
			if i % 5 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(_out.path_join("%s_%02d_%02d.jpg" % [eye, int(kg), n]), 0.9)
				n += 1
		if n > 0 and not _rider.climbing() and not _rider.in_water and _rider.is_on_floor():
			over = over + 1 if over >= 0 else 0
		if over > 30:
			break
	print("CLIMB %s %.0f kg: %d pictures, ends at %s, the water at %.2f" % [eye, kg, n, _rider.global_position, level])
	if cam != null:
		cam.queue_free()
		_pc.get("cam").set("current", true)
