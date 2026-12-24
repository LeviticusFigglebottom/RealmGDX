extends SceneTree
## A drawn bow as others and his own lens see him: the game's third-person picture beside one from his side, over pitch, gait,
## the turn of the lens, the first moments of the draw and the saddle. Prints how far the DRAWN arrow lies off the shot.
##   godot --path game --script res://tools/visual_audit/aim_film.gd -- out=C:/dir arm=wpn.ranged.longbow      (needs a window)

var lv: LivingValley
var a: RigActor
var out := OS.get_user_data_dir()
var arm := "wpn.ranged.longbow"
var only := ""
var arms: PackedStringArray = []     # arms=a,b,c: each of them, level and up, from his lens, four sides and over his shoulder (only=foot,bare,fp,ride)
var vp: SubViewport
var eye: Camera3D
var yaw := 0.0
var pitch := 0.0
var rows: PackedStringArray = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(285.0).timeout.connect(func() -> void:
		print("AIM FILM watchdog")
		quit(2))
	_run.call_deferred()


func _bow() -> Node3D:
	return lv.get(&"_equipped_world_weapon") as Node3D


## Degrees between the drawn arrow and the way the shot would go; x whole, y up/down only, z sideways only.
func _off() -> Vector3:
	var b := _bow()
	var way: Vector3 = lv.call(&"_hero_shot_way")
	way = way.normalized()
	var d := way
	var an: Variant = b.get(&"arrow_node") if b != null else null
	if an is Node3D and (an as Node3D).is_inside_tree():
		d = (an as Node3D).global_basis.z.normalized()
	elif b != null:
		d = RigAim.tiller(b) if GearHolds.model(b) == "crossbow" else b.global_basis.y.normalized()
	var up := rad_to_deg(asin(clampf(d.y, -1.0, 1.0)) - asin(clampf(way.y, -1.0, 1.0)))
	var side := rad_to_deg(angle_difference(atan2(way.x, way.z), atan2(d.x, d.z)))
	return Vector3(rad_to_deg(d.angle_to(way)), up, side)


func _shot(nm: String) -> void:
	var f := Vector3(-sin(lv.player_ctrl.cam_yaw), 0.0, -cos(lv.player_ctrl.cam_yaw))
	var mid := a.global_position + Vector3.UP * (1.15 if a.saddle == null else 1.2)
	eye.global_position = mid + f.cross(Vector3.UP) * -2.7 + Vector3.UP * 0.25          # on his left: the bow's side, side on
	eye.look_at(mid)
	var o := _off()
	var body := rad_to_deg(angle_difference(lv.player_ctrl.cam_yaw + PI, a.rotation.y))
	var b := _bow()
	print("AIM %s | arrow off %.1f deg (up %.1f, side %.1f) | body %.0f deg off the lens | limbs %.0f deg from upright | draw %.2f" % [nm, o.x, o.y, o.z, body,
		rad_to_deg(acos(clampf(absf(b.global_basis.y.normalized().y), 0.0, 1.0))) if b != null else -1.0, a.anim.bow_draw_weight])
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_g.jpg" % [out, nm], 0.9)
	vp.get_texture().get_image().save_jpg("%s/%s_s.jpg" % [out, nm], 0.9)


func _go(n: int) -> void:
	for i in n:
		lv.player_ctrl.cam_yaw = yaw
		lv.player_ctrl.cam_pitch = pitch
		a.vitals.reset()
		await physics_frame


func _press() -> void:
	if arm.contains("thrown"):                     # (the last one lies out there)
		lv.action_equip_weapon_in_slot(1, arm, "steel")
		await _go(20)
	a.command(&"attack_press", {"dir": &"auto"})


