extends SceneTree
## The actor fade and the right-stick target switch (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 2.4 and 2.5). Headless.
##   1. ActorFader.wanted: which figures fade for a lens and a hero, and how much.
##   2. ActorFader.step on real rigs through a PlayerController: the fade eases in and out, the hero and the
##      locked target never fade, first person and a tool camera let everything go, two slots do not undo
##      each other, a newly held item takes the fade.
##   3. Right stick while locked: past 0.7 switches once, re-arms under 0.3; the camera is not turned by it.
## Run: godot --headless --path game --script res://actors/player/tests/test_actor_fade_and_stick.gd   (exit = failed checks)

var fails := 0
var checks := 0


class Target extends Node3D:
	var tid := ""
	func lock_on_point() -> Vector3:
		return global_position + Vector3(0.0, 1.1, 0.0)
	func is_lock_on_valid(_slot: int) -> bool:
		return true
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
	_maths()
	await _rigs()
	await _stick()
	for a: StringName in [&"look_right", &"look_left"]:
		Input.action_release(a)
	print("ACTOR FADE, STICK SWITCH: %d checks, %d failed" % [checks, fails])
	quit(fails)


func _maths() -> void:
	print("== 1. who fades")
	# The explore camera: 4 m behind and about 0.95 m above the pivot; the hero's chest at the origin + 1 m.
	var lens := Vector3(0.0, 2.35, 3.9)
	var chest := Vector3(0.0, 1.0, 0.0)
	var h := 1.625
	var top := ActorFader.MAX_FADE
	var on_line := ActorFader.wanted(lens, chest, Vector3(0.0, 0.0, 2.0), h)
	check(is_equal_approx(on_line, top), "a figure standing on the sight line, half way: full fade (%.2f)" % on_line)
	var beyond := ActorFader.wanted(lens, chest, Vector3(0.0, 0.0, -2.0), h)
	check(is_zero_approx(beyond), "the foe beyond the hero: solid (%.2f)" % beyond)
	var facing := ActorFader.wanted(lens, chest, Vector3(0.0, 0.0, -1.0), h)
	check(is_zero_approx(facing), "a foe at sword's length in front of the hero: solid (%.2f)" % facing)
	var aside := ActorFader.wanted(lens, chest, Vector3(2.6, 0.0, 2.0), h)
	check(is_zero_approx(aside), "a figure 2.6 m to the side, half way: solid (%.2f)" % aside)
	var at_lens := ActorFader.wanted(lens, chest, Vector3(1.0, 0.0, 4.2), h)
	check(is_equal_approx(at_lens, top), "a figure beside the lens, off the line: full fade (%.2f)" % at_lens)
	var foreground := ActorFader.wanted(lens, chest, Vector3(-1.6, 0.0, 3.0), h)
	check(foreground > 0.05 and foreground < top, "a figure 1.8 m from the lens, in the foreground: part fade (%.2f)" % foreground)
	var behind_cam := ActorFader.wanted(lens, chest, Vector3(0.0, 0.0, 7.5), h)
	check(is_zero_approx(behind_cam), "a figure 3.6 m behind the camera: solid (%.2f)" % behind_cam)
	var beside_hero := ActorFader.wanted(lens, chest, Vector3(1.0, 0.0, 0.0), h)
	check(is_zero_approx(beside_hero), "a figure shoulder to shoulder with the hero, 1 m aside: solid (%.2f)" % beside_hero)
	var in_a_room := ActorFader.wanted(Vector3(0.0, 1.7, 0.4), chest, Vector3(0.0, 0.0, -1.3), h)
	check(is_zero_approx(in_a_room), "walls hold the lens at his head, a foe strikes at him: solid (%.2f)" % in_a_room)
	var prev := 2.0
	var mono := true
	var x := 0.0
	while x <= 3.0:
		var f := ActorFader.wanted(lens, chest, Vector3(x, 0.0, 1.6), h)
		if f > prev + 0.0001:
			mono = false
		prev = f
		x += 0.05
	check(mono and is_zero_approx(prev), "stepping sideways off the line the fade only ever falls, to zero")
	var low := ActorFader.wanted(lens, chest, Vector3(0.0, 0.0, 2.0), 0.6)
	check(low < on_line, "a low thing (0.6 m: a wolf) on the same spot is under the sight line and fades less (%.2f)" % low)
	check(top < 1.0 and top >= 0.75, "the fade stops at %.2f: a faded enemy is still a ghost on screen" % top)


