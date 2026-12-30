extends SceneTree
## Headless tests for the rig, the player controller and combat, in the RigArena yard.
## Input is simulated through the real paths: Input.action_press/release (InputMap actions) and
## InputEventMouseMotion pushed into the viewport.
## Ported from spikes/rig to the game: the player is a PlayerController (input source) driving a RigActor
## (`pc.actor`) through GameCommands; combat numbers come from data/combat.
## Run: godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_rig.gd [-- only=<name>]
## Exit code = number of failed checks. Results also go to user://results_rig.json.

const S := 1.0 / 16.0

var arena: RigArena
var results: Array = []       # [{test, ok, msg}]
var _test := ""
var _only := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.substr(5)
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	arena = RigArena.new()
	root.add_child(arena)
	await _frames(2)
	_unstretch_headless_root()
	var tests := [
		"split_integrity", "style_data", "walk_5m", "sprint", "step_1", "step_2", "step_3", "step_4",
		"stairs", "wall_blocks", "jump", "mantle", "crouch", "camera_toggle", "tp_camera_collision",
		"tp_camera_actors", "fp_view", "fp_viewmodel", "turn_in_place", "simple_light", "simple_heavy", "directional",
		"hit_zones", "block",
		"heavy_family", "dodge", "shove", "death_respawn", "npc_patrol", "seated_actions", "style_toggle",
		# M2 (game port): BACKLOG contact fix, COMBAT.md systems, defeat -> deeds, commands
		"contact_freeze", "stances", "stamina", "parry", "guard_npc_directional", "player_downed", "yield_spare",
		"commands_only",
	]
	for name: String in tests:
		if _only != "" and not name.contains(_only):
			continue
		_test = name
		var n0 := results.size()
		await call("t_" + name)
		if results.size() == n0:
			check(false, "no checks ran (script error?)")
		var ok := true
		for i in range(n0, results.size()):
			ok = ok and results[i].ok
		print(("PASS " if ok else "FAIL ") + name)
		await _clear()
	var fails := 0
	for r: Dictionary in results:
		if not r.ok:
			fails += 1
			print("  FAILED ", r.test, ": ", r.msg)
	print("RIG TESTS: %d checks, %d failed, %.1f s" % [results.size(), fails, (Time.get_ticks_msec() - t0) / 1000.0])
	var f := FileAccess.open("user://results_rig.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(results, "  "))
	quit(fails)


# ---------- helpers ----------

func check(ok: bool, msg: String) -> void:
	results.append({test = _test, ok = ok, msg = msg})
	if not ok:
		print("    x ", msg)
	else:
		print("    ok ", msg)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _clear() -> void:
	for a in PlayerController.ACTIONS:
		Input.action_release(a)
	for c in arena.get_children():
		if c is RigActor:
			c.queue_free()
	await _frames(2)


## Camera yaw that looks along +x / -z etc., as a player yaw (body faces the camera's view).
func _yaw_for(dir: Vector3) -> float:
	return atan2(dir.x, dir.z)


func _player(x: float, z: float, facing: Vector3, up := 0.0) -> PlayerController:
	return RigWorld.spawn_player(arena, arena.ground(x, z, up + 0.5), _yaw_for(facing), arena.mat, arena.glow)


func _dummy(at: Vector3, face_to: Vector3, seed_value := 1, family := &"") -> NpcDummy:
	var d := RigWorld.spawn_dummy(arena, at, _yaw_for(face_to - at), arena.mat, arena.glow, RigWorld.look(seed_value % 4), seed_value, family)
	return d


## Godot 4.8-beta5 headless reports the root Window as 0x0 after the first frame, so the project's
## canvas_items stretch leaves a singular (det == 0) final transform and push_input scales every mouse
## motion's `relative` to zero: the controller never saw the simulated mouse (turn_in_place and the
## directional swings failed for that reason alone). Same guard as ValleyHud._ready: stretch off on a
## 0x0 headless root only.
func _unstretch_headless_root() -> void:
	if DisplayServer.get_name() == "headless" and (root.size.x <= 0 or root.size.y <= 0):
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED


func _mouse(rel: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.relative = rel
	root.push_input(ev)


func _hold(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)
	await _frames(1)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ---------- rig ----------

func t_split_integrity() -> void:
	var rd := RigParts.villager()
	var merged := VillagerBuilder.new(rd.palette, rd.look).build()
	var hist := {}
	var sz := merged.get_size()
	for y in sz.y:
		for z in sz.z:
			for x in sz.x:
				var id := merged.get_voxel(x, y, z)
				if id:
					hist[id] = hist.get(id, 0) + 1
	var parts: Dictionary = rd.parts
	var hist2 := {}
	for b in parts:
		var v: VoxelVolume = parts[b].volume
		var s := v.get_size()
		for y in s.y:
			for z in s.z:
				for x in s.x:
					var id := v.get_voxel(x, y, z)
					if id:
						hist2[id] = hist2.get(id, 0) + 1
	var total := 0
	for k in hist:
		total += hist[k]
	check(parts.size() == 15, "villager splits into 15 limb parts (got %d: %s)" % [parts.size(), parts.keys()])
	var diff := []
	for k in hist:
		if hist2.get(k, 0) != hist[k]:
			diff.append([k, hist[k], hist2.get(k, 0)])
	for k in hist2:
		if not hist.has(k):
			diff.append([k, 0, hist2[k]])
	check(diff.is_empty(), "every voxel kept with its palette id (%d voxels) %s" % [total, diff])
	var p := RigWorld.spawn_player(arena, arena.ground(20, 20, 1), 0.0, arena.mat, arena.glow).actor
	await _frames(2)
	check(p.rig.bones.size() == 15 and p.rig.meshes.size() == 15, "rig has 15 bones, each with a mesh")
	var head: Node3D = p.rig.bones[&"head"]
	check(absf(head.global_position.y - p.global_position.y - p.rig.desc.height * 0.82) < 0.05, "neck joint at 82 %% of the height (%.3f m)" % (head.global_position.y - p.global_position.y))


func t_style_data() -> void:
	var a := RigWorld.style(&"default")
	var b := RigWorld.style(&"brute")
	check(a.resource_path.ends_with("default.tres") and b.resource_path.ends_with("brute.tres"), "styles load from .tres data (%s, %s)" % [a.resource_path, b.resource_path])
	var missing := []
	for f in RigStyleDefaults.FAMILIES:
		for d in RigStyleDefaults.DIRS:
			if a.clip(StringName("%s_%s" % [f, d])).is_empty():
				missing.append("%s_%s" % [f, d])
	check(missing.is_empty(), "attack clips for 2 families x 4 directions present %s" % [missing])
	check(a.g(&"leg_swing") != b.g(&"leg_swing") and a.clip(&"blade_right").length != b.clip(&"blade_right").length, "brute style differs from default in gait and timing")


# ---------- movement ----------

func t_walk_5m() -> void:
	var pc := _player(60, 180, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(10)
	var start := p.global_position
	var max_leg := 0.0
	Input.action_press(&"move_forward")
	var frames := 0
	while _flat(p.global_position, start) < 5.0 and frames < 300:
		await _frames(1)
		frames += 1
		max_leg = maxf(max_leg, absf((p.rig.bones[&"upper_leg_r"] as Node3D).rotation.x))
	Input.action_release(&"move_forward")
	var d := _flat(p.global_position, start)
	check(d >= 5.0, "walked %.2f m in %d frames (%.2f s)" % [d, frames, frames / 60.0])
	check(frames <= 150, "at walking pace (<= 2.5 s for 5 m)")
	check(p.is_on_floor() and absf(p.global_position.y) < 0.03, "stayed on the floor (y = %.3f)" % p.global_position.y)
	check(max_leg > deg_to_rad(15.0), "legs swing while walking (max %.1f deg)" % rad_to_deg(max_leg))
	check(absf(p.global_position.x - start.x) < 0.05, "walked straight (dx %.3f)" % (p.global_position.x - start.x))


func t_sprint() -> void:
	var pc := _player(60, 180, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(10)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _frames(40)
	var a := p.global_position
	await _frames(30)
	var v := _flat(p.global_position, a) / 0.5
	check(v > 4.5, "sprint speed %.2f m/s" % v)
	check(p.anim.run_w > 0.5, "run cycle blended in (run_w %.2f)" % p.anim.run_w)


func _step_test(h: int) -> void:
	var z: int = RigArena.LANE_Z[h - 1]
	var pc := _player(RigArena.LEDGE_X - 24, z, Vector3(1, 0, 0))
	var p := pc.actor
	await _frames(10)
	var max_dy := 0.0
	var max_smooth := 0.0
	var prev_cam := pc.cam.global_position.y
	Input.action_press(&"move_forward")
	for i in 70:
		await _frames(1)
		max_dy = maxf(max_dy, absf(pc.cam.global_position.y - prev_cam))
		prev_cam = pc.cam.global_position.y
		max_smooth = maxf(max_smooth, absf(p.step_smooth))
	Input.action_release(&"move_forward")
	await _frames(20)
	var top := h * S
	check(absf(p.global_position.y - top) < 0.02, "climbed the %d-voxel ledge (y %.3f, want %.3f)" % [h, p.global_position.y, top])
	check(p.global_position.x > arena.ground(RigArena.LEDGE_X + 6, 0).x, "and walked on past it")
	check(max_dy < maxf(top * 0.7, 1.2 * S), "camera eased up (largest per-frame rise %.3f m vs step %.3f m)" % [max_dy, top])


func t_step_1() -> void:
	await _step_test(1)


func t_step_2() -> void:
	await _step_test(2)


func t_step_3() -> void:
	await _step_test(3)


func t_step_4() -> void:
	await _step_test(4)


func t_stairs() -> void:
	var pc := _player(RigArena.LEDGE_X - 20, RigArena.STAIR_Z, Vector3(1, 0, 0))
	var p := pc.actor
	await _frames(10)
	Input.action_press(&"move_forward")
	await _frames(120)
	Input.action_release(&"move_forward")
	await _frames(20)
	check(absf(p.global_position.y - 24.0 * S) < 0.03, "walked up six 4-voxel stairs (y %.3f, want %.3f)" % [p.global_position.y, 24.0 * S])


func t_wall_blocks() -> void:
	var pc := _player(RigArena.LEDGE_X - 20, RigArena.WALL_Z, Vector3(1, 0, 0))
	var p := pc.actor
	await _frames(10)
	Input.action_press(&"move_forward")
	await _frames(90)
	Input.action_release(&"move_forward")
	check(absf(p.global_position.y) < 0.02, "an 8-voxel wall is not stepped up (y %.3f)" % p.global_position.y)
	check(p.global_position.x < arena.ground(RigArena.LEDGE_X, 0).x, "and stops the walk")


func t_jump() -> void:
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(10)
	var top := 0.0
	var air := 0.0
	Input.action_press(&"jump")
	await _frames(1)
	Input.action_release(&"jump")
	for i in 70:
		await _frames(1)
		top = maxf(top, p.global_position.y)
		air = maxf(air, p.anim.air_w)
	check(top > 0.5, "jump height %.2f m" % top)
	check(air > 0.6, "air pose blended in (%.2f)" % air)
	check(p.is_on_floor() and absf(p.global_position.y) < 0.02, "landed back on the floor")


func t_mantle() -> void:
	# The 13-voxel wall is above a standing jump's apex (JUMP_V^2 / 2g = 0.66 m = 10.6 voxels), so only the
	# AIR_STEP branch (mantling from the air) can get the player on top. First prove a jump alone cannot.
	var top := float(RigArena.HIGH_WALL_H) * S
	var apex := RigActor.JUMP_V * RigActor.JUMP_V / (2.0 * RigActor.GRAVITY)
	check(apex < top - 1.5 * S, "the wall (%.3f m) is higher than the jump apex (%.3f m)" % [top, apex])
	var z := float(RigArena.HIGH_WALL.get_center().y)
	var x0 := float(RigArena.HIGH_WALL.position.x)
	var pc := _player(x0 - 14, z, Vector3(1, 0, 0))
	var p := pc.actor
	await _frames(10)
	# Jump in place, away from the wall: the apex stays under the wall top.
	var peak := 0.0
	Input.action_press(&"jump")
	await _frames(2)
	Input.action_release(&"jump")
	for i in 60:
		await _frames(1)
		peak = maxf(peak, p.global_position.y)
	check(peak < top, "a standing jump peaks at %.3f m, below the wall top" % peak)
	# Walk into the wall and jump: the air mantle has to do the rest.
	p.air_steps = 0
	p.ground_steps = 0
	Input.action_press(&"move_forward")
	await _frames(12)
	Input.action_press(&"jump")
	await _frames(2)
	Input.action_release(&"jump")
	await _frames(60)
	Input.action_release(&"move_forward")
	await _frames(10)
	check(p.air_steps > 0, "the AIR_STEP (mantle) branch ran (%d air steps, %d ground steps)" % [p.air_steps, p.ground_steps])
	check(absf(p.global_position.y - top) < 0.03 and p.is_on_floor(), "jumped and mantled onto the 13-voxel wall (y %.3f, want %.3f)" % [p.global_position.y, top])
	check(p.global_position.x > (Vector3(x0, 0, 0) + RigArena.OFF).x * S, "and stands on top of it")


func t_crouch() -> void:
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(20)
	var eye0 := pc.cam.global_position.y
	Input.action_press(&"crouch")
	await _frames(30)
	var eye1 := pc.cam.global_position.y
	check(p.crouched and is_equal_approx(p._capsule.height, RigActor.CROUCH_HEIGHT), "capsule shrinks to %.2f m" % p._capsule.height)
	check(eye0 - eye1 > 0.12, "eye drops %.2f m" % (eye0 - eye1))
	Input.action_press(&"move_forward")
	var a := p.global_position
	await _frames(30)
	Input.action_release(&"move_forward")
	var v := _flat(p.global_position, a) / 0.5
	check(v < 1.6 and v > 0.6, "crouch-walk speed %.2f m/s" % v)
	Input.action_release(&"crouch")
	await _frames(20)
	check(not p.crouched, "stands back up")


func t_camera_toggle() -> void:
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(10)
	check(pc.view == &"fp", "starts in 1st person (owner default)")
	var eye := (p.rig.bones[&"head"] as Node3D).global_transform * PlayerController.FP_EYE
	check(pc.cam.global_position.distance_to(eye) < 0.02, "1st-person camera in the head (%.3f m)" % pc.cam.global_position.distance_to(eye))
	check(pc.cam.cull_mask & PlayerController.FP_HIDE_LAYER == 0, "own head hidden from the 1st-person camera")
	await _hold(&"toggle_view", 2)
	await _frames(3)
	check(pc.view == &"tp", "V switches to 3rd person")
	var d := pc.cam.global_position.distance_to(p.rig.eye_global())
	check(d > 1.5, "3rd-person camera %.2f m from the head" % d)
	check(pc.cam.cull_mask & PlayerController.FP_HIDE_LAYER != 0, "head visible in 3rd person")
	var to_player := (p.global_position + Vector3(0, 1, 0)) - pc.cam.global_position
	check((-pc.cam.global_basis.z).dot(to_player.normalized()) > 0.8, "3rd-person camera looks at the player")
	await _hold(&"toggle_view", 2)
	await _frames(3)
	check(pc.view == &"fp", "V again returns to 1st person")


func t_tp_camera_collision() -> void:
	# Stand with the back to the tower, so the orbit camera would sit inside it.
	var pc := _player(RigArena.TOWER.end.x + 8, RigArena.TOWER.get_center().y, Vector3(1, 0, 0))
	var p := pc.actor
	await _frames(20)
	pc.set_view(&"tp")
	pc.cam_pitch = -0.35
	await _frames(5)
	check(pc.cam_hit_distance < pc.tp_distance * 0.8, "orbit camera pulled in by the wall (%.2f of %.2f m)" % [pc.cam_hit_distance, pc.tp_distance])
	var space := p.get_world_3d().direct_space_state
	var q := PhysicsPointQueryParameters3D.new()
	q.position = pc.cam.global_position
	q.collision_mask = 1
	check(space.intersect_point(q).is_empty(), "camera is not inside the voxels")


func t_tp_camera_actors() -> void:
	# An NPC stands right behind the player, where the orbit camera wants to be.
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(5)
	pc.set_view(&"tp")
	pc.cam_pitch = 0.0
	await _frames(3)
	# Level orbit: the camera would sit at head height 2.6 m back; the NPC stands 1.6 m back on that line.
	var back := (pc.cam.global_position - p.global_position) * Vector3(1, 0, 1)
	var d := _dummy(p.global_position + back.normalized() * 1.6 + Vector3(0, 0.05, 0), p.global_position, 4)
	await _frames(20)
	# The spring arm probes world collision only (PlayerController.TP_PROBE_MASK): a fighter stepping behind the
	# hero no longer pumps the boom in and out, which is what made melee unreadable. The lens still may not
	# sit inside him (the two checks below).
	check(pc.cam_hit_distance > pc.tp_distance * 0.95, "orbit camera keeps its distance with an NPC behind (%.2f of %.2f m)" % [pc.cam_hit_distance, pc.tp_distance])
	var space := p.get_world_3d().direct_space_state
	var q := PhysicsPointQueryParameters3D.new()
	q.position = pc.cam.global_position
	q.collision_mask = RigActor.ACTOR_LAYER
	q.exclude = [p.get_rid()]
	check(space.intersect_point(q).is_empty(), "camera is not inside the NPC's body")
	var head := d.rig.eye_global()
	check(pc.cam.global_position.distance_to(head) > 0.2, "camera clear of the NPC's head (%.2f m)" % pc.cam.global_position.distance_to(head))


func t_fp_view() -> void:
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(20)
	check(pc.cam.cull_mask & PlayerController.FP_HIDE_LAYER == 0 and pc.cam.cull_mask & ViewModel.VM_LAYER == 0, "1st-person world camera skips the body's arms/weapon and the viewmodel layer")
	var wmesh := p.weapon.get_node("Mesh") as MeshInstance3D
	check(wmesh.layers == PlayerController.FP_HIDE_LAYER, "the world-space weapon is on the hidden layer (it still swings for hits)")
	check(pc.vm.enabled and pc.vm.camera.cull_mask == ViewModel.VM_LAYER and absf(pc.vm.camera.fov - ViewModel.VM_FOV) < 0.01, "viewmodel camera draws only its layer, at its own FOV %.0f" % pc.vm.camera.fov)
	var vbase := (pc.vm.weapon.get_node("Base") as Node3D).global_position
	var vtip := (pc.vm.weapon.get_node("Tip") as Node3D).global_position
	var seen := 0
	for i in 5:
		if pc.vm.camera.is_position_in_frustum(vbase.lerp(vtip, i / 4.0)):
			seen += 1
	check(seen >= 3, "viewmodel sword visible (%d/5 points along the blade in view)" % seen)
	# Through a cut the viewmodel blade crosses the middle of the view, but only briefly.
	await _click()
	var centre := 0
	var swing := 0
	var was_b := Vector3.INF
	var was_t := Vector3.INF
	for i in 40:
		await _frames(1)
		if not p.fsm.is_attack():
			continue
		swing += 1
		# In the lens's own space, and followed from the last frame's place to this one's: at its fastest the blade passes the
		# middle inside two or three frames, and looking only where it stood at each missed it now and then (0 to 4 seen).
		var inv := pc.vm.camera.global_transform.affine_inverse()
		var b := inv * (pc.vm.weapon.get_node("Base") as Node3D).global_position
		var t := inv * (pc.vm.weapon.get_node("Tip") as Node3D).global_position
		var hit_centre := false
		for sub in range(1, 7):
			var u := sub / 6.0
			var bu := was_b.lerp(b, u) if was_b != Vector3.INF else b
			var tu := was_t.lerp(t, u) if was_t != Vector3.INF else t
			for k in 9:
				if Vector3.FORWARD.dot(bu.lerp(tu, k / 8.0).normalized()) > cos(deg_to_rad(8.0)):
					hit_centre = true
		was_b = b
		was_t = t
		if hit_centre:
			centre += 1
	check(centre > 0 and centre <= swing * 0.35, "a cut crosses the view centre briefly (%d of %d swing frames)" % [centre, swing])
	await _frames(30)
	pc.set_view(&"tp")
	await _frames(3)
	check(not pc.vm.enabled, "no viewmodel in 3rd person")
	check(pc.cam.is_position_in_frustum(p.rig.eye_global()) and pc.cam.is_position_in_frustum(p.global_position + Vector3(0, 0.1, 0)), "head to feet framed in the 3rd-person view")


## The 1st-person weapon at rest stays small and low-right, and the target's head stays in sight.
func t_fp_viewmodel() -> void:
	for fam: StringName in [&"blade", &"heavy"]:
		var pd := await _duel(fam, 1.15)
		var pc: PlayerController = pd[0]
		var p := pc.actor
		var d: NpcDummy = pd[1]
		await _frames(30)
		var cov := pc.vm.coverage()
		check(float(cov.fraction) < 0.15, "%s at rest covers %.1f %% of the screen (< 15 %%)" % [fam, float(cov.fraction) * 100.0])
		# The target's head: sample its hurtbox (a grid over the box) through the world camera.
		var head: Hurtbox = null
		for hb in d._hurt_areas():
			if (hb as Hurtbox).zone == &"head":
				head = hb
		var inv := pc.cam.global_transform.affine_inverse()
		var ty := tan(deg_to_rad(pc.cam.fov) * 0.5)
		var tx := ty * 16.0 / 9.0
		var total := 0
		var clear := 0
		for ix in 5:
			for iy in 5:
				var lp := head.center_local + Vector3((ix / 4.0 - 0.5) * 2.0 * head.half.x, (iy / 4.0 - 0.5) * 2.0 * head.half.y, -head.half.z)
				var c := inv * (head.global_transform * lp)
				if c.z >= 0.0:
					continue
				var ndc := Vector2(c.x / -c.z / tx, c.y / -c.z / ty)
				if absf(ndc.x) > 1.0 or absf(ndc.y) > 1.0:
					continue
				total += 1
				if not ViewModel.covered(cov, ndc):
					clear += 1
		check(total >= 20 and clear >= total * 0.9, "%s: the target's head is in view and not behind the weapon (%d of %d samples clear)" % [fam, clear, total])
		# The rest pose is low and to the right: the grip in the lower-right quarter of the screen.
		# the grip is where the hand is: a long haft is held some way up (ViewStances.CHOKE), so the weapon's own origin is not it
		var g := pc.vm.camera.global_transform.affine_inverse() * ((pc.vm.arm_r.get_node("Socket") as Node3D).global_position)
		var gn := Vector2(g.x / -g.z / (tan(deg_to_rad(pc.vm.camera.fov) * 0.5) * 16.0 / 9.0), g.y / -g.z / tan(deg_to_rad(pc.vm.camera.fov) * 0.5))
		check(gn.x > 0.3 and gn.y < -0.3, "%s held low-right (grip at screen %.2f, %.2f)" % [fam, gn.x, gn.y])
		await _clear()


## His feet no longer shuffle under him with the body: each stays where it stands until the body has gone past it, and is then lifted and
## set down the new way (RigAnimator.turns_feet, test_turns_round). Both step, neither is left behind, and the one that bears him does not slide.
func t_turn_in_place() -> void:
	await _turn_here(true)
	RigAnimator.turns_feet = false                # planted: they go round with him
	await _turn_here(false)
	RigAnimator.turns_feet = true


func _turn_here(good: bool) -> void:
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(20)
	var y0 := p.rotation.y
	var stepped := [0, 0]
	var slides := 0.0                             # m/s
	var spins := 0.0                              # rad/s
	var was: Array[Transform3D] = []
	var ground := INF
	for i in 80:
		if i < 20:
			_mouse(Vector2(40, 0))
		await _frames(1)
		if p.anim._turn_foot >= 0:
			stepped[p.anim._turn_foot] += 1
		var now: Array[Transform3D] = []
		for b: StringName in [&"foot_r", &"foot_l"]:
			now.append((p.rig.bones[b] as Node3D).global_transform)
		if was.is_empty():
			ground = minf(now[0].origin.y, now[1].origin.y)
		else:
			for k in 2:
				if maxf(now[k].origin.y, was[k].origin.y) - ground < 0.004:
					slides = maxf(slides, Vector2(now[k].origin.x - was[k].origin.x, now[k].origin.z - was[k].origin.z).length() * 60.0)
					spins = maxf(spins, absf(angle_difference(atan2(was[k].basis.z.x, was[k].basis.z.z), atan2(now[k].basis.z.x, now[k].basis.z.z))) * 60.0)
		was = now
	if not good:
		check(slides > 0.12 or spins > 0.6, "planted, feet that go round with the body: one that stands slides %.0f mm/s and turns %.2f rad/s" % [slides * 1000.0, spins])
		await _clear()
		return
	check(absf(angle_difference(y0, p.rotation.y)) > 1.0, "body turned with the mouse (%.2f rad)" % angle_difference(y0, p.rotation.y))
	var left := maxf(absf(angle_difference(p.anim._foot_yaw[0], p.rotation.y)), absf(angle_difference(p.anim._foot_yaw[1], p.rotation.y)))
	check(stepped.min() > 0 and left < RigAnimator.TURN_FROM + 0.05, "feet step round while turning on the spot (frames in the air: right %d, left %d; %.2f rad behind the body in the end)" % [stepped[0], stepped[1], left])
	check(slides < 0.12 and spins < 0.6, "a foot that bears him does not slide while he turns (%.0f mm/s, %.2f rad/s)" % [slides * 1000.0, spins])
	await _clear()


# ---------- combat ----------

func _duel(family := &"blade", dist := 1.05) -> Array:
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	if family != p.family:
		p.set_family(family)
	var d := _dummy(p.global_position + Vector3(0, 0, -dist), p.global_position, 2)
	d.respawn_time = 0.5
	await _frames(15)
	return [pc, d]


func _click(frames := 4) -> void:
	await _hold(&"attack", frames)


func t_simple_light() -> void:
	var pd := await _duel()
	var pc: PlayerController = pd[0]
	var p := pc.actor
	var d: NpcDummy = pd[1]
	check(pc.combat.style == &"simple", "combat.style defaults to simple")
	var states := {}
	d.fsm.state_changed.connect(func(_a: int, b: int) -> void: states[ActionFSM.name_of(b)] = true)
	await _click()
	await _frames(40)
	check(d.hp < d.max_hp, "a click cuts the dummy (hp %.0f)" % d.hp)
	check(not p.hits_log.is_empty() and p.hits_log[0].swing == &"right" and not p.hits_log[0].heavy, "first click = light cut from the right")
	check(states.has("HITSTUN"), "dummy flinches (hitstun) %s" % [states.keys()])
	await _frames(20)
	await _click()
	await _frames(45)
	check(p.hits_log.size() >= 2 and p.hits_log[-1].swing == &"left", "second click chains a cut from the left")


func t_simple_heavy() -> void:
	var pd := await _duel()
	var pc: PlayerController = pd[0]
	var p := pc.actor
	var d: NpcDummy = pd[1]
	var states := {}
	d.fsm.state_changed.connect(func(_a: int, b: int) -> void: states[ActionFSM.name_of(b)] = true)
	await _click(30)
	await _frames(50)
	check(not p.hits_log.is_empty(), "held click lands")
	if not p.hits_log.is_empty():
		var h: Dictionary = p.hits_log[0]
		check(h.heavy and h.swing == &"overhead", "hold = heavy overhead (heavy %s, %s)" % [h.heavy, h.swing])
		var light := float(CombatData.weapon_damage(&"blade", "swing")[1]) * CombatData.zone_mult(h.zone)
		check(float(h.damage) >= light * 1.4, "heavy damage %.0f on the %s (a light there ~%.0f)" % [h.damage, h.zone, light])
	check(states.has("STAGGER"), "dummy staggers from the heavy %s" % [states.keys()])


func t_directional() -> void:
	var moves := {&"right": Vector2(14, 0), &"left": Vector2(-14, 0), &"overhead": Vector2(0, -10), &"thrust": Vector2(0, 10)}
	for dir: StringName in moves:
		var pd := await _duel()
		var pc: PlayerController = pd[0]
		var p := pc.actor
		var d: NpcDummy = pd[1]
		await _hold(&"toggle_style", 2)
		check(pc.combat.style == &"directional", "B switches combat.style to directional")
		for i in 3:
			_mouse(moves[dir])
			await _frames(1)
		await _click()
		await _frames(45)
		var ok: bool = not p.hits_log.is_empty() and p.hits_log[0].swing == dir
		check(ok, "mouse %s -> %s swing hits (%s, zone %s, hp %.0f)" % [moves[dir], dir,
			p.hits_log[0].swing if not p.hits_log.is_empty() else "miss", p.hits_log[0].zone if not p.hits_log.is_empty() else "-", d.hp])
		await _clear()
	# Directional heavy: hold in a direction.
	var pd2 := await _duel()
	var p2c: PlayerController = pd2[0]
	var p2 := p2c.actor
	await _hold(&"toggle_style", 2)
	for i in 3:
		_mouse(Vector2(-14, 0))
		await _frames(1)
	await _click(30)
	await _frames(50)
	check(not p2.hits_log.is_empty() and p2.hits_log[0].heavy and p2.hits_log[0].swing == &"left", "directional hold = heavy in the chosen direction")


## Swings are aimed by direction (overhead -> head, side cuts -> chest/arms, thrust -> chest) and the zone
## is where the edge actually lands; every zone (head, torso, arm, leg) can be hit.
func t_hit_zones() -> void:
	var want := {&"overhead": [&"head"], &"right": [&"torso", &"arm"], &"left": [&"torso", &"arm"], &"thrust": [&"torso"]}
	var got := {}
	for fam: StringName in [&"blade", &"heavy"]:
		for dir: StringName in want:
			var pd := await _duel(fam, 1.05 if fam == &"blade" else 1.15)
			var pc: PlayerController = pd[0]
			var p := pc.actor
			p.fsm.begin_attack(dir)
			await _frames(50)
			var h: Dictionary = p.hits_log[0] if not p.hits_log.is_empty() else {}
			var ok: bool = not h.is_empty() and h.zone in want[dir]
			var near := 9.0
			if not h.is_empty():
				got[h.zone] = true
				near = float(h.zone_gap)      # the contact point is in that zone's box (within the blade's radius)
			check(ok and near <= WeaponKit.FAMILY[fam].radius + 0.02, "%s %s lands on the %s (%s) at height %.2f m, %.3f m from that box" % [fam, dir,
				h.get("zone", "-"), "/".join(want[dir]), (h.local_point as Vector3).y if not h.is_empty() else -1.0, near])
			await _clear()
	# Legs: aim down (look at the feet) and cut.
	var pd2 := await _duel()
	var p2c: PlayerController = pd2[0]
	var p2 := p2c.actor
	p2c.cam_pitch = -1.4
	await _frames(10)
	p2.fsm.begin_attack(&"right")
	await _frames(50)
	var lz: StringName = p2.hits_log[0].zone if not p2.hits_log.is_empty() else &"-"
	got[lz] = true
	check(lz == &"leg", "a cut aimed at the feet hits a leg (%s)" % lz)
	await _clear()
	# Arms: a target standing side-on presents an arm to the side cut that sweeps into its front first
	# (with the sub-stepped sweep the earliest contact wins, so the other cut meets its back/torso first).
	var side_on := {}
	for side in [1.0, -1.0]:
		var zs := {}
		for cut: StringName in [&"left", &"right", &"thrust"]:
			var p3c := _player(60, 100, Vector3(0, 0, -1))
			var p3 := p3c.actor
			var at := p3.global_position + Vector3(0, 0, -1.05)
			var d3 := _dummy(at, at + Vector3(side, 0, 0), 6)
			await _frames(15)
			p3.fsm.begin_attack(cut)
			await _frames(50)
			var az: StringName = p3.hits_log[0].zone if not p3.hits_log.is_empty() else &"-"
			got[az] = true
			zs[cut] = az
			await _clear()
		side_on[side] = zs
	# The arm box stands only 0.07 m proud of the torso box side-on, and the earliest contact along the
	# sub-stepped arc wins, so which attack finds the arm depends on the blade's offset (it is the player's
	# right hand): require the arm from at least one side-on case, and report all six.
	var arm_cases := 0
	for side in side_on:
		for cut in side_on[side]:
			if side_on[side][cut] == &"arm":
				arm_cases += 1
	check(arm_cases >= 1, "a side-on target is struck on the arm (%d of 6 side-on attacks: %s)" % [arm_cases, side_on])
	check(got.has(&"head") and got.has(&"torso") and got.has(&"arm") and got.has(&"leg"), "every zone hittable %s" % [got.keys()])


func t_block() -> void:
	var pd := await _duel()
	var pc: PlayerController = pd[0]
	var p := pc.actor
	var d: NpcDummy = pd[1]
	d.block_mode = &"always"
	await _frames(10)
	await _click()
	await _frames(45)
	var chip: float = float(p.hits_log[0].damage) * 0.15 if not p.hits_log.is_empty() else 0.0
	var want_hp: float = d.max_hp - chip / 0.15 * float(CombatRules.block_cost(1.0, d.family, d.stance, &"simple").pass_frac)
	check(not p.hits_log.is_empty() and p.hits_log[0].result == &"blocked" and absf(d.hp - want_hp) < 0.01, "a guarded dummy blocks the cut (%s, hp %.1f = (1 - block_eff) + chip passes, want %.1f)" % [p.hits_log[0].result if not p.hits_log.is_empty() else "miss", d.hp, want_hp])
	await _click(30)
	await _frames(60)
	check(p.hits_log.size() >= 2 and p.hits_log[-1].result == &"blocked", "a blade heavy is still blocked")
	await _hold(&"swap_weapon", 2)
	await _frames(5)
	check(p.family == &"heavy", "Q swaps to the two-handed axe")
	await _click(35)
	await _frames(80)
	check(p.hits_log.size() >= 3 and p.hits_log[-1].result == &"guard_break", "an axe heavy breaks the guard (%s)" % [p.hits_log[-1].result if p.hits_log.size() >= 3 else "miss"])
	# The player blocks the dummy's swing.
	await _frames(60)
	d.block_mode = &"never"
	d.fsm.set_block(false)
	d.set_family(&"blade")
	d.global_position = p.global_position + p.global_basis.z * 1.0
	d.velocity = Vector3.ZERO
	Input.action_press(&"block")
	await _frames(25)                         # well past the parry window: a plain block
	d.fsm.begin_attack(&"right", false, false)
	await _frames(40)
	Input.action_release(&"block")
	check(not d.hits_log.is_empty() and d.hits_log[-1].result == &"blocked", "the player's RMB guard blocks an NPC swing (%s)" % [d.hits_log[-1].result if not d.hits_log.is_empty() else "miss"])


func t_heavy_family() -> void:
	var pd := await _duel(&"heavy", 1.15)
	var pc: PlayerController = pd[0]
	var p := pc.actor
	var d: NpcDummy = pd[1]
	await _frames(5)
	await _click()
	await _frames(60)
	check(not p.hits_log.is_empty() and p.hits_log[0].family == &"heavy", "two-handed axe light lands (hp %.0f)" % d.hp)
	var grip := (p.weapon.get_node("GripL") as Node3D).global_position
	var hand := (p.rig.bones[&"hand_l"] as Node3D).global_transform * Vector3(0, -2.0 * S, 0)   # the fist, 2 voxels below the wrist
	check(hand.distance_to(grip) < 0.08, "left hand reaches the haft by IK (%.3f m)" % hand.distance_to(grip))


func _dodge_duel(dodge: bool) -> Array:
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	var d := _dummy(p.global_position + Vector3(0, 0, -1.0), p.global_position, 5, &"blade")
	await _frames(15)
	var hp0 := p.hp
	var a := p.global_position
	d.fsm.begin_attack(&"right")
	# Dodge late in the dummy's windup, so its blade arrives inside the i-frames.
	while d.fsm.state == ActionFSM.State.WINDUP and d.fsm.clip_t < 0.12:
		await _frames(1)
	if dodge:
		Input.action_press(&"move_forward")      # dodge into the swing: only the i-frames can save us
		Input.action_press(&"dodge")
		await _frames(2)
		Input.action_release(&"dodge")
	await _frames(30)
	Input.action_release(&"move_forward")
	var res: StringName = d.hits_log[-1].result if not d.hits_log.is_empty() else &"miss"
	var out := [res, hp0 - p.hp, _flat(p.global_position, a)]
	await _clear()
	return out


func t_dodge() -> void:
	# Control: the same swing without a dodge lands.
	var c := await _dodge_duel(false)
	check(c[0] == &"hit" and float(c[1]) > 0.0, "control: the NPC's cut hits a standing player (%s, -%.0f hp)" % [c[0], c[1]])
	# With a dodge, the sweep still reaches the player's hurtboxes, and the real hit path answers "dodged".
	var r := await _dodge_duel(true)
	check(r[0] == &"dodged" and float(r[1]) == 0.0, "dodge i-frames avoid the NPC's real swing (%s, -%.0f hp)" % [r[0], r[1]])
	check(float(r[2]) > 0.3, "dodge hop moved the player %.2f m" % r[2])
	# A back-dodge in the open covers ground.
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(10)
	var a := p.global_position
	await _hold(&"dodge", 2)
	await _frames(30)
	check(_flat(p.global_position, a) > 0.5, "dodge hops back %.2f m" % _flat(p.global_position, a))


func t_shove() -> void:
	var pd := await _duel(&"blade", 0.9)
	var pc: PlayerController = pd[0]
	var p := pc.actor
	var d: NpcDummy = pd[1]
	var a := d.global_position
	var states := {}
	d.fsm.state_changed.connect(func(_x: int, b: int) -> void: states[ActionFSM.name_of(b)] = true)
	await _hold(&"shove", 2)
	await _frames(40)
	check(_flat(d.global_position, a) > 0.25, "shove pushes the dummy back %.2f m" % _flat(d.global_position, a))
	check(states.has("STAGGER"), "and staggers it")


func t_death_respawn() -> void:
	var pd := await _duel(&"heavy", 1.15)
	var pc: PlayerController = pd[0]
	var p := pc.actor
	var d: NpcDummy = pd[1]
	d.respawn_time = 2.0
	var tries := 0
	# Measured (combat/tests/measure_weapon_reach.gd): the voxel Dane axe's tip reaches 1.37 m from the hero's
	# axis, and a heavy (WeaponKit.FAMILY.heavy.knock 2.2 m/s) moves a standing dummy about 0.42 m. The rule
	# the knockback is sized by: a second heavy from the same spot still lands. After that the dummy is out of
	# reach and the player has to step in, on the real movement keys.
	var spot := p.global_position
	await _click(30)
	await _frames(70)
	tries += 1
	var n1 := p.hits_log.size()
	var gap1 := _flat(p.global_position, d.global_position)
	check(n1 >= 1 and gap1 < 1.15 + 0.50, "first heavy lands and knocks the dummy back to %.2f m (from 1.15)" % gap1)
	if not d.is_down():
		await _click(30)
		await _frames(70)
		tries += 1
		check(p.hits_log.size() > n1, "a second heavy from the same spot still reaches (dummy at %.2f m, player moved %.2f m)" % [gap1, _flat(p.global_position, spot)])
	while not d.is_down() and tries < 6:
		if _flat(p.global_position, d.global_position) > 1.10:
			Input.action_press(&"move_forward")
			var walk := 0
			while _flat(p.global_position, d.global_position) > 1.10 and walk < 120:
				await _frames(1)
				walk += 1
			Input.action_release(&"move_forward")
			await _frames(8)
		await _click(30)
		await _frames(70)
		tries += 1
	check(d.is_down(), "dummy goes down after %d heavies (%s)" % [tries, "killed" if d.dead else "downed"])
	check(d.deeds.count(CombatDeeds.DEFEAT) + d.deeds.count(CombatDeeds.KILL) == 1, "one Defeat/Kill deed for it (%d / %d)" % [d.deeds.count(CombatDeeds.DEFEAT), d.deeds.count(CombatDeeds.KILL)])
	await _frames(40)
	var up := (d.rig.get_node("Body") as Node3D).global_basis.y
	check(up.y < 0.3, "body toppled to the ground (up.y %.2f)" % up.y)
	await _frames(100)
	check(not d.is_down() and d.hp == d.max_hp, "dummy gets back up")
	var up2 := (d.rig.get_node("Body") as Node3D).global_basis.y
	check(up2.y > 0.95, "standing again (up.y %.2f)" % up2.y)


func t_npc_patrol() -> void:
	var a := arena.ground(40, 60, 0.5)
	var b := arena.ground(40, 110, 0.5)
	var d := _dummy(a, b, 3)
	d.patrol = [a, b]
	d.pause_time = Vector2(0.3, 0.5)
	var near_a := 9.0
	var near_b := 9.0
	var leg := 0.0
	for i in 420:
		await _frames(1)
		if d.is_on_floor():
			near_b = minf(near_b, _flat(d.global_position, b))
			if near_b < 0.3:
				near_a = minf(near_a, _flat(d.global_position, a))
		leg = maxf(leg, absf((d.rig.bones[&"upper_leg_r"] as Node3D).rotation.x))
	check(near_b < 0.3 and near_a < 0.3, "patrol reaches both waypoints on the floor and returns (%.2f, %.2f m)" % [near_b, near_a])
	check(leg > deg_to_rad(12.0), "walks with a gait (%.1f deg)" % rad_to_deg(leg))


func t_seated_actions() -> void:
	var errs := []
	for i in 6:
		var act: StringName = [&"drink", &"wipe", &"talk", &"strum", &"dice", &"sleep"][i]
		var d := _dummy(arena.ground(20 + i * 14, 150, 0.5), arena.ground(20 + i * 14, 100), 10 + i)
		d.sitting = &"sit"
		d.anim.action = act
		var lo := 99.0
		var hi := -99.0
		for f in 200:
			await _frames(1)
			var r := (d.rig.bones[&"upper_arm_r"] as Node3D).rotation
			lo = minf(lo, r.x + r.y)
			hi = maxf(hi, r.x + r.y)
		var thigh := -(d.rig.bones[&"upper_leg_r"] as Node3D).basis.y
		if thigh.z < 0.9:
			errs.append("%s: thighs not level (%s)" % [act, thigh])
		if not act in [&"strum", &"sleep"] and hi - lo < 0.15:
			errs.append("%s: arms still (%.2f)" % [act, hi - lo])
	check(errs.is_empty(), "seated actions (drink, wipe, talk, strum, dice, sleep) animate real arms %s" % [errs])


func t_style_toggle() -> void:
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(5)
	await _hold(&"toggle_style", 2)
	check(pc.combat.style == &"directional", "B -> directional")
	await _hold(&"toggle_style", 2)
	check(pc.combat.style == &"simple", "B -> simple")


# ---------- M2: contact, stances, stamina, parry, defeat ----------

## BACKLOG: overhead and axe swings must visibly reach contact. The swing is sub-stepped between physics
## ticks and the body is frozen at the exact contact pose for the hit-stop: at hit_dealt (and through the
## hit-stop) the weapon's own segment touches the hurtbox that was hit.
func t_contact_freeze() -> void:
	for case: Array in [[&"blade", &"overhead", true], [&"heavy", &"right", true], [&"heavy", &"overhead", true], [&"blade", &"right", false]]:
		var fam: StringName = case[0]
		var dir: StringName = case[1]
		var pd := await _duel(fam, 1.05 if fam == &"blade" else 1.15)
		var pc: PlayerController = pd[0]
		var p := pc.actor
		var gap := [9.0]
		var frozen := [false]
		p.hit_dealt.connect(func(info: Dictionary) -> void:
			var hb: Hurtbox = null
			for h in (info.target as RigActor)._hurt_areas():
				if (h as Hurtbox).zone == info.zone and (h as Node).get_meta(&"bone", &"") == info.bone:
					hb = h
			if hb == null:
				return
			var seg := p.weapon_segment()
			var g := 9.0
			for k in 17:
				g = minf(g, hb.signed_distance((seg[0] as Vector3).lerp(seg[1], k / 16.0)))
			gap[0] = g
			frozen[0] = p.fsm.hitstop > 0.0)
		p.command(&"attack_press", {"dir": dir})
		if not case[2]:
			p.command(&"attack_release")
		var tip0 := Vector3.ZERO
		var held := -1.0
		for i in 90:
			await _frames(1)
			if not p.hits_log.is_empty() and held < 0.0:
				tip0 = p.weapon_segment()[1]
				await _frames(1)
				held = tip0.distance_to(p.weapon_segment()[1]) if p.fsm.hitstop > 0.0 else 0.0
		p.command(&"attack_release")
		var r := float(WeaponKit.FAMILY[fam].radius)
		check(not p.hits_log.is_empty(), "%s %s%s lands" % [fam, dir, " heavy" if case[2] else ""])
		check(gap[0] <= r + 0.02, "%s %s: at hit_dealt the weapon touches the struck box (gap %.3f m, radius %.3f)" % [fam, dir, gap[0], r])
		check(frozen[0] and held >= 0.0 and held < 0.01, "%s %s: the hit-stop holds the contact pose (tip moved %.4f m)" % [fam, dir, held])
		var mx := 0
		for n: int in p.substeps_log:
			mx = maxi(mx, n)
		check(mx >= 2 or dir == &"right" and fam == &"blade", "%s %s: the arc was sub-stepped (max %d sub-steps per tick)" % [fam, dir, mx])
		await _clear()


## Stances (data/combat/stances.json): press attacks faster than guard; switching takes 0.3 s.
func t_stances() -> void:
	var lens := {}
	for st: StringName in [&"guard", &"flow"]:
		var pc := _player(60, 100, Vector3(0, 0, -1))
		var p := pc.actor
		await _frames(5)
		p.command(&"stance", {"stance": st})
		await _frames(25)
		check(p.stance == st and p.anim.stance == st, "stance %s set" % st)
		p.command(&"attack_press", {"dir": &"right"})
		p.command(&"attack_release")
		var n := 0
		while p.fsm.state == ActionFSM.State.WINDUP and n < 60:
			await _frames(1)
			n += 1
		lens[st] = n
		await _clear()
	check(int(lens[&"flow"]) < int(lens[&"guard"]), "flow (attack_speed 1.1) winds up faster than guard (0.95): %d vs %d frames" % [lens[&"flow"], lens[&"guard"]])
	var pc2 := _player(60, 100, Vector3(0, 0, -1))
	var p2 := pc2.actor
	await _frames(5)
	await _hold(&"stance_cycle", 2)
	check(p2.stance == &"flow", "R cycles guard -> flow (%s)" % p2.stance)
	p2.command(&"attack_press", {"dir": &"right"})
	check(p2.fsm.state == ActionFSM.State.IDLE, "no attack during the 0.3 s stance switch")


## Stamina: attacks spend it, an empty pool winds the actor (no attacks), and it regenerates.
func t_stamina() -> void:
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	await _frames(5)
	var s0 := p.vitals.stamina
	p.command(&"attack_press", {"dir": &"right"})
	p.command(&"attack_release")
	await _frames(2)
	check(p.vitals.stamina < s0, "a cut spends stamina (%.0f -> %.0f)" % [s0, p.vitals.stamina])
	p.vitals.stamina = 3.0
	await _frames(40)
	p.command(&"attack_press", {"dir": &"right"})
	p.command(&"attack_release")
	await _frames(2)
	p.vitals.spend(50.0)
	check(p.vitals.is_winded(), "running the pool dry winds the actor")
	await _frames(45)
	p.command(&"attack_press", {"dir": &"left"})
	check(not p.fsm.is_attack(), "no attack while winded")
	await _frames(150)
	check(not p.vitals.is_winded() and p.vitals.stamina > 20.0, "stamina regenerates (%.0f)" % p.vitals.stamina)


## A guard raised just before the blow parries: the attacker recoils, the defender gets a riposte.
func t_parry() -> void:
	var pd := await _duel()
	var pc: PlayerController = pd[0]
	var p := pc.actor
	var d: NpcDummy = pd[1]
	d.set_family(&"blade")
	await _frames(5)
	var states := {}
	d.fsm.state_changed.connect(func(_a: int, b: int) -> void: states[ActionFSM.name_of(b)] = true)
	d.fsm.begin_attack(&"right", false, false)
	# Raise the guard a few frames before the blade arrives (windup 0.2 s).
	while d.fsm.state == ActionFSM.State.WINDUP and d.fsm.clip_t < 0.16:
		await _frames(1)
	p.command(&"block", {"on": true, "dir": &""})
	await _frames(30)
	var res: StringName = d.hits_log[-1].result if not d.hits_log.is_empty() else &"miss"
	check(res == &"parried", "a late guard parries (%s)" % res)
	check(states.has("STAGGER"), "the attacker recoils %s" % [states.keys()])
	check(p.hp == p.max_hp, "no damage through a parry")


## In a directional fight the NPC reads the incoming swing after its read delay and guards that side.
func t_guard_npc_directional() -> void:
	var pd := await _duel()
	var pc: PlayerController = pd[0]
	var p := pc.actor
	var d: NpcDummy = pd[1]
	d.block_mode = &"always"
	d.foe = p
	await _hold(&"toggle_style", 2)
	await _frames(20)
	p.command(&"attack_press", {"dir": &"overhead"})
	await _frames(int(ceil(CombatRules.read_delay(d.skill, 0.0, 0.0) * 60.0)) + 3)
	check(d.block_dir == &"overhead", "NPC guard follows the read swing (%s)" % d.block_dir)
	p.command(&"attack_release")
	await _frames(40)
	var res: StringName = p.hits_log[-1].result if not p.hits_log.is_empty() else &"miss"
	check(res == &"blocked" or res == &"guard_break", "the matched guard stops the overhead (%s)" % res)
	# A wrong guard does not stop a directional cut.
	await _frames(40)
	d.block_mode = &"never"
	await _frames(2)
	d.command(&"block", {"on": true, "dir": &"left"})
	d.block_mode = &"manual"
	await _frames(25)
	var n := p.hits_log.size()
	p.command(&"attack_press", {"dir": &"right"})
	p.command(&"attack_release")
	await _frames(40)
	res = p.hits_log[-1].result if p.hits_log.size() > n else &"miss"
	check(res == &"hit", "a guard on the wrong side lets a directional cut through (%s)" % res)


## A player at 0 hp is downed (combat.permadeath off): a Defeat deed naming the victor, and a preview of
## the defeat outcome (defeat.json) for the situation hook.
func t_player_downed() -> void:
	var pd := await _duel(&"blade", 1.0)
	var pc: PlayerController = pd[0]
	var p := pc.actor
	var d: NpcDummy = pd[1]
	d.set_family(&"blade")
	d.victor_kind = &"bandit"
	var got := []
	p.downed.connect(func(info: Dictionary) -> void: got.append(info))
	p.vitals.hp = 5.0
	d.fsm.begin_attack(&"right", false, false)
	await _frames(40)
	check(p.is_down() and not p.dead, "the player is downed, not killed")
	var deed := p.deeds.last(CombatDeeds.DEFEAT)
	check(not deed.is_empty() and int(deed.agent) == d.actor_id and (deed.targets as Array)[0] == p.actor_id and deed.subkind == &"bandit",
		"a Defeat deed: agent %s, targets %s, victor %s" % [deed.get("agent"), deed.get("targets"), deed.get("subkind")])
	check(got.size() == 1 and not (got[0].preview as Dictionary).is_empty() and String(got[0].preview.situation_kind) != "",
		"downed() carries the defeat preview (%s -> %s)" % [got[0].preview.outcome if not got.is_empty() else "-", got[0].preview.situation_kind if not got.is_empty() else "-"])
	check(p.fsm.state == ActionFSM.State.DOWNED, "FSM is DOWNED")
	p.command(&"attack_press", {"dir": &"right"})
	check(not p.fsm.is_attack(), "no attacks while downed")
	p.get_up(0.25)
	await _frames(5)
	check(not p.is_down() and is_equal_approx(p.hp, p.max_hp * 0.25), "back on the feet when the host says so")


## Yield (hold Y) kneels and emits a Yield deed; the victor spares (Spared deed) or finishes (Kill,
## dishonour). Striking a yielded foe is flagged dishonour.
func t_yield_spare() -> void:
	var pd := await _duel()
	var pc: PlayerController = pd[0]
	var p := pc.actor
	var d: NpcDummy = pd[1]
	await _frames(5)
	d.command(&"yield", {"to": p.actor_id})
	await _frames(10)
	check(d.yielded and d.fsm.state == ActionFSM.State.YIELDED, "the NPC yields (kneels)")
	var y := d.deeds.last(CombatDeeds.YIELD)
	check(not y.is_empty() and (y.targets as Array) == [p.actor_id], "a Yield deed to the player")
	p.command(&"spare", {"target": d.actor_id})
	await _frames(10)
	check(not d.yielded and p.deeds.count(CombatDeeds.SPARED) == 1, "spare: a Spared deed, the NPC gets up")
	d.command(&"yield", {"to": p.actor_id})
	await _frames(5)
	p.command(&"finish", {"target": d.actor_id})
	await _frames(5)
	var k := p.deeds.last(CombatDeeds.KILL)
	check(d.dead and not k.is_empty() and int((k.payload as Array)[1]) & CombatDeeds.FLAG_DISHONOUR != 0, "finishing a yielded foe: Kill deed flagged dishonour")
	# The player's own yield: hold Y for a second.
	Input.action_press(&"yield")
	await _frames(70)
	Input.action_release(&"yield")
	check(p.yielded, "holding Y yields")
	check(p.deeds.last(CombatDeeds.YIELD).is_empty(), "with no foe there it is no fight lost: nobody hears of it")
	await _frames(5)
	Input.action_press(&"yield")
	await _frames(70)
	Input.action_release(&"yield")
	check(not p.yielded and p.fsm.state != ActionFSM.State.YIELDED, "holding Y again has him up")
	var e := d
	if e.is_down():
		e.revive(e.global_position, 0.0)
	p._last_hitter = e.actor_id
	p._last_hitter_at = Engine.get_physics_frames()
	p.yield_to(0)
	check((p.deeds.last(CombatDeeds.YIELD).get("targets", []) as Array) == [e.actor_id], "to whoever struck him it is a Yield deed")


## The controller never writes actor state: every change in a scripted fight arrives as a GameCommand.
func t_commands_only() -> void:
	var pc := _player(60, 100, Vector3(0, 0, -1))
	var p := pc.actor
	var ops := {}
	p.executed.connect(func(c: GameCommand) -> void: ops[c.op] = int(ops.get(c.op, 0)) + 1)
	await _frames(5)
	Input.action_press(&"move_forward")
	await _frames(10)
	Input.action_release(&"move_forward")
	await _click()
	await _hold(&"block", 5)
	await _hold(&"stance_press", 2)
	await _frames(40)
	await _hold(&"swap_weapon", 2)
	await _hold(&"toggle_style", 2)
	await _hold(&"toggle_style", 2)
	for op: StringName in [&"move", &"look", &"attack_press", &"attack_release", &"block", &"stance", &"equip", &"prefs"]:
		check(ops.has(op), "input reached the actor as '%s' commands (%d)" % [op, ops.get(op, 0)])
	check(p.stance == &"press" and p.family == &"heavy", "and the commands took effect (stance %s, family %s)" % [p.stance, p.family])
