extends SceneTree
## Films a body in the water: every way of swimming, from beside him, from beside him under the water, over his shoulder and through his own eyes.
##   Godot --path game --fixed-fps 60 --script res://tools/motion/swim_film.gd -- out=<dir> [only=<clip>] [eyes=side,tp,fp]
##       --saves-root=<dir> --prefs-dir=<dir>
## Writes <clip>_<eye>_<n>.jpg, a picture every fifth tick.

const CLIPS := {tread = 2.2, breast = 3.0, crawl = 2.2, back = 2.0, turn = 2.4, dive = 1.8, under = 2.0, rise = 1.8, spent = 2.2, drown = 15.0, wade = 5.2, into = 6.0, plate = 2.6}
const PLATE: Array[String] = ["arm.gambeson", "arm.chausses", "arm.cuirass", "arm.vambraces", "arm.greaves", "arm.boots", "arm.open_helm"]
var _lv: Variant
var _a: RigActor
var _pc: PlayerController
var _out := ""
var _only := ""
var _bare := false              # `bare`: nothing strapped over his cloak
var _eyes: PackedStringArray = ["side", "fp"]
var _start := Vector2(-71.0, 16.0)
var _way := Vector2(0.0, 1.0)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5)
		elif a == "bare":
			_bare = true
		elif a.begins_with("eyes="):
			_eyes = a.substr(5).split(",")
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
	_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", "heater_shield")
	var hud: Variant = _lv.get("hud")
	if hud is CanvasItem or hud is CanvasLayer:
		hud.visible = "hud" in OS.get_cmdline_user_args()          # `hud`: with what the player is told
	_find_water()
	if "bed_only=1" in OS.get_cmdline_user_args():       # the water as it was: whatever lies in it looks as deep as the bed
		for n: Node in _lv.find_children("*", "MeshInstance3D", true, false):
			for m: Material in [(n as MeshInstance3D).material_override] + range((n as MeshInstance3D).get_surface_override_material_count()).map(func(i: int) -> Material: return (n as MeshInstance3D).get_active_material(i)):
				if m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.resource_path.ends_with("voxel_water.gdshader"):
					(m as ShaderMaterial).set_shader_parameter(&"see_things", 0.0)
	print("SWIM: from %s toward %s" % [_start, _way])
	for clip: String in CLIPS:                    # (plate last: he keeps the harness on)
		for eye in _eyes:
			if _only == "" or clip in _only.split("+"):
				await _clip(clip, eye)
	quit()


## The longest straight reach of water over two metres deep.
func _find_water() -> void:
	var best := 0.0
	var level: float = _lv.world.water_level
	for c: Vector2 in _lv.world.landscape.river_spline:
		for k in 16:
			var way := Vector2.from_angle(TAU * float(k) / 16.0)
			var r := 0.0
			while r < 24.0:
				var q := c + way * r
				var side := way.orthogonal() * 2.5
				if not [q, q + side, q - side].all(func(p: Vector2) -> bool: return is_finite(_lv.world.query_water_y(Vector3(p.x, level, p.y))) and _lv.world.landscape.sample_grid_height(p.x, p.y) < level - 2.0 and _lv.world.ground_y_at(p.x, p.y) < level - 1.5):
					break
				r += 0.5
			if r > best:
				best = r
				_start = c
				_way = way