func _rigs() -> void:
	print("== 2. rigs fade and come back")
	var arena := RigArena.new()
	root.add_child(arena)
	await _frames(2)
	var at := arena.ground(60, 100, 0.5)
	var pc: PlayerController = RigWorld.spawn_player(arena, at, atan2(0.0, -1.0), arena.mat, arena.glow)
	var p := pc.actor
	await _frames(8)
	pc.set_view(&"tp")
	pc.cam_pitch = PlayerController.TP_INITIAL_PITCH
	for i in 30:
		pc.update_camera(1.0 / 60.0)
	var cam := pc.cam
	var back := (cam.global_position - p.global_position) * Vector3(1, 0, 1)
	var side := back.normalized().cross(Vector3.UP)
	var blocker := RigWorld.spawn_actor(arena, p.global_position + back * 0.5 + side * 6.0, 0.0, arena.mat, arena.glow)
	var bystander := RigWorld.spawn_actor(arena, p.global_position - back.normalized() * 3.0, 0.0, arena.mat, arena.glow)
	await _frames(4)
	check(blocker.rig.is_in_group(VoxelRig.GROUP) and p.rig.is_in_group(VoxelRig.GROUP), "every built rig is in group voxel_rig")
	check(is_zero_approx(blocker.rig.fade), "a figure 6 m to the side is solid")
	blocker.global_position = p.global_position + back * 0.5      # steps onto the sight line (no frame passes here)
	pc._update_actor_fade(1.0 / 60.0)
	var first := blocker.rig.fade
	check(first > 0.0 and first < 0.2, "one frame in, the figure between lens and hero has only begun to fade (%.2f): no pop" % first)
	for i in 30:
		pc._update_actor_fade(1.0 / 60.0)
	check(is_equal_approx(blocker.rig.fade, ActorFader.MAX_FADE), "half a second on it is at the full %.2f" % blocker.rig.fade)
	var sk := blocker.rig.skins[0]
	check(is_equal_approx(float(sk.get_instance_shader_parameter(&"fade")), blocker.rig.fade), "the amount is on the skin mesh as the shader's instance uniform")
	check(is_zero_approx(p.rig.fade) and is_zero_approx(bystander.rig.fade), "the hero and the figure beyond him stay solid")
	check(blocker.rig.skins.size() == 1 and sk.mesh.get_surface_count() == 1, "the faded rig is still one mesh, one surface (no extra draw)")
	# Something handed to a faded figure takes the fade.
	var item := MeshInstance3D.new()
	item.mesh = BoxMesh.new()
	blocker.rig.hold(&"weapon_l", item)
	check(is_equal_approx(float(item.get_instance_shader_parameter(&"fade")), blocker.rig.fade), "an item put in a faded figure's hand is faded with it")
	# A second slot asking for less does not undo the first; releasing the first leaves the second's.
	blocker.rig.set_fade(0.3, 1)
	check(is_equal_approx(blocker.rig.fade, ActorFader.MAX_FADE), "a second player's camera asking for 0.30 leaves the larger fade in place")
	# The figure steps aside: it comes back, eased.
	blocker.global_position = p.global_position + back * 0.5 + side * 3.0
	pc._update_actor_fade(1.0 / 60.0)
	var easing := float(pc.fader._cur.get(blocker.rig.get_instance_id(), 0.0))
	check(easing < ActorFader.MAX_FADE and easing > 0.5, "stepped 3 m aside: this slot's fade is easing out (%.2f)" % easing)
	for i in 30:
		pc._update_actor_fade(1.0 / 60.0)
	check(is_equal_approx(blocker.rig.fade, 0.3) and pc.fader.faded_count() == 0, "then only the other slot's 0.30 is left, and this fader holds nothing")
	blocker.rig.set_fade(0.0, 1)
	check(is_zero_approx(blocker.rig.fade), "the other slot lets go: solid")
	# First person and a tool camera.
	blocker.global_position = p.global_position + back * 0.5
	await _frames(2)
	for i in 30:
		pc._update_actor_fade(1.0 / 60.0)
	check(blocker.rig.fade > 0.8, "back in the way: faded again (%.2f)" % blocker.rig.fade)
	pc.set_view(&"fp")
	for i in 30:
		pc._update_actor_fade(1.0 / 60.0)
	check(is_zero_approx(blocker.rig.fade), "first person: nothing is faded")
	pc.set_view(&"tp")
	for i in 30:
		pc.update_camera(1.0 / 60.0)
		pc._update_actor_fade(1.0 / 60.0)
	check(blocker.rig.fade > 0.8, "third person again: faded")
	pc.camera_override = true
	pc._update_actor_fade(1.0 / 60.0)
	check(is_zero_approx(blocker.rig.fade), "a tool takes the camera: everything is solid on that frame")
	pc.camera_override = false
	# The locked target is never faded, wherever it stands.
	var foe := Target.new()
	foe.tid = "foe"
	blocker.add_child(foe)
	foe.add_to_group(LockOnTargeter.GROUP)
	pc.lock._set_target({"id": "foe", "point": foe.lock_on_point(), "valid": true, "node": blocker})
	for i in 30:
		pc._update_actor_fade(1.0 / 60.0)
	check(pc.is_locked() and is_zero_approx(blocker.rig.fade), "the locked target stays solid even between the lens and the hero")
	pc.lock.clear()
	for i in 30:
		pc._update_actor_fade(1.0 / 60.0)
	check(blocker.rig.fade > 0.8, "lock dropped: it fades like anyone else")
	# Struck down on the same spot he covers nobody: solid, so that who stands over him sees him.
	blocker.fsm.down()
	for i in 150:
		await physics_frame
		pc._update_actor_fade(1.0 / 60.0)
	check(ActorFader.lies(blocker.rig) and not ActorFader.lies(bystander.rig), "who is struck down lies, who stands does not")
	check(is_zero_approx(blocker.rig.fade), "who lies there is solid, where standing he was a ghost (%.2f)" % blocker.rig.fade)
	pc._update_actor_fade(1.0 / 60.0)
	# A freed rig leaves nothing behind.
	blocker.queue_free()
	await _frames(3)
	pc._update_actor_fade(1.0 / 60.0)
	check(pc.fader.faded_count() == 0, "a figure that is freed while faded is forgotten")
	arena.queue_free()
	await _frames(3)


