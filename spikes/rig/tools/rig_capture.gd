extends SceneTree
## Rendered captures of the rig in the village scene (windowed; run with --fixed-fps 30 so every frame
## is 1/30 s of game time). Writes PNGs and contact sheets (sheet_*.png) to <out_dir>.
##   godot --fixed-fps 30 --path spikes/rig --script res://tools/rig_capture.gd -- <out_dir> [shot ...]
## Shots: stills (fp/tp idle), walk (3rd-person walk sequence), attack_fp, attack_tp (heavy), dir (the four
## directional cuts), poses (the key poses, driven through the animator), death. Default: all.
##
## Framing rule for every combat shot: the player is turned to face the dummy FIRST and allowed to settle,
## then the dummy is placed on the settled facing, then the swing starts. 3rd-person combat shots use a
## fixed side camera (camera_override) while the player's aim (cam_yaw) stays on the dummy, so the body
## squares up to the target, not to the camera. The frame in which a blow lands is printed (HIT ...).

var out := "user://rig_captures"
var scene: Node3D
var p: PlayerController
var shots: Array = []
var _frame_no := 0
var _hits: Array = []
var _hit_pending := false        # a blow landed since the last frame: _seq saves a "<prefix>_contact" still


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	shots = args.slice(1) if args.size() > 1 else ["stills", "walk", "attack_fp", "attack_tp", "dir", "poses", "death"]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.unfocusable = true
	scene = load("res://scenes/rig/rig_village.tscn").instantiate()
	root.add_child(scene)
	p = scene.player
	p.input_enabled = true
	p.hit_dealt.connect(func(info: Dictionary) -> void:
		_hits.append(info)
		_hit_pending = true
		print("HIT frame %d: %s %s on the %s (%s)" % [_frame_no, info.swing, "heavy" if info.heavy else "light", info.zone, info.result]))
	_park_others()
	await _frames(45)
	for s: String in shots:
		await call("shot_" + s)
	print("RIG CAPTURE done -> ", out)
	quit()


## Sends the dummies we are not filming far off and stops their patrols, so nobody walks into a shot.
func _park_others() -> void:
	for i in scene.dummies.size():
		var d: NpcDummy = scene.dummies[i]
		if i == 1:
			continue
		d.patrol.clear()
		d.revive(scene.at(Vector2(262, 96 + i * 12)), 0.0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
		_frame_no += 1


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	_frame_no += 1
	var path := out.path_join(name + ".png")
	root.get_texture().get_image().save_png(path)
	print("CAPTURE ", path, " (frame %d, player %s, clip %s t=%.2f)" % [_frame_no, ActionFSM.name_of(p.fsm.state), p.fsm.clip, p.fsm.clip_t])


func _seq(prefix: String, frames: int, every: int) -> Array:
	var names := []
	_hit_pending = false
	for i in frames:
		if _hit_pending:
			_hit_pending = false
			await _save(prefix + "_contact")
			names.append(prefix + "_contact")
		if i % every == 0:
			var n := "%s_%02d" % [prefix, i / every]
			await _save(n)
			names.append(n)
		else:
			await _frames(1)
	return names


func _mouse(rel: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.relative = rel
	root.push_input(ev)


## Turns the player to face `yaw` (body forward = +z rotated by yaw) and waits until the body has settled.
func _face(yaw: float) -> void:
	p.cam_yaw = yaw + PI
	p.face_yaw = yaw
	for i in 60:
		await _frames(1)
		if absf(angle_difference(p.rotation.y, yaw)) < 0.01 and p.velocity.length() < 0.02:
			break
	await _frames(5)


## Puts the practice dummy (the blade one) in front of the player, standing still and facing it.
## The player is squared up first; the dummy goes on the settled facing.
func _square_up(dist := 1.15, family := &"blade") -> NpcDummy:
	if p.family != family:
		p.set_family(family)
	var d: NpcDummy = scene.dummies[1]
	d.patrol.clear()
	d.retaliate = false
	d.block_mode = &"never"
	d.respawn_time = 30.0
	d.fsm.set_block(false)
	d.alert = 0.0
	if d.family != &"":
		d.set_family(&"")
	await _face(p.rotation.y)
	var fwd := p.global_basis.z
	var at := p.global_position + fwd * dist
	# Stand it on the ground there (the village is not flat: dropped inside a rise it would be pushed aside).
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.5, 0), at - Vector3(0, 1.5, 0), 1)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		at.y = (hit.position as Vector3).y
	d.revive(at + Vector3(0, 0.02, 0), atan2(-fwd.x, -fwd.z))
	await _frames(25)
	var to := d.global_position - p.global_position
	await _face(atan2(to.x, to.z))          # settle the aim on where the dummy actually stands
	to = d.global_position - p.global_position
	var err := rad_to_deg(absf(angle_difference(p.rotation.y, atan2(to.x, to.z))))
	print("SQUARE UP: dummy %.2f m ahead, %.1f deg off the player's facing" % [Vector2(to.x, to.z).length(), err])
	return d


