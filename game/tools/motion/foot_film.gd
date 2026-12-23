extends SceneTree
## Films what is pressed every minute on foot: the run, the jump, sneaking, the dodge, the shove, sitting down. By the keys, in the
## valley, from beside him, over his shoulder and through his own eyes.
##   Godot --path game --fixed-fps 60 --script res://tools/motion/foot_film.gd -- out=<dir> [only=run+jump] [eyes=side,tp,fp] [gear=sword|own|<archetype>]
##       --saves-root=<dir> --prefs-dir=<dir>
## Writes <clip>_<eye>_<n>.jpg, and the trunk, the head and the feet of each picture as a line.

## seconds, ticks between two pictures, and what is held or tapped: [action, from tick, to tick]
const CLIPS := {
	run = [2.0, 5, [[&"move_forward", 0, 999], [&"sprint", 20, 999]]],
	jump = [2.4, 4, [[&"move_forward", 0, 999], [&"sprint", 0, 50], [&"jump", 30, 34], [&"jump", 100, 104]]],
	crouch = [3.0, 6, [[&"crouch", 10, 140], [&"move_forward", 40, 120]]],
	dodge = [2.8, 4, [[&"move_forward", 8, 14], [&"dodge", 10, 13], [&"move_left", 58, 64], [&"dodge", 60, 63], [&"dodge", 112, 115]]],
	shove = [1.2, 3, [[&"shove", 10, 13]]],
	low = [3.2, 6, [[&"attack", 6, 9], [&"move_forward", 120, 999]]],      # what the free hand does by a weapon alone (gear=dagger)
	walk = [2.0, 5, [[&"move_forward", 0, 999]]],
	sit = [4.0, 8, [[&"sit", 10, 13], [&"sit", 140, 143]]],
	rock = [12.0, 12, [[&"move_forward", 0, 420], [&"move_forward", 540, 999], [&"jump", 30, 33], [&"move_left", 440, 520]]],     # at a crag (_find_crag)
}
const RUN_M := 13.0
var _lv: Variant
var _a: RigActor
var _pc: PlayerController
var _out := ""
var _only := ""
var _gear := "sword"
var _eyes: PackedStringArray = ["side", "tp", "fp"]
var _start := Vector3.ZERO
var _way := Vector3(0, 0, 1)
var _crag := Vector3.INF
var _crag_way := Vector3.ZERO


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5)
		elif a.begins_with("eyes="):
			_eyes = a.substr(5).split(",")
		elif a.begins_with("gear="):
			_gear = a.substr(5)
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	RockFace.in_valley = _only.contains("rock")
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1280, 720)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.enable_autosave = false
	root.add_child(_lv)
	for i in 60:
		await physics_frame
	var o := ValleyOrientation.of(_lv)
	if o != null:
		if ValleyOrientation.is_asking(_lv):
			o.call("_on_road_choice", "skip")
		o.choose("skip")
	_a = _lv.player_actor
	_pc = _lv.player_ctrl
	for i in 1200:
		if not _lv.world.is_held(_a):
			break
		await process_frame
	for i in 240:
		await process_frame
	if _gear == "sword":
		_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", "heater_shield")
	elif _gear != "own":
		_lv.call("action_equip_weapon_in_slot", 1, _gear, "steel", "")
	var hud: Variant = _lv.get("hud")
	if hud is CanvasItem or hud is CanvasLayer:
		hud.visible = false
	if _lv.caption_strip != null:
		_lv.caption_strip.set_suppressed(true)      # (the sounds' words are the HUD's, hidden with it)
	_find_street()
	print("FOOT: from %s toward %s" % [_start, _way])
	for clip: String in CLIPS:
		for eye in _eyes:
			if _only == "" or clip in _only.split("+"):
				await _clip(clip, eye)
	quit()


## Crags of the valley (the steepest steps of its own ground, seed 1): before the first of them he can stand at he begins.
const CRAGS := [[Vector2(-47.5, 134.5), Vector3(0, 0, 1)], [Vector2(-77.5, -166.0), Vector3(0, 0, -1)], [Vector2(-86.0, -166.0), Vector3(0, 0, -1)], [Vector2(-50.5, 136.0), Vector3(0, 0, 1)]]


func _find_crag() -> void:
	var w: Variant = _lv.world
	for c: Array in CRAGS:
		for back: float in [1.0, 1.6, 2.2]:
			var at := Vector3(c[0].x, 0.0, c[0].y) - (c[1] as Vector3) * back
			at.y = w.ground_y_at(at.x, at.z) + 0.05
			await _go_to(at)
			var from := _a.global_position + Vector3.UP * 1.3
			var hit := _a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + (c[1] as Vector3) * 3.5, 1, [_a.get_rid()]))
			print("FOOT: sent to %s he stands at %s, before him %s" % [at, _a.global_position, hit.get("position", "nothing")])
			if Vector2(_a.global_position.x - at.x, _a.global_position.z - at.z).length() < 1.0 and not hit.is_empty():
				_crag = _a.global_position
				_crag_way = c[1]
				return


