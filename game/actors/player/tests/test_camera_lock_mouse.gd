extends SceneTree
## Camera, lock-on and the cursor's one owner (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 2 and 3). Headless.
##   1. MouseCaptureOwner: one per slot; reasons stack; a freed modal drops its reason; focus loss frees the
##      cursor and a click takes it back (and that click does not swing the sword); every modal the valley
##      opens leaves the cursor as it found it.
##   2. LockOnTargeter: acquire by angle and distance, ignore what is out of range or out of view, switch left
##      and right, break on range, on 1.5 s without line of sight, and retarget when the target dies.
##   3. PlayerController third person: the default numbers, the hero's place in the frame, the pull-in at a
##      wall and the delayed recovery, the lock framing both fighters, V to first person and back.
## Run: godot --headless --path game --script res://actors/player/tests/test_camera_lock_mouse.gd   (exit = failed checks)

var fails := 0
var checks := 0
var arena: RigArena


class Target extends Node3D:
	var tid := ""
	var alive := true
	func lock_on_point() -> Vector3:
		return global_position + Vector3(0.0, 1.1, 0.0)
	func is_lock_on_valid(_slot: int) -> bool:
		return alive
	func lock_on_id() -> String:
		return tid


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	await _mouse_owner()
	await _lock_on()
	await _camera()
	print("CAMERA, LOCK-ON, CURSOR: %d checks, %d failed" % [checks, fails])
	quit(fails)


func _mouse_owner() -> void:
	print("== 1. one owner for the cursor")
	var o := MouseCaptureOwner.of_tree(self, 0)
	check(o != null and MouseCaptureOwner.of_tree(self, 0) == o and MouseCaptureOwner.of_tree(self, 1) != o, "one owner per player slot, found again by slot")
	check(o.desired_mode() == Input.MOUSE_MODE_VISIBLE, "a scene that has not asked for capture leaves the cursor free (menus)")
	o.set_gameplay_capture(true)
	check(o.desired_mode() == Input.MOUSE_MODE_CAPTURED, "live play captures")
	var a := Node.new()
	var b := Node.new()
	root.add_child(a)
	root.add_child(b)
	MouseCaptureOwner.hold(a, &"pause", true)
	MouseCaptureOwner.hold(b, &"screen", true)
	MouseCaptureOwner.hold(b, &"screen", true)
	check(o.desired_mode() == Input.MOUSE_MODE_VISIBLE and o.reasons().size() == 2, "two modals: cursor free, 2 reasons (a repeated hold is one)")
	MouseCaptureOwner.hold(a, &"pause", false)
	check(o.desired_mode() == Input.MOUSE_MODE_VISIBLE, "closing one of two modals keeps the cursor free")
	MouseCaptureOwner.hold(b, &"screen", false)
	check(o.desired_mode() == Input.MOUSE_MODE_CAPTURED and o.reasons().is_empty(), "closing the last one recaptures")
	MouseCaptureOwner.hold(a, &"station", true)
	a.free()
	check(o.desired_mode() == Input.MOUSE_MODE_CAPTURED, "a modal freed while open drops its reason (no stuck cursor)")
	b.free()
	# Every modal the valley knows, opened and closed in turn, and all at once.
	var holder := Node.new()
	root.add_child(holder)
	var all_ok := true
	var names: Array[StringName] = [&"pause", &"valley_overlay", &"station", &"road_encounter", &"wilderness_site", &"photo", &"codex", &"notice_board", &"atlas",
		&"screen", &"console", &"dialogue", &"travel_signpost", &"living_event", &"dungeon_panel", &"tales_gear"]
	for r: StringName in names:
		o.set_reason(r, holder, true)
		all_ok = all_ok and o.desired_mode() == Input.MOUSE_MODE_VISIBLE
		o.set_reason(r, holder, false)
		all_ok = all_ok and o.desired_mode() == Input.MOUSE_MODE_CAPTURED
	for r: StringName in names:
		o.set_reason(r, holder, true)
	for r: StringName in names:
		all_ok = all_ok and o.desired_mode() == Input.MOUSE_MODE_VISIBLE
		o.set_reason(r, holder, false)
	check(all_ok and o.desired_mode() == Input.MOUSE_MODE_CAPTURED, "%d modal reasons open and close, singly and stacked: the cursor comes back every time" % names.size())
	holder.free()
	# Focus.
	o.simulate_focus(false)
	check(o.desired_mode() == Input.MOUSE_MODE_VISIBLE, "window loses focus: cursor free")
	o.simulate_focus(true)
	check(o.desired_mode() == Input.MOUSE_MODE_VISIBLE and o.is_waiting_for_click(), "focus returns: still free, waiting for a click inside the window")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.button_mask = MOUSE_BUTTON_MASK_LEFT
	o._input(click)
	check(o.desired_mode() == Input.MOUSE_MODE_CAPTURED and o.swallowing_buttons(), "the click recaptures and is swallowed (no sword swing)")
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.button_mask = 0
	o._input(up)
	check(not o.swallowing_buttons(), "after the button comes up, clicks are attacks again")
	o.user_release()
	check(o.desired_mode() == Input.MOUSE_MODE_VISIBLE and o.is_waiting_for_click(), "Esc with no pause menu frees the cursor until the next click")
	o._input(click)
	o._input(up)
	o.set_gameplay_capture(false)
	check(o.desired_mode() == Input.MOUSE_MODE_VISIBLE, "back to a menu scene: free")
	await process_frame