## 3rd-person side camera on the player and the dummy (the player's aim stays on the dummy). Tries the
## preferred side first, then the other side and closer distances, and keeps the first spot whose view of
## both figures (heads and feet) is clear of the world, so the camera is never inside or behind a wall.
func _side_cam(d: Node3D, side := 1.0, dist := 2.2, height := 0.5) -> void:
	p.camera_override = true
	var mid := (p.global_position + d.global_position) * 0.5 + Vector3(0, 0.95, 0)
	var space := p.get_world_3d().direct_space_state
	var best := Vector3.ZERO
	var found := false
	for sd in [side, -side]:
		for k in [1.0, 0.8, 0.65, 1.25]:
			# Square to the line between the fighters (a profile view), a little toward the player's side.
			var eye: Vector3 = mid + p.global_basis.x * sd * dist * k - p.global_basis.z * 0.15 + Vector3(0, height, 0)
			var ok := true
			for t: Vector3 in [mid, p.global_position + Vector3(0, 1.5, 0), d.global_position + Vector3(0, 1.5, 0),
					p.global_position + Vector3(0, 0.1, 0), d.global_position + Vector3(0, 0.1, 0)]:
				var q := PhysicsRayQueryParameters3D.create(eye, t, 1)
				if not space.intersect_ray(q).is_empty():
					ok = false
					break
			if ok and space.intersect_point(_pt(eye)).is_empty():
				best = eye
				found = true
				print("SIDE CAM: side %+.0f, %.1f m" % [sd, dist * k])
				break
		if found:
			break
	if not found:
		best = mid + p.global_basis.x * side * dist + Vector3(0, height, 0)
		print("SIDE CAM: no clear spot, using the default")
	var cr := p.cam.get_parent() as Node3D
	cr.global_transform = Transform3D(Basis(), best).looking_at(mid)
	p.cam.position = Vector3.ZERO


func _pt(at: Vector3) -> PhysicsPointQueryParameters3D:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = at
	q.collision_mask = 1
	return q


func _sheet(name: String, frames: Array, cols: int, tile := Vector2i(400, 225)) -> void:
	var rows := int(ceil(frames.size() / float(cols)))
	var img := Image.create(tile.x * cols, tile.y * rows, false, Image.FORMAT_RGB8)
	for i in frames.size():
		var src := Image.load_from_file(out.path_join(String(frames[i]) + ".png"))
		if src == null:
			continue
		src.convert(Image.FORMAT_RGB8)
		src.resize(tile.x, tile.y, Image.INTERPOLATE_BILINEAR)
		img.blit_rect(src, Rect2i(Vector2i.ZERO, tile), Vector2i((i % cols) * tile.x, (i / cols) * tile.y))
	img.save_png(out.path_join(name + ".png"))
	print("SHEET ", out.path_join(name + ".png"))


func shot_stills() -> void:
	p.set_view(&"fp")
	p.cam_pitch = -0.08
	await _square_up(1.4)
	await _frames(10)
	await _save("fp_ready")
	p.set_view(&"tp")
	p.cam_yaw += 0.5
	p.cam_pitch = -0.22
	await _frames(10)
	await _save("tp_ready")
	p.cam_yaw -= 0.5
	p.cam_pitch = 0.0


func shot_walk() -> void:
	p.set_view(&"tp")
	p.camera_override = false
	p.cam_pitch = -0.2
	p.cam_yaw += 1.2                 # look from the side so the gait reads
	var d: NpcDummy = scene.dummies[1]
	d.patrol.clear()
	await _frames(5)
	Input.action_press(&"move_right")
	await _frames(20)
	var names := await _seq("walk_tp", 30, 3)
	Input.action_press(&"sprint")
	Input.action_release(&"move_right")
	Input.action_press(&"move_forward")
	await _frames(15)
	names.append_array(await _seq("run_tp", 18, 3))
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	await _frames(20)
	p.cam_yaw -= 1.2
	p.cam_pitch = 0.0
	_sheet("sheet_walk_run", names, 4)
	p.revive(scene.at(scene.SPAWN), scene._yaw(scene.SPAWN, Vector2(196, 214)))
	await _frames(10)