## There, and the ground live under him.
func _go_to(p: Vector3) -> void:
	_lv.world.teleport_player(_a, p)
	for i in 900:
		await process_frame
		if i > 10 and not _lv.world.is_held(_a):
			break


## The most level straight way near where he arrives, with room for him and for a camera beside him.
func _find_street() -> void:
	var space: PhysicsDirectSpaceState3D = _a.get_world_3d().direct_space_state
	var best := INF
	for gx in range(-6, 7):
		for gz in range(-6, 7):
			var c := _a.global_position + Vector3(gx * 5.0, 0.0, gz * 5.0)
			for k in 8:
				var way := Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0))
				var side := Vector3(way.z, 0.0, -way.x) * 3.6
				var lo := INF
				var hi := -INF
				for i in 14:
					var h: float = _lv.world.ground_y_at(c.x + way.x * i, c.z + way.z * i)
					lo = minf(lo, h)
					hi = maxf(hi, h)
				var off := hi - lo + 0.004 * Vector2(gx, gz).length()
				if off >= best or hi - lo > 1.0:
					continue
				var from := Vector3(c.x, hi + 0.9, c.z) - way * 3.0
				var free := true
				for s: Vector3 in [Vector3.ZERO, side * 0.5, side, side * 0.12, -side * 0.12]:
					var q := PhysicsRayQueryParameters3D.create(from + s, from + s + way * (RUN_M + 3.0), 1, [_a.get_rid()])
					free = free and space.intersect_ray(q).is_empty()
				if free and not is_finite(_lv.world.query_water_y(Vector3(c.x, lo, c.z))):
					best = off
					_start = Vector3(c.x, _lv.world.ground_y_at(c.x, c.z) + 0.05, c.z)
					_way = way


func _press(act: StringName, on: bool) -> void:
	if on and not Input.is_action_pressed(act):
		Input.action_press(act)
	elif not on and Input.is_action_pressed(act):
		Input.action_release(act)


func _clip(clip: String, eye: String) -> void:
	var row: Array = CLIPS[clip]
	var keep := [_start, _way]
	if clip == "rock":
		if _crag == Vector3.INF:
			await _find_crag()
		if _crag == Vector3.INF:
			print("FOOT: no crag he can stand at: nothing filmed")
			return
		_start = _crag
		_way = _crag_way
	await _go_to(_start)
	_a.vitals.stamina = _a.vitals.max_stamina
	var snap: Dictionary = (_lv.session.sync_weather_to_world(String(_lv.world.biome_id), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = 13
	snap["minute"] = 0
	_lv.atmosphere_rig.apply_snapshot(snap, {"target_center": _a.global_position, "volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 0.0})
	_a.face_yaw = atan2(_way.x, _way.z)
	_pc.cam_yaw = atan2(-_way.x, -_way.z)
	_pc.cam_pitch = PlayerController.TP_INITIAL_PITCH if eye != "fp" else -0.12      # as the game stands behind him
	_pc.set_view(&"fp" if eye == "fp" else &"tp")
	var cam: Camera3D = null
	if eye == "side":
		cam = Camera3D.new()
		cam.fov = 42.0
		root.add_child(cam)
		cam.make_current()
	var across := Vector3(_way.z, 0.0, -_way.x)
	var n := 0
	for i in 80 + int(float(row[0]) * 60.0):
		var at := i - 80                             # (he stands a while first: the landing and the view have settled)
		for h: Array in row[2]:
			_press(h[0], (row[2] as Array).any(func(o: Array) -> bool: return o[0] == h[0] and at >= int(o[1]) and at < int(o[2])))
		if cam != null:
			var p := _a.global_position
			cam.look_at_from_position(p + across * 3.4 + _way * 0.4 + Vector3.UP * 1.25, p + Vector3.UP * 0.85)
		await process_frame
		if at >= 0 and at % int(row[1]) == 0:
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s_%s_%02d.jpg" % [_out, clip, eye, n], 0.9)
			var rel := _a.global_transform.affine_inverse()
			print("  %s %s %02d v %.2f up %.2f floor %s state %d trunk %.0f head %.2f feet %.2f %.2f eye %.2f roll %.1f" % [clip, eye, n, Vector2(_a.velocity.x, _a.velocity.z).length(), _a.global_position.y - _start.y,
				_a.is_on_floor(), _a.fsm.state, rad_to_deg((_a.rig.bones[&"torso"] as Node3D).global_basis.y.angle_to(Vector3.UP)), (rel * (_a.rig.bones[&"head"] as Node3D).global_position).y,
				(rel * (_a.rig.bones[&"foot_l"] as Node3D).global_position).y, (rel * (_a.rig.bones[&"foot_r"] as Node3D).global_position).y, _pc.cam.global_position.y - _a.global_position.y, rad_to_deg(_pc.cam.global_rotation.z)])
			n += 1
	for h: Array in row[2]:
		_press(h[0], false)
	if cam != null:
		cam.queue_free()
		_pc.cam.make_current()
	_start = keep[0]
	_way = keep[1]
	for i in 30:
		await process_frame