## Lets go. `nm`: a picture of the moment the thing leaves the hand, for what is cast and thrown.
func _loose(nm := "") -> void:
	a.command(&"attack_release", {})
	if nm != "" and not arm.contains("ranged"):
		for i in 40:
			await _go(1)
			if a.fsm.state == ActionFSM.State.ACTIVE:
				break
		await _go(2)
		await _shot(nm + "_loose")
	await _go(55 if not arm.contains("crossbow") else 340)            # (wound again)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
		elif s.begins_with("arm="):
			arm = s.trim_prefix("arm=")
		elif s.begins_with("arms="):
			arms = s.trim_prefix("arms=").split(",", false)
		elif s.begins_with("only="):
			only = s.trim_prefix("only=")
	root.size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(out)
	var tmp := OS.get_user_data_dir().path_join("aim_film")
	OS.set_environment("REALM_REGION", "1")
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	a = lv.player_actor
	vp = SubViewport.new()
	vp.size = Vector2i(720, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	eye = Camera3D.new()
	eye.fov = 50.0
	vp.add_child(eye)
	root.add_child(vp)
	vp.world_3d = root.world_3d
	eye.current = true
	await _open()
	_arm()
	lv.action_select_weapon_slot(1)
	lv.player_ctrl.set_view(&"tp")
	await _go(60)
	var y0 := yaw
	if not arms.is_empty():
		await _all_arms(y0)
		print("AIM FILM done")
		quit()
		return
	if _want("stand"):
		for p: Array in [["level", 0.0], ["up40", 40.0], ["down30", -30.0]]:
			pitch = clampf(deg_to_rad(float(p[1])), PlayerController.TP_PITCH_MIN, PlayerController.TP_PITCH_MAX)
			await _go(20)
			await _press()
			await _go(70)
			await _shot("stand_%s" % p[0])
			await _loose("stand_%s" % p[0])
		pitch = 0.0
	if _want("fp"):
		lv.player_ctrl.set_view(&"fp")
		await _go(40)
		await _shot("fp_carried")
		for p: Array in [["level", 0.0], ["up40", 40.0], ["down30", -30.0]]:
			pitch = deg_to_rad(float(p[1]))
			await _go(20)
			await _press()
			await _go(70)
			await _shot("fp_%s" % p[0])
			await _loose("fp_%s" % p[0])
		pitch = 0.0
		lv.player_ctrl.set_view(&"tp")
		await _go(40)
	if _want("early"):
		await _press()
		for k in 4:
			await _go(3)
			await _shot("early_%02d" % ((k + 1) * 3))
		await _go(12)
		await _shot("early_24")
		await _loose()
	if _want("turn"):
		await _press()
		await _go(50)
		yaw += deg_to_rad(150.0)
		for k: int in [2, 4, 6, 12, 24]:
			await _go(2 if k < 7 else (6 if k == 12 else 12))
			await _shot("turn150_%02d" % k)
		await _loose()
		yaw = y0
		await _go(30)
	if _want("walk"):
		for w: Array in [["ahead", &"move_forward"], ["left", &"move_left"], ["right", &"move_right"], ["back", &"move_back"]]:
			Input.action_press(w[1])
			await _go(20)
			await _press()
			await _go(45)
			await _shot("walk_%s" % w[0])
			await _loose("walk_%s" % w[0])
			Input.action_release(w[1])
	if _want("crouch"):
		a.command(&"crouch", {"on": true})
		await _go(20)
		await _press()
		await _go(60)
		await _shot("crouch_level")
		await _loose("crouch_level")
		a.command(&"crouch", {"on": false})
	if _want("ride"):
		await _mount(y0)
		var hb := ValleyMounts.of(lv).body(0)
		var h0 := hb.heading
		for r: Array in [["ahead", 0.0, 0.0], ["left60", 60.0, 0.0], ["right60", -60.0, 0.0], ["left140", 140.0, 0.0], ["right20", -20.0, 0.0], ["back", 180.0, 0.0], ["left_up30", 60.0, 30.0]]:
			yaw = h0 + PI + deg_to_rad(float(r[1]))
			pitch = minf(deg_to_rad(float(r[2])), PlayerController.TP_PITCH_MAX)
			await _go(30)
			await _press()
			await _go(70)
			await _shot("ride_%s" % r[0])
			await _loose()
	print("AIM FILM done")
	quit()


func _mount(y0: float) -> void:
	var vm := ValleyMounts.of(lv)
	vm.grant_horse(0, "bramble", "earned")
	vm.saddle_horse(0)
	var hb := vm.body(0)
	var vs := lv.find_child(ValleySaddle.NODE_NAME, true, false) as ValleySaddle
	vs.owned[0] = ["war_saddle"]
	vs.fit(0, "war_saddle")
	hb.place(a.global_position + Vector3(1.5, 0.1, 0.0), y0)
	await _go(20)
	print("AIM mount: ", vm.mount(0))
	await _go(150)


func _arm() -> void:
	if arm.contains("staff"):
		lv.action_equip_weapon_in_slot(1, "spell_staff", "masterwork_gilt")
	else:
		lv.action_equip_weapon_in_slot(1, arm, "steel")


## Every arm in the same places: `<place>_<arm>_<level|up>_<g his lens | l r f b his four sides | t over his shoulder>.jpg`.
func _all_arms(y0: float) -> void:
	for place: String in ["foot", "bare", "fp", "ride"]:
		if not _want(place):
			continue
		lv.player_ctrl.set_view(&"fp" if place == "fp" else &"tp")
		if place == "bare":
			while not WornLook.dress(a.rig, {}):
				await process_frame
		if place == "ride":
			await _mount(y0)
			yaw = ValleyMounts.of(lv).body(0).heading + PI + deg_to_rad(40.0)
		for one: String in arms:
			arm = one
			_arm()
			await _go(50)
			for p: Array in [["level", 0.0], ["up", PlayerController.TP_PITCH_MAX]]:
				pitch = float(p[1])
				await _go(20)
				await _press()
				await _go(70)
				await _round("%s_%s_%s" % [place, one.get_slice(".", one.get_slice_count(".") - 1), p[0]], place != "fp")
				await _loose()
			pitch = 0.0


func _round(nm: String, round_him: bool) -> void:
	await _shot(nm)
	if not round_him or DisplayServer.get_name() == "headless":
		return
	var f := Vector3(-sin(lv.player_ctrl.cam_yaw), 0.0, -cos(lv.player_ctrl.cam_yaw))
	var right := f.cross(Vector3.UP)
	var mid := a.global_position + Vector3.UP * (1.15 if a.saddle == null else 1.2)
	for v: Array in [["r", right * 2.7 + Vector3.UP * 0.25], ["f", f * 2.7 + Vector3.UP * 0.25], ["b", f * -2.7 + Vector3.UP * 0.25], ["t", f * -0.9 + right * 0.35 + Vector3.UP * 1.7]]:
		eye.global_position = mid + (v[1] as Vector3)
		eye.look_at(mid + (f * 0.35 if v[0] == "t" else Vector3.ZERO))
		await _go(2)
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, nm, v[0]], 0.9)