func shot_attack_fp() -> void:
	p.set_view(&"fp")
	p.camera_override = false
	p.cam_pitch = -0.04
	await _square_up(1.1)
	await _frames(5)
	Input.action_press(&"attack")
	await _frames(3)
	Input.action_release(&"attack")
	var names := await _seq("attack_fp", 20, 1)
	await _frames(30)
	_sheet("sheet_attack_fp", names, 7)


func shot_attack_tp() -> void:
	p.set_view(&"tp")
	p.cam_pitch = 0.0
	var d := await _square_up(1.2, &"heavy")
	_side_cam(d, -1.0, 2.6)
	await _frames(3)
	Input.action_press(&"attack")
	var names := await _seq("heavy_tp", 24, 2)    # held: the swing winds deeper (heavy)
	Input.action_release(&"attack")
	names.append_array(await _seq("heavy_tp_b", 20, 2))
	await _frames(30)
	p.camera_override = false
	p.set_family(&"blade")
	_sheet("sheet_heavy_tp", names, 7)


func shot_dir() -> void:
	p.set_view(&"tp")
	p.combat.style = &"directional"
	var moves := {"right": Vector2(14, 0), "left": Vector2(-14, 0), "overhead": Vector2(0, -10), "thrust": Vector2(0, 10)}
	var names := []
	for dir: String in moves:
		p.cam_pitch = 0.0
		var d := await _square_up(1.1)
		var aim_yaw := p.cam_yaw
		_side_cam(d, -1.0)
		for i in 3:
			_mouse(moves[dir])
			await _frames(1)
		p.cam_yaw = aim_yaw            # the flick picks the direction; the aim stays on the dummy
		p.cam_pitch = 0.0
		Input.action_press(&"attack")
		await _frames(2)
		Input.action_release(&"attack")
		names.append_array(await _seq("dir_" + dir, 16, 2))
		await _frames(25)
	p.camera_override = false
	p.combat.style = &"simple"
	_sheet("sheet_directional", names, 9)