func _hour(h: float) -> void:
	var snap: Dictionary = (_lv.session.sync_weather_to_world(String(_lv.world.biome_id), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = int(h)
	snap["minute"] = int((h - floorf(h)) * 60.0)
	_lv.atmosphere_rig.apply_snapshot(snap, {"target_center": _a.global_position, "volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})


func _press(act: StringName, on: bool) -> void:
	if on:
		Input.action_press(act)
	else:
		Input.action_release(act)


func _clip(clip: String, eye: String) -> void:
	var level: float = _lv.world.water_level
	var at := _start
	var way := _way
	if clip in ["wade", "into"]:                   # from the depth to the nearest gentle shore and out; or the same way in, his weapon drawn
		var shore := Vector2.INF
		for c: Vector2 in _lv.world.landscape.river_spline:
			for k in 16:
				var w := Vector2.from_angle(TAU * float(k) / 16.0)
				var ok := true
				for i in 14:
					var want := level - 2.0 + 0.18 * float(i)
					var h: float = _lv.world.ground_y_at(c.x + w.x * (2.0 + float(i) * 0.6), c.y + w.y * (2.0 + float(i) * 0.6))
					ok = ok and h < want + 0.7 and (i < 12 or h > level - 0.3)
				if ok:
					shore = c + w * 2.0
					way = w
		if shore != Vector2.INF:
			at = shore
		if clip == "into":
			at += way * 8.6
			way = -way
	_lv.world.teleport_player(_a, Vector3(at.x, _lv.world.ground_y_at(at.x, at.y) + 0.05 if clip == "into" else level - (2.4 if clip in ["under", "rise"] else 1.07), at.y))
	_lv.session.swim.set_armour_mass(_lv.local_slot, 20.0 if clip == "plate" else 0.0)
	if clip == "plate":                            # in the harness itself, not only its weight
		var kit := WornLook.kit_of(null)
		for base: String in PLATE:
			WornLook._lay(kit, (GearCatalog.doc().get("gear_look", {}) as Dictionary).get(base, {}))
		for i in 600:
			if WornLook.dress(_a.rig, kit):
				break
			await process_frame
		for i in 240:
			await process_frame
	if clip == "into":
		for i in 90:
			await process_frame
		print("  in his hands: %s and %s" % [_a.rig.held(&"weapon_r"), _a.rig.held(&"weapon_l")])
	if _bare:
		for socket: StringName in _a.rig.OVER_CLOAK:
			var on := _a.rig.sockets.get(socket) as Node3D
			for c in (on.get_children() if on != null else []):
				on.remove_child(c)
				c.queue_free()
	_a.vitals.stamina = _a.vitals.max_stamina
	_hour(12.5)
	_a.face_yaw = atan2(way.x, way.y)
	_pc.cam_yaw = atan2(-way.x, -way.y)
	_pc.cam_pitch = -0.12
	_pc.set_view(&"fp" if eye in ["fp", "own"] else &"tp")
	var cam: Camera3D = null
	if eye in ["side", "deep", "own", "front"]:
		cam = Camera3D.new()
		cam.fov = 42.0
		root.add_child(cam)
		cam.make_current()
	var frames := int(float(CLIPS[clip]) * 60.0)
	if clip == "back":
		_press(&"move_back", true)
	elif clip not in ["tread", "drown", "rise", "spent"]:
		_press(&"move_forward", true)
	_press(&"sprint", clip == "crawl")
	_press(&"crouch", clip in ["dive", "under"])
	_press(&"jump", clip == "rise")
	var lead := 70 if clip in ["breast", "crawl", "plate", "back", "turn", "tread", "spent", "drown"] else 10
	var n := 0
	for i in lead + frames:
		if clip == "into" and i < 60:
			_a.anim.ready = true
		if clip == "turn":
			_pc.cam_yaw += 0.022
		if clip == "under" and i == 30:
			_press(&"crouch", false)
		if clip in ["spent"]:
			_a.vitals.stamina = 2.0
		if clip == "drown":                        # the game's own drowning, from the moment his wind is gone
			if i == 0:
				_a.vitals.hp = _a.vitals.max_hp
			if i < 40:
				_a.vitals.stamina = 0.0
			if i == 30:
				_lv.session.swim.ensure_slot(_lv.local_slot)["fight"] = 0.01
				_lv.session.swim.ensure_slot(_lv.local_slot)["lunge"] = 0.5
		if clip == "drown" and cam != null and i > 60 and (_lv.last_defeat as Dictionary).has("wake_at") and not _a.is_down():
			if eye == "front":                                      # from close by: how wet he is
				way = Vector2(sin(_a.face_yaw), cos(_a.face_yaw)).rotated(0.9) * 0.62
			else:
				cam.queue_free()                                     # what he himself sees when he wakes
				cam = null
				_pc.cam.make_current()
		if clip == "drown" and eye == "front" and n == 165:         # and dry, in the same place, to compare
			_a._drip_left = 0.0
			_a.rig.wetness = 0.0
			_a.rig.soak(false, 0.0)
		if clip == "under" and i > 30:
			_a.swim_vertical = 0.0
		if cam != null:
			var p := _a.global_position
			var across := Vector3(way.y, 0.0, -way.x)
			var wet := clip in ["dive", "under", "rise"]
			cam.look_at_from_position(p + across * (3.0 if eye == "deep" or wet else 2.3) + Vector3(way.x, 0.0, way.y) * 0.5 + Vector3.UP * (0.9 if wet else (0.62 if eye == "deep" else 2.1)), p + Vector3.UP * (0.8 if wet else (0.75 if eye == "deep" else 1.0)) + Vector3(way.x, 0.0, way.y) * 0.1)
		if cam != null and eye == "front":
			var q := _a.global_position
			cam.look_at_from_position(q + Vector3(way.x, 0.0, way.y) * 3.2 + Vector3.UP * 0.8, q + Vector3.UP * 0.7)
		await process_frame
		if i >= lead and (i - lead) % 5 == 0:
			if DisplayServer.get_name() != "headless":     # headless: the printed lines alone
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s_%s_%02d.jpg" % [_out, clip, eye, n], 0.9)
			if clip == "wade":
				print("  wade %s %02d climb %s floor %s land %.2f k %.2f trunk %.0f hips %.2f swim %.2f head %.2f" % [eye, n, _a.climbing(), _a.is_on_floor(), _a.anim.land_t, _a.anim.land_k,
					rad_to_deg((_a.rig.bones[&"torso"] as Node3D).global_basis.y.angle_to(Vector3.UP)), (_a.rig.bones[&"hips"] as Node3D).position.y, _a.anim.swim_w, _a.global_position.y - level])
			if n % 6 == 0:
				print("  %s %s %02d v %.2f flat %.2f pitch %.0f top %.2f" % [clip, eye, n, _a.velocity.length(), _a.anim.swim_flat, _a.anim.swim_pitch, _a.anim.swim_top])
			n += 1
	for act: StringName in [&"move_forward", &"move_back", &"sprint", &"crouch", &"jump"]:
		_press(act, false)
	if cam != null:
		cam.queue_free()
		_pc.cam.make_current()
	for i in 5:
		await process_frame
