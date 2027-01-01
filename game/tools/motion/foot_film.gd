extends SceneTree
## Films what is pressed every minute on foot: the run, the jump, sneaking, the dodge, the shove, sitting down. By the keys, in the
## valley, from beside him, over his shoulder and through his own eyes.
##   Godot --path game --fixed-fps 60 --script res://tools/motion/foot_film.gd -- out=<dir> [only=run+jump] [eyes=side,tp,fp] [arms]
##       --saves-root=<dir> --prefs-dir=<dir>
## Writes <clip>_<eye>_<n>.jpg, and the trunk, the head and the feet of each picture as a line.

## seconds, ticks between two pictures, and what is held or tapped: [action, from tick, to tick]
const CLIPS := {
	run = [2.0, 5, [[&"move_forward", 0, 999], [&"sprint", 20, 999]]],
	run30 = [1.9, 2, [[&"move_forward", 0, 999], [&"sprint", 0, 999]], 3.0],        # (the run held at a pace: m/s)
	run42 = [1.9, 2, [[&"move_forward", 0, 999], [&"sprint", 0, 999]], 4.2],
	run60 = [1.9, 2, [[&"move_forward", 0, 999], [&"sprint", 0, 999]], 6.0],
	jump = [2.4, 4, [[&"move_forward", 0, 999], [&"sprint", 0, 50], [&"jump", 30, 34], [&"jump", 100, 104]]],
	crouch = [3.0, 6, [[&"crouch", 10, 140], [&"move_forward", 40, 120]]],
	dodge = [2.8, 4, [[&"move_forward", 8, 14], [&"dodge", 10, 13], [&"move_left", 58, 64], [&"dodge", 60, 63], [&"dodge", 112, 115]]],
	shove = [1.2, 3, [[&"shove", 10, 13]]],
	walk = [2.0, 5, [[&"move_forward", 0, 999]]],
	sit = [4.0, 8, [[&"sit", 10, 13], [&"sit", 140, 143]]],
}
const RUN_M := 13.0
var _lv: Variant
var _a: RigActor
var _pc: PlayerController
var _out := ""
var _only := ""
var _gear := "sword"
const ARMED := {sword = ["arming_sword", ""], shield = ["arming_sword", "heater_shield"], great = ["bastard_longsword", ""], axe = ["great_dane_axe", ""], spear = ["ash_spear", ""], staff = ["spell_staff", ""], bow = ["recurve_bow", ""]}
var _was := true
var _arms := false                                 # each clip empty-handed and with the sword, the arms of the run as they were and as they are
var _tag := ""
var _eyes: PackedStringArray = ["side", "tp", "fp"]
var _start := Vector3.ZERO
var _way := Vector3(0, 0, 1)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5)
		elif a.begins_with("eyes="):
			_eyes = a.substr(5).split(",")
		elif a == "as_is":
			_was = false
		elif a == "arms":
			_arms = true
		elif a.begins_with("gear="):
			_gear = a.substr(5)
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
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
	var hud: Variant = _lv.get("hud")
	if hud is CanvasItem or hud is CanvasLayer:
		hud.visible = false
	_find_street()
	print("FOOT: from %s toward %s" % [_start, _way])
	if _arms:
		for g in _gear.split("+"):
			_a.rests_arms = g == "none"                  # (the sword stays in his hand)
			if ARMED.has(g):                             # ("sword" without a shield: it would hide his arms)
				_lv.call("action_equip_weapon_in_slot", 1, ARMED[g][0], "steel", ARMED[g][1])
				for i in 60:
					await process_frame
			for was: bool in ([true, false] if _was else [false]):
				RigAnimator.run_reaches = was
				_tag = "%s_%s_" % [g, "was" if was else "now"]
				for clip in _only.split("+"):
					await _clip(clip, _eyes[0])
		quit()
		return
	for clip: String in CLIPS:
		for eye in _eyes:
			if _only == "" or clip in _only.split("+"):
				await _clip(clip, eye)
	quit()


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
	_lv.world.teleport_player(_a, _start)
	_a.vitals.stamina = _a.vitals.max_stamina
	var snap: Dictionary = (_lv.session.sync_weather_to_world(String(_lv.world.biome_id), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = 13
	snap["minute"] = 0
	_lv.atmosphere_rig.apply_snapshot(snap, {"target_center": _a.global_position, "volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 0.0})
	_a.face_yaw = atan2(_way.x, _way.z)
	_pc.cam_yaw = atan2(-_way.x, -_way.z)
	_pc.cam_pitch = -0.12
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
		if row.size() > 3:                            # (his skills write it back at each tick)
			_a.athletic_mods["sprint_mult"] = float(row[3]) / RigActor.SPRINT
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
				root.get_texture().get_image().save_jpg("%s/%s%s_%s_%02d.jpg" % [_out, _tag, clip, eye, n], 0.9)
			var rel := _a.global_transform.affine_inverse()
			print("  " + _tag + "%s %s %02d v %.2f up %.2f floor %s state %d trunk %.0f head %.2f feet %.2f %.2f eye %.2f roll %.1f" % [clip, eye, n, Vector2(_a.velocity.x, _a.velocity.z).length(), _a.global_position.y - _start.y,
				_a.is_on_floor(), _a.fsm.state, rad_to_deg((_a.rig.bones[&"torso"] as Node3D).global_basis.y.angle_to(Vector3.UP)), (rel * (_a.rig.bones[&"head"] as Node3D).global_position).y,
				(rel * (_a.rig.bones[&"foot_l"] as Node3D).global_position).y, (rel * (_a.rig.bones[&"foot_r"] as Node3D).global_position).y, _pc.cam.global_position.y - _a.global_position.y, rad_to_deg(_pc.cam.global_rotation.z)])
			n += 1
	for h: Array in row[2]:
		_press(h[0], false)
	if cam != null:
		cam.queue_free()
		_pc.cam.make_current()
	for i in 30:
		await process_frame