func _want(k: String) -> bool:
	return only == "" or only.split(",").has(k)


## Level open ground, and a way to look with nothing in it for twenty metres.
func _open() -> void:
	var from := a.global_position
	var best := INF
	var at := from
	var space := a.get_world_3d().direct_space_state
	for i in 60:
		var p := from + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (4.0 + i * 0.6)
		p.y = lv.world.ground_y_at(p.x, p.z)
		var bad := 0.0
		for k in 12:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 12.0)
			bad += absf(lv.world.ground_y_at(p.x + d.x * 5.0, p.z + d.z * 5.0) - p.y)
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.UP * 1.2 + d * 7.0, 1, [a.get_rid()])
			bad += 0.0 if space.intersect_ray(q).is_empty() else 1.5
		if bad < best:
			best = bad
			at = p
	lv.world.teleport_player(a, at + Vector3.UP * 0.05)
	var far := 0.0
	for k in 12:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 12.0)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.4, at + Vector3.UP * 1.4 + d * 40.0, 1, [a.get_rid()])
		var h := space.intersect_ray(q)
		var l := 40.0 if h.is_empty() else (h["position"] as Vector3).distance_to(q.from)
		if l > far:
			far = l
			yaw = atan2(d.x, d.z) + PI
	print("AIM ground: %.2f bad, %.0f m clear" % [best, far])
	await _go(40)