func _target(id: String, at: Vector3) -> Target:
	var t := Target.new()
	t.tid = id
	root.add_child(t)
	t.global_position = at
	t.add_to_group(LockOnTargeter.GROUP)
	return t


func _lock_on() -> void:
	print("== 2. lock-on")
	var holder := Node3D.new()
	root.add_child(holder)
	await _frames(1)
	var space := holder.get_world_3d().direct_space_state
	var none: Array[RID] = []
	var hero := Vector3.ZERO
	var cam := Vector3(0.0, 2.3, 3.9)
	var fwd := Vector3(0.0, 0.0, -1.0)
	var lock := LockOnTargeter.new(0)
	check(not lock.acquire(self, hero, cam, fwd, space, none), "nothing to lock: acquire says no")
	var near := _target("b_near", Vector3(1.0, 0.0, -5.0))          # 11 degrees right, 5.1 m: score 21.5
	var dead_ahead := _target("a_far", Vector3(0.0, 0.0, -12.0))    # 0 degrees, 12 m: score 24
	var behind := _target("c_behind", Vector3(0.0, 0.0, 4.0))
	var too_far := _target("d_too_far", Vector3(0.0, 0.0, -16.0))
	var wide := _target("e_wide", Vector3(-6.0, 0.0, -6.0))         # 45 degrees left
	check(lock.acquire(self, hero, cam, fwd, space, none) and lock.target_id == "b_near", "acquire takes the best angle + 2 x distance score (%s)" % lock.target_id)
	check(is_equal_approx(lock.side_sign, 1.0), "the camera keeps to the side it is already on (target to the right: side +1)")
	check(not lock.switch_target(self, 1.0, hero, cam, space, none) and lock.target_id == "b_near", "switch right: nothing on the right but a target behind the hero, so the lock stays")
	lock.clear()
	lock.acquire(self, hero, cam, fwd, space, none)
	lock.update(0.3, self, hero, cam, space, none)
	check(lock.switch_target(self, -1.0, hero, cam, space, none) and lock.target_id == "a_far", "switch left goes to the next target on the left (%s)" % lock.target_id)
	lock.update(0.3, self, hero, cam, space, none)
	var flick := 0
	for i in 4:
		flick = lock.feed_flick(40.0)
		if flick != 0:
			break
	check(flick == 1, "a 120 px flick inside 0.15 s asks for a switch to the right")
	check(lock.feed_flick(30.0) == 0, "a slow drift does not")
	# Never out of range or out of view.
	near.alive = false
	dead_ahead.alive = false
	lock.clear()
	check(not lock.acquire(self, hero, cam, fwd, space, none), "behind, beyond 15 m and 45 degrees off are not acquired")
	# Break on range.
	near.alive = true
	lock.acquire(self, hero, cam, fwd, space, none)
	near.global_position = Vector3(1.0, 0.0, -19.0)
	lock.update(0.1, self, hero, cam, space, none)
	check(lock.target_id == "b_near", "still locked at 19 m")
	near.global_position = Vector3(1.0, 0.0, -21.0)
	lock.update(0.1, self, hero, cam, space, none)
	check(not lock.has_target(), "broken beyond 20 m")
	# Target dies: the nearest valid one within 8 m is taken, else the lock drops.
	near.global_position = Vector3(1.0, 0.0, -5.0)
	wide.global_position = Vector3(-3.0, 0.0, -4.0)
	lock.acquire(self, hero, cam, fwd, space, none)
	near.alive = false
	behind.alive = false
	lock.update(0.1, self, hero, cam, space, none)
	check(lock.target_id == "e_wide", "target dies: lock moves to the nearest living one within 8 m (%s)" % lock.target_id)
	wide.alive = false
	lock.update(0.1, self, hero, cam, space, none)
	check(not lock.has_target(), "nobody left within 8 m: the lock drops")
	# Line of sight.
	near.alive = true
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 6.0, 0.4)
	cs.shape = box
	wall.add_child(cs)
	root.add_child(wall)
	wall.global_position = Vector3(0.0, 2.0, -40.0)
	await _frames(2)
	lock.acquire(self, hero, cam, fwd, space, none)
	check(lock.target_id == "b_near", "locked with a clear line")
	wall.global_position = Vector3(0.0, 2.0, -2.5)
	await _frames(2)
	for i in 14:
		lock.update(0.1, self, hero, cam, space, none)
	check(lock.has_target(), "1.4 s behind a wall: still locked")
	lock.update(0.1, self, hero, cam, space, none)
	lock.update(0.1, self, hero, cam, space, none)
	check(not lock.has_target(), "1.5 s without line of sight: broken")
	check(not lock.acquire(self, hero, cam, fwd, space, none), "a target behind a wall is not acquired")
	for n: Node in [near, dead_ahead, behind, too_far, wide, wall, holder]:
		n.free()
	await _frames(1)