## The key poses, each reached through the real input and FSM paths (the animator does the posing),
## filmed from one fixed 3rd-person camera that frames the whole figure.
func shot_poses() -> void:
	p.set_view(&"tp")
	p.combat.style = &"simple"
	var d: NpcDummy = scene.dummies[1]
	d.patrol.clear()
	d.revive(scene.at(Vector2(262, 120)), 0.0)
	p.revive(scene.at(scene.SPAWN), scene._yaw(scene.SPAWN, Vector2(196, 214)))
	await _frames(10)
	await _face(p.rotation.y)
	p.camera_override = true
	# A narrow lens from ~3.6 m, three-quarters front, at a spot with a clear view of the head, the hands'
	# reach and the feet (no ground rise or wall in between), so every pose shows the whole figure.
	var target := p.global_position + Vector3(0, 0.95, 0)
	var space := p.get_world_3d().direct_space_state
	var eye := Vector3.ZERO
	for ang in [0.6, -0.6, 0.3, -0.3, 0.9, -0.9, 0.0]:
		var dir := p.global_basis.z.rotated(Vector3.UP, ang)
		var e := target + dir * 3.6 + Vector3(0, 0.35, 0)
		var clear := space.intersect_point(_pt(e)).is_empty()
		for t: Vector3 in [target, p.global_position + Vector3(0, 0.05, 0), p.global_position + Vector3(0, 2.1, 0),
				p.global_position + p.global_basis.x * 0.9 + Vector3(0, 1.0, 0), p.global_position - p.global_basis.x * 0.9 + Vector3(0, 1.0, 0)]:
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(e, t, 1)).is_empty():
				clear = false
		if clear:
			eye = e
			print("POSE CAM: %.1f rad off the facing" % ang)
			break
	if eye == Vector3.ZERO:
		eye = target + p.global_basis.z * 3.6 + Vector3(0, 0.35, 0)
	var cr := p.cam.get_parent() as Node3D
	cr.global_transform = Transform3D(Basis(), eye).looking_at(target)
	p.cam.position = Vector3.ZERO
	var fov0 := p.cam.fov
	p.cam.fov = 42.0
	var names := []
	for fam: StringName in [&"blade", &"heavy"]:
		if p.family != fam:
			Input.action_press(&"swap_weapon")
			await _frames(2)
			Input.action_release(&"swap_weapon")
			await _frames(20)
		await _frames(15)
		names.append(await _pose_save("%s_ready" % fam))
		Input.action_press(&"block")
		await _frames(12)
		names.append(await _pose_save("%s_block" % fam))
		Input.action_release(&"block")
		await _frames(12)
		# Held in simple style: the swing turns into an overhead and holds wound up.
		Input.action_press(&"attack")
		await _frames(16)
		names.append(await _pose_save("%s_overhead_wind" % fam))
		Input.action_release(&"attack")
		await _frames(50)
		if fam == &"blade":
			# Directional: flick right, hold: the right cut holds wound up.
			p.combat.style = &"directional"
			for i in 3:
				_mouse(Vector2(14, 0))
				await _frames(1)
			await _face(p.rotation.y)
			Input.action_press(&"attack")
			await _frames(8)
			names.append(await _pose_save("blade_right_wind"))
			Input.action_release(&"attack")
			await _frames(40)
			for i in 3:
				_mouse(Vector2(0, 10))
				await _frames(1)
			await _face(p.rotation.y)
			Input.action_press(&"attack")
			await _frames(2)
			Input.action_release(&"attack")
			while p.fsm.clip_t < 0.3 and p.fsm.is_attack():
				await _frames(1)
			names.append(await _pose_save("blade_thrust_end"))
			await _frames(40)
			p.combat.style = &"simple"
	Input.action_press(&"swap_weapon")
	await _frames(2)
	Input.action_release(&"swap_weapon")
	await _frames(20)
	Input.action_press(&"crouch")
	await _frames(20)
	names.append(await _pose_save("crouch"))
	Input.action_release(&"crouch")
	await _frames(20)
	Input.action_press(&"sit")
	await _frames(2)
	Input.action_release(&"sit")
	await _frames(40)
	names.append(await _pose_save("sit_ground"))
	Input.action_press(&"sit")
	await _frames(2)
	Input.action_release(&"sit")
	await _frames(40)
	Input.action_press(&"jump")
	await _frames(2)
	Input.action_release(&"jump")
	while p.velocity.y > 1.6:
		await _frames(1)
	names.append(await _pose_save("jump"))
	while p.velocity.y > -1.8 and not p.is_on_floor():
		await _frames(1)
	names.append(await _pose_save("fall"))
	while not p.is_on_floor():
		await _frames(1)
	await _frames(2)
	names.append(await _pose_save("land"))
	await _frames(30)
	Input.action_press(&"dodge")
	await _frames(2)
	Input.action_release(&"dodge")
	await _frames(3)
	names.append(await _pose_save("dodge"))
	await _frames(40)
	p.revive(p.global_position, p.rotation.y)
	await _face(p.rotation.y)
	p.fsm.stagger()
	await _frames(6)
	names.append(await _pose_save("stagger"))
	await _frames(40)
	Input.action_press(&"shove")
	await _frames(2)
	Input.action_release(&"shove")
	while p.fsm.clip_t < 0.26 and p.fsm.state == ActionFSM.State.SHOVE:
		await _frames(1)
	names.append(await _pose_save("blade_shove_hit"))
	await _frames(30)
	p.camera_override = false
	p.cam.fov = fov0
	_sheet("sheet_poses", names, 4)


func _pose_save(n: String) -> String:
	var name := "pose_" + n
	await _save(name)
	print("POSE %s: state %s, crouch %s, sit %s, air %.2f, block %.2f" % [n, ActionFSM.name_of(p.fsm.state), p.crouched, p.sitting, p.anim.air_w, p.anim.block_w])
	return name


func shot_death() -> void:
	p.set_view(&"tp")
	p.revive(scene.at(scene.SPAWN), scene._yaw(scene.SPAWN, Vector2(196, 214)))
	await _frames(10)
	var d := await _square_up(1.4, &"heavy")
	d.respawn_time = 30.0
	p.camera_override = true
	var mid := (p.global_position + d.global_position) * 0.5 + Vector3(0, 0.5, 0)
	var cr := p.cam.get_parent() as Node3D
	cr.global_transform = Transform3D(Basis(), mid - p.global_basis.x * 3.4 + Vector3(0, 1.4, 0)).looking_at(mid)
	p.cam.position = Vector3.ZERO
	d.die(p.global_basis.z)
	var names := await _seq("death_tp", 45, 3)
	p.camera_override = false
	p.set_family(&"blade")
	_sheet("sheet_death", names, 5)