func _stick() -> void:
	print("== 3. right stick switches the locked target")
	var lock := LockOnTargeter.new(0)
	check(lock.feed_stick(1.0) == 0, "not locked: the stick switches nothing")
	lock._set_target({"id": "t", "point": Vector3(0, 1, -5), "valid": true})
	check(lock.feed_stick(0.5) == 0, "half deflection does nothing")
	check(lock.feed_stick(0.75) == 1, "past 0.7 to the right asks for one switch right")
	check(lock.feed_stick(1.0) == 0 and lock.feed_stick(0.9) == 0, "held over, it does not ask again")
	check(lock.feed_stick(0.4) == 0 and lock.feed_stick(0.8) == 0, "eased back to 0.4 (not under 0.3) and pushed again: still nothing")
	check(lock.feed_stick(0.2) == 0 and lock.feed_stick(-0.9) == -1, "back under 0.3, then left: one switch left")
	check(lock.feed_stick(0.9) == 0, "slammed straight across without passing the centre: nothing")
	check(lock.feed_stick(0.0) == 0 and lock.feed_stick(0.71) == 1, "through the centre and right again: one switch")

	# Through the controller: three targets ahead, the look_right action (the pad's right stick) held and let go.
	var arena := RigArena.new()
	root.add_child(arena)
	await _frames(2)
	var pc: PlayerController = RigWorld.spawn_player(arena, arena.ground(60, 100, 0.5), atan2(0.0, -1.0), arena.mat, arena.glow)
	var p := pc.actor
	pc.hosted = true
	await _frames(8)
	pc.set_view(&"tp")
	var fwd := Vector3(-sin(pc.cam_yaw), 0.0, -cos(pc.cam_yaw))
	var right := Vector3(cos(pc.cam_yaw), 0.0, -sin(pc.cam_yaw))
	var ids := ["left", "mid", "right"]
	for i in 3:
		var t := Target.new()
		t.tid = ids[i]
		arena.add_child(t)
		t.global_position = p.global_position + fwd * 6.0 + right * (float(i - 1) * 2.5)
		t.add_to_group(LockOnTargeter.GROUP)
	await _frames(2)
	pc.press_lock_on()
	check(pc.lock.target_id == "mid", "locked the middle one of three (%s)" % pc.lock.target_id)
	var yaw0 := pc.cam_yaw
	Input.action_press(&"look_right", 1.0)
	pc.poll(1.0 / 60.0)
	check(pc.lock.target_id == "right", "stick right: the lock moves to the one on the right (%s)" % pc.lock.target_id)
	check(is_equal_approx(pc.cam_yaw, yaw0), "the stick did not turn the locked camera itself")
	for i in 30:
		pc.poll(1.0 / 60.0)
	check(pc.lock.target_id == "right", "holding the stick over for half a second does not keep switching")
	Input.action_release(&"look_right")
	pc.poll(1.0 / 60.0)
	Input.action_press(&"look_left", 1.0)
	for i in 20:
		pc.poll(1.0 / 60.0)                   # the 0.25 s switch cool-down of the first switch has passed by now
	check(pc.lock.target_id == "mid", "released, then left: back to the middle one (%s)" % pc.lock.target_id)
	Input.action_release(&"look_left")
	pc.poll(1.0 / 60.0)
	Input.action_press(&"look_left", 0.5)
	for i in 30:
		pc.poll(1.0 / 60.0)
	check(pc.lock.target_id == "mid", "a half push left switches nothing")
	Input.action_release(&"look_left")
	pc.press_lock_on()
	pc.poll(1.0 / 60.0)
	var yaw1 := pc.cam_yaw
	Input.action_press(&"look_right", 1.0)
	for i in 10:
		pc.poll(1.0 / 60.0)
	check(not pc.is_locked() and pc.cam_yaw < yaw1 - 0.1, "unlocked, the same stick turns the camera as before (%.2f rad)" % (pc.cam_yaw - yaw1))
	Input.action_release(&"look_right")
	arena.queue_free()
	await _frames(3)