func _camera() -> void:
	print("== 3. third-person camera")
	arena = RigArena.new()
	root.add_child(arena)
	await _frames(2)
	var pc: PlayerController = RigWorld.spawn_player(arena, arena.ground(60, 100, 0.5), atan2(0.0, -1.0), arena.mat, arena.glow)
	var p := pc.actor
	await _frames(10)
	check(is_equal_approx(pc.tp_distance, 4.0) and is_equal_approx(pc.tp_height, 1.40) and is_equal_approx(pc.tp_fov_deg, 52.0) and is_zero_approx(pc.tp_shoulder),
		"defaults: boom %.1f m, pivot %.2f m, FOV %.0f, shoulder %.2f (centred)" % [pc.tp_distance, pc.tp_height, pc.tp_fov_deg, pc.tp_shoulder])
	pc.set_view(&"tp")
	pc.cam_pitch = PlayerController.TP_INITIAL_PITCH
	for i in 40:
		pc.update_camera(1.0 / 60.0)
	check(is_equal_approx(pc.cam.fov, 52.0), "third-person FOV %.1f" % pc.cam.fov)
	var vp_h := 1080.0
	var vp_w := 1920.0
	# Where the hero's head top and feet fall in a 16:9 frame (0 = bottom, 100 = top), from the camera itself.
	var cam := pc.cam
	var inv := cam.global_transform.affine_inverse()
	var tan_half := tan(deg_to_rad(cam.fov) * 0.5)
	var head_l := inv * (p.global_position + Vector3(0.0, 1.625, 0.0))
	var feet_l := inv * p.global_position
	var head_pct := 50.0 + 50.0 * (head_l.y / -head_l.z) / tan_half
	var feet_pct := 50.0 + 50.0 * (feet_l.y / -feet_l.z) / tan_half
	var x_pct := 50.0 + 50.0 * (head_l.x / -head_l.z) / (tan_half * vp_w / vp_h)
	check(head_pct < 50.0 and head_pct > 38.0, "the hero's head top is below the screen centre (%.1f%% up the frame; framing.py says 45)" % head_pct)
	check(feet_pct > 0.0 and feet_pct < 12.0, "his feet are in frame (%.1f%% up)" % feet_pct)
	check(absf(x_pct - 50.0) < 1.0, "he is centred left to right (%.1f%%)" % x_pct)
	check(absf(pc.cam_hit_distance - 4.0) < 0.05, "open ground: the boom is at its full %.2f m" % pc.cam_hit_distance)
	# A point 4 m ahead at chest height is visible above his head: that is where an enemy stands.
	var ahead := inv * (p.global_position + Vector3(0.0, 1.1, -4.0))
	var ahead_pct := 50.0 + 50.0 * (ahead.y / -ahead.z) / tan_half
	check(ahead_pct > head_pct + 2.0, "an enemy's chest 4 m ahead shows above the hero's head (%.1f%% against %.1f%%)" % [ahead_pct, head_pct])

	# Wall behind: instant pull-in, lens not in the wall, delayed recovery.
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.0, 8.0, 0.5)
	cs.shape = box
	wall.add_child(cs)
	arena.add_child(wall)
	var back := (cam.global_position - p.global_position) * Vector3(1, 0, 1)
	wall.global_position = p.global_position + back.normalized() * 1.5 + Vector3(0.0, 2.0, 0.0)
	wall.look_at(wall.global_position + back.normalized(), Vector3.UP)
	await _frames(3)
	pc.update_camera(1.0 / 60.0)
	check(pc.cam_hit_distance < 1.5, "a wall 1.5 m behind: the boom is %.2f m on the first frame" % pc.cam_hit_distance)
	var space := p.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0.0, 1.4, 0.0), cam.global_position, 1, [p.get_rid()])
	check(space.intersect_ray(q).is_empty(), "nothing between the hero's head and the lens")
	wall.queue_free()
	await _frames(3)
	var d0 := pc.cam_hit_distance
	for i in 10:
		pc.update_camera(1.0 / 60.0)
	var d10 := pc.cam_hit_distance
	for i in 90:
		pc.update_camera(1.0 / 60.0)
	check(d10 < d0 + 0.05 and absf(pc.cam_hit_distance - 4.0) < 0.1, "wall gone: holds %.2f m for a moment (%.2f after 10 frames), then eases back to %.2f m" % [d0, d10, pc.cam_hit_distance])

	# Lock-on framing.
	var foe := Target.new()
	foe.tid = "foe"
	arena.add_child(foe)
	var fwd := Vector3(-sin(pc.cam_yaw), 0.0, -cos(pc.cam_yaw))
	foe.global_position = p.global_position + fwd * 5.0 + Vector3(-sin(pc.cam_yaw + PI * 0.5), 0.0, -cos(pc.cam_yaw + PI * 0.5)) * 1.0
	foe.add_to_group(LockOnTargeter.GROUP)
	pc.press_lock_on()
	check(pc.is_locked() and pc.lock.target_id == "foe", "lock_on locks the target in front")
	for i in 120:
		pc.lock.update(1.0 / 60.0, self, p.global_position, cam.global_position, space, [p.get_rid()])
		pc.update_camera(1.0 / 60.0)
	check(pc.tp_profile == &"locked", "the camera is on its locked profile")
	var inv2 := cam.global_transform.affine_inverse()
	var th := tan(deg_to_rad(cam.fov) * 0.5)
	var hl := inv2 * (p.global_position + Vector3(0.0, 1.0, 0.0))
	var fl := inv2 * foe.lock_on_point()
	var hx := (hl.x / -hl.z) / (th * 16.0 / 9.0)
	var fx := (fl.x / -fl.z) / (th * 16.0 / 9.0)
	var fy := (fl.y / -fl.z) / th
	check(hl.z < 0.0 and fl.z < 0.0 and absf(hx) < 0.9 and absf(fx) < 0.9 and absf(fy) < 0.9, "both fighters are in frame (hero x %.2f, target x %.2f y %.2f; 0 is the centre, 1 the edge)" % [hx, fx, fy])
	check(signf(hx) != signf(fx) or absf(hx - fx) > 0.08, "they stand apart on screen, the hero not covering the target (%.2f against %.2f)" % [hx, fx])
	pc.press_lock_on()
	check(not pc.is_locked(), "lock_on again releases")
	foe.alive = false
	pc.press_lock_on()
	check(not pc.is_locked(), "with nothing to lock, lock_on recentres instead")

	# V: first person and back.
	pc.set_view(&"fp")
	pc.update_camera(1.0 / 60.0)
	var eye_d := cam.global_position.distance_to(p.global_position + Vector3(0.0, 1.34, 0.0))
	check(pc.view == &"fp" and eye_d < 0.5 and is_equal_approx(cam.fov, pc.fov_deg), "V: first person, the eye in the head (%.2f m from it), FOV %.0f" % [eye_d, cam.fov])
	pc.toggle_view()
	for i in 30:
		pc.update_camera(1.0 / 60.0)
	check(pc.view == &"tp" and is_equal_approx(cam.fov, 52.0), "V again: back to third person at FOV %.0f" % cam.fov)
	# Shoulder preference.
	pc.set_shoulder_offset(0.9)
	check(is_equal_approx(pc.tp_shoulder, 0.40), "shoulder offset clamps to 0.40 m (asked 0.9, got %.2f)" % pc.tp_shoulder)
	for i in 60:
		pc.update_camera(1.0 / 60.0)
	var inv3 := cam.global_transform.affine_inverse()
	var hl3 := inv3 * (p.global_position + Vector3(0.0, 1.0, 0.0))
	check(hl3.x < -0.3, "with the offset the hero sits left of centre (%.2f m in camera space)" % hl3.x)
	pc.set_shoulder_offset(0.0)
	# The aim ray is the screen centre in both views.
	var ar := pc.aim_ray()
	check((ar["forward"] as Vector3).is_equal_approx(-cam.global_basis.z) and (ar["origin"] as Vector3).is_equal_approx(cam.global_position), "aim_ray() is the lens through the screen centre")

	# P3 round six: the interior view. Behind the hero on a 3.3 m boom; a wall at his back pulls the lens in and it
	# stays on his side of it, from where the lock still takes the foe; with room again it stands back behind him.
	foe.alive = true
	pc.cam_yaw = p.face_yaw + PI
	foe.global_position = p.global_position + Vector3(sin(p.face_yaw), 0.0, cos(p.face_yaw)) * 1.4
	pc.enter_interior(InteriorView.new())
	for i in 30:
		pc.update_camera(1.0 / 60.0)
	check(absf(pc.cam_hit_distance - 3.3) < 0.15 and cam.global_position.y - p.global_position.y < 3.0,
		"interior: the lens stands %.2f m behind him, %.2f m up" % [pc.cam_hit_distance, cam.global_position.y - p.global_position.y])
	var wall_in := StaticBody3D.new()
	wall_in.collision_layer = 1
	var cs_in := CollisionShape3D.new()
	var box_in := BoxShape3D.new()
	box_in.size = Vector3(12.0, 12.0, 0.4)
	cs_in.shape = box_in
	wall_in.add_child(cs_in)
	arena.add_child(wall_in)
	wall_in.global_position = p.global_position - Vector3(sin(p.face_yaw), 0.0, cos(p.face_yaw)) * 1.0
	wall_in.look_at(wall_in.global_position + Vector3(sin(p.face_yaw), 0.0, cos(p.face_yaw)), Vector3.UP)
	await _frames(3)
	for i in 120:
		pc.update_camera(1.0 / 60.0)
	var back_in := -Vector3(sin(p.face_yaw), 0.0, cos(p.face_yaw))
	var behind_wall := func() -> float: return (cam.global_position - p.global_position).dot(back_in)
	check(behind_wall.call() < 0.85, "interior: a wall 1 m at his back keeps the lens on his side of it (%.2f m back)" % behind_wall.call())
	# Round seven: it never climbs for lack of room. At or under his eyes, level with the player's own pitch. Round nine
	# (lead): the boom shortens first and his own view is the last resort, at 1.0 m behind his head (round eleven) along the view; here
	# the room-walk turns the view to where there is room, so it is his own only if the lens came that close.
	var up_in: float = cam.global_position.y - p.global_position.y
	var pitch_in: float = -cam.global_transform.basis.z.y
	check(up_in < 1.625 + 0.5 and up_in > 1.2, "interior: against the wall the lens is at eye height, not under the ceiling (%.2f m up)" % up_in)
	check(absf(asin(clampf(pitch_in, -1.0, 1.0)) - pc.cam_pitch) < 0.2, "interior: it looks where the player looks, not down on his helmet (%.2f against %.2f)" % [asin(clampf(pitch_in, -1.0, 1.0)), pc.cam_pitch])
	var head_seen := false
	for mi: Node in p.find_children("*", "MeshInstance3D", true, false):
		if String(p.get_path_to(mi)).contains("/head/") and ((mi as MeshInstance3D).layers & cam.cull_mask) != 0:
			head_seen = true
	var own_in := pc.own_view_t > 0.5
	var behind_in := float(pc.get("_own_d"))
	# (round eleven: between the in mark and the out mark either is right; the controller holds what it had, no flicker)
	var own_ok := own_in == (behind_in < PlayerController.INTERIOR_OWN_VIEW_M) \
		or (behind_in >= PlayerController.INTERIOR_OWN_VIEW_M and behind_in < PlayerController.INTERIOR_OWN_VIEW_OFF_M)
	check(own_ok and own_in == ((cam.cull_mask & PlayerController.OWN_VIEW_HIDE) == 0 and not head_seen),
		"interior: his own view (head on no layer the lens draws) only with the lens under 1.0 m behind his head (round eleven, lead: was 0.8) (%.2f m, own view %s)" % [behind_in, own_in])
	var q_in := PhysicsRayQueryParameters3D.create(cam.global_position, foe.lock_on_point(), 1, [p.get_rid()])
	check(p.get_world_3d().direct_space_state.intersect_ray(q_in).is_empty(), "interior: nothing stands between the lens and the foe")
	pc.press_lock_on()
	check(pc.is_locked(), "interior: the lock takes the foe with the lens against the wall")
	for i in 150:
		pc.lock.update(1.0 / 60.0, self, p.global_position, pc._lock_eye(), p.get_world_3d().direct_space_state, [p.get_rid()])
		pc.update_camera(1.0 / 60.0)
	var to_foe := foe.global_position - p.global_position
	var off_line := absf(rad_to_deg(angle_difference(pc.cam_yaw, atan2(-to_foe.x, -to_foe.z))))
	check(pc.is_locked() and behind_wall.call() < 0.85, "interior: 2.5 s on it still holds, the lens %.0f degrees off their line and still inside the wall" % off_line)
	wall_in.global_position += Vector3(0.0, 60.0, 0.0)
	await _frames(3)
	for i in 120:
		pc.lock.update(1.0 / 60.0, self, p.global_position, pc._lock_eye(), p.get_world_3d().direct_space_state, [p.get_rid()])
		pc.update_camera(1.0 / 60.0)
	check(pc.cam_hit_distance > 3.0 and cam.global_position.y - p.global_position.y < 3.0,
		"interior: with room again it is behind him, %.2f m back and %.2f m up" % [pc.cam_hit_distance, cam.global_position.y - p.global_position.y])
	# A foe on him and no lock: he stood exactly behind the hero's head. The lens steps out and turns; his aim does not.
	pc.lock.clear()
	var close := foe
	close.global_position = p.global_position + Vector3(sin(p.face_yaw), 0.0, cos(p.face_yaw)) * 1.4
	pc.cam_yaw = wrapf(p.face_yaw + PI, -PI, PI)
	pc.cam_pitch = -0.2
	var apart := func() -> float:            # degrees between his head and the foe's, as the lens sees them
		var l := cam.global_position
		return rad_to_deg((p.global_position + Vector3(0.0, 1.5, 0.0) - l).angle_to(close.global_position + Vector3(0.0, 1.5, 0.0) - l))
	var yaw_was := pc.cam_yaw
	for i in 120:
		pc.update_camera(1.0 / 60.0)
	var clear_deg: float = apart.call()
	var ray := pc.aim_ray()
	var ray_off := rad_to_deg(absf(angle_difference(atan2(-ray.forward.x, -ray.forward.z), pc.cam_yaw)))
	var lens_f := -cam.global_basis.z
	var lens_off := rad_to_deg(absf(angle_difference(atan2(-lens_f.x, -lens_f.z), pc.cam_yaw)))
	check(clear_deg > 6.0, "interior: the foe on him stands %.1f degrees clear of his head (it was hidden behind it)" % clear_deg)
	check(ray_off < 1.0 and lens_off > 10.0 and is_equal_approx(pc.cam_yaw, yaw_was), "interior: the view is turned %.0f degrees and his aim %.1f; planted: the lens's own ray would miss by the first" % [lens_off, ray_off])
	pc.ranged_aiming = true
	for i in 8:
		pc.update_camera(1.0 / 60.0)
	lens_f = -cam.global_basis.z
	var aim_off := rad_to_deg(absf(angle_difference(atan2(-lens_f.x, -lens_f.z), pc.cam_yaw)))
	check(aim_off < 1.0, "interior: drawing a bow brings the lens back to his aim (%.1f degrees off)" % aim_off)
	pc.ranged_aiming = false
	pc.enter_interior(null)
	wall_in.queue_free()
	foe.queue_free()
	arena.queue_free()
	await _frames(3)
