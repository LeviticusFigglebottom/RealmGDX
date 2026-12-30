extends SceneTree
## A leap in his own eyes, and both hands on what needs two (the owner, 23 December; the lead, 29 December).
##   VH1  what he holds dips as he pushes off, comes up as he falls, is driven down by the landing and settles again
##   VH2  planted: nailed to the lens (ViewModel.heaves) it does neither
##   VH3  bare hands come up into the picture at the landing, and go again
##   VH4  so they do with the weapon on his back, and it is not in them
##   VH5  planted: they stay under the picture
##   VH6  both bare hands, not the right alone
##   VT   his guard broken, his fist is still seen on what he holds; planted: the weapon alone hangs at the edge
##   VB   thrown back by a blow he does not see his own belt; planted: he does
##   TV   at rest, ready and on guard both his fists on a great weapon are in the picture; planted: the left is not
##   TH1  a great axe, a hammer and a longsword that are out are held in both hands: standing, walking, running, in a jump
##   TH2  planted: let go by the left hand, it is told
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_view_heave.gd

const DT := 1.0 / 60.0
const HAND_M := 0.10                # the left fist from its place on the haft
const KITS := {"great_dane_axe": &"heavy_2h", "lucerne_warhammer": &"heavy_2h", "bastard_longsword": &"blade_2h"}

var _bad := 0
var pc: PlayerController


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	_bad += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arm(a: RigActor, kit: String) -> void:
	var item: Node3D = GearHolds.make(kit) if kit != "" else null
	var fam: StringName = &"heavy" if kit != "" else &""
	a.family = fam
	a.fsm.family = fam
	a.anim.family = fam
	a.set_weapon_stance(KITS[kit] if kit != "" else &"fists")
	a.rig.hold(&"weapon_r", item)
	a.rig.hold(&"weapon_l", null)
	a.weapon = item


## A leap on the spot: the lowest before he is up, the highest in the fall, the lowest and the highest after the landing, where it ends.
func _leap(read: Callable) -> Dictionary:
	var a := pc.actor
	for i in 60:
		await physics_frame
	var r := {push = 0.0, fall = 0.0, land = 0.0, past = -INF, end = 0.0}
	Input.action_press(&"jump")
	await physics_frame
	await physics_frame
	Input.action_release(&"jump")
	var up := false
	var down := false
	for i in 120:
		await process_frame
		up = up or not a.is_on_floor()
		down = down or up and a.is_on_floor()
		var y := float(read.call())
		if not down and a.velocity.y > 0.0:
			r.push = minf(r.push, y)
		elif not down:
			r.fall = maxf(r.fall, y)
		else:
			r.land = minf(r.land, y)
			r.past = maxf(r.past, y)
		r.end = y
	return r


func _at(vm: ViewModel, arm: Node3D) -> Vector2:
	var q := vm.camera.global_transform.affine_inverse() * (arm.get_node("Socket") as Node3D).global_position
	return Vector2(q.x / -q.z / ViewStances.TX * 0.5 + 0.5, 0.5 - q.y / -q.z / ViewStances.TY * 0.5)


## The highest place the lower hand reaches in a leap.
func _lowest(of: Callable) -> float:
	pc.actor.command(&"jump")
	var best := INF
	for i in 90:
		await process_frame
		best = minf(best, of.call())
	return best


## His guard is broken: his fist stays on what he holds, and in the picture with it.
func _thrown(vm: ViewModel) -> void:
	for kit: String in ["great_dane_axe", "bastard_longsword"]:
		for right: bool in ([true, false] if kit == "great_dane_axe" else [true]):
			ViewModel.holds_on = right
			_arm(pc.actor, kit)
			pc.actor.fsm.state = ActionFSM.State.STAGGER
			vm._cur = {}
			vm.update_pose(0.0)
			var at := _at(vm, vm.arm_r)
			_ok("VT", (maxf(at.x, at.y) < 0.98) == right, "%s%s, guard broken: his right fist at %s of the picture" % ["" if right else "planted, ", kit, at.snappedf(0.01)])
			pc.actor.fsm.state = ActionFSM.State.IDLE
	ViewModel.holds_on = true


## His guard is broken and he is thrown back: his own belt does not come into the picture as he looks straight on.
func _belt() -> void:
	var a := pc.actor
	for right: bool in [true, false]:
		PlayerController.eye_over_belt = right
		_arm(a, "great_dane_axe")
		a.vitals.hp = a.vitals.max_hp
		a.anim.ready = true
		for i in 60:
			await process_frame
		var on := Vector3(-sin(pc.cam_yaw), 0.0, -cos(pc.cam_yaw))
		a.receive_hit({"attacker": null, "attacker_id": 0, "target": a, "target_id": a.actor_id, "zone": &"torso", "bone": &"torso", "point": a.global_position + Vector3(0, 1.2, 0) + on * 0.3,
			"from": a.global_position + on * 1.4, "dir": -on, "push": -on, "swing": &"right", "heavy": true, "family": &"blade", "kind": &"slash",
			"style": &"simple", "stance": &"press", "from_back": false, "damage": 6.0, "dtype": "cut", "knock": 2.0, "guard_break": true, "poise": 200.0, "riposte": false})
		var high := INF
		var where := ""
		for i in 60:
			await process_frame
			var hips: Vector3 = (a.rig.bones[&"hips"] as Node3D).global_position
			var q := pc.cam.global_transform.affine_inverse() * (hips + on * 0.17 + Vector3.UP * 0.12)
			if q.z < -0.02:
				var y := 0.5 - q.y / -q.z / ViewStances.TY * 0.5
				if y < high:
					high = y
					where = "%.2f m ahead of his eye, %.2f under it" % [-q.z, -q.y]
		_ok("VB", (high > 1.0) == right, "%sthrown back (state %d), his belt comes up to %.2f of the picture's height (%s)" % ["" if right else "planted, ", a.fsm.state, high, where])
	PlayerController.eye_over_belt = true
	for i in 120:
		await process_frame


func _run() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var f := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(200, 1, 200)
	s.shape = b
	s.position.y = -0.5
	f.add_child(s)
	w.add_child(f)
	pc = RigWorld.spawn_player(w, Vector3(0, 0.02, 0), 0.0, RigBake.material(), RigBake.material())
	pc.set_view(&"fp")
	var vm := pc.vm
	_arm(pc.actor, "great_dane_axe")
	var heave := func() -> float: return vm._heave
	var r := await _leap(heave)
	_ok("VH1", r.push < -0.05 and r.fall > 0.04 and r.land < -0.03 and absf(r.end) < 0.01, "the axe: %.0f mm at the push, %+.0f in the fall, %.0f at the landing, %.1f at the end" % [r.push * 1e3, r.fall * 1e3, r.land * 1e3, r.end * 1e3])
	ViewModel.heaves = false
	r = await _leap(heave)
	ViewModel.heaves = true
	_ok("VH2", absf(r.push) + absf(r.fall) + absf(r.land) < 0.001, "planted, nailed to the lens: %s" % r)
	_arm(pc.actor, "")
	var seen := func() -> float: return float(vm.coverage(Vector2i(80, 45)).fraction)
	pc.actor.anim.ready = false
	r = await _leap(seen)
	_ok("VH3", maxf(r.fall, r.past) > 0.01 and r.end < 0.002, "bare hands fill %.3f of the picture in the fall, %.3f at the landing, %.3f after it" % [r.fall, r.past, r.end])
	ViewModel.heaves = false
	r = await _leap(seen)
	ViewModel.heaves = true
	_ok("VH5", maxf(r.fall, r.past) < 0.002, "planted, they stay down: %.3f" % maxf(r.fall, r.past))
	for both: bool in [true, false]:
		ViewModel.left_catches = both
		var hands := func() -> float: return maxf(_at(vm, vm.arm_r).y, _at(vm, vm.arm_l).y)      # the lower one of the two
		var low := await _lowest(hands)
		_ok("VH6", (low < 0.98) == both, "%sthe lower of his two bare hands comes up to %.2f of the picture's height (1 = its lower edge)" % ["" if both else "planted, the right alone: ", low])
	ViewModel.left_catches = true
	await _belt()
	_thrown(vm)
	_arm(pc.actor, "bastard_longsword")
	pc.actor.weapon.set_meta(&"gear_voxel", true)
	pc.actor.rests_arms = true
	pc.actor.anim.ready = false
	for i in 900:
		await physics_frame
		if pc.actor.rig.stowed and vm._lowered >= 1.0:
			break
	var sees := [0, 0]
	r = await _leap(func() -> float:
		var up := 1.0 - vm.down_now
		sees[0] += int(up > 0.2 and vm.weapon != null and vm.weapon.visible)
		sees[1] += int(up > 0.2 and vm.fp_kit == &"fists" and vm.arm_l.visible)
		return up)
	_ok("VH4", pc.actor.rig.stowed and r.past > 0.5 and r.end < 0.05 and sees[0] == 0 and sees[1] > 5, "the longsword put away (%s): his hands %.2f up at the landing, %.2f after it, %d frames of two empty hands, %d with the sword in them" % [pc.actor.rig.stowed, r.past, r.end, sees[1], sees[0]])
	_ok("VH4", vm.fp_kit == &"two_hand" and vm.weapon.visible, "and out of the picture it is the sword again")
	pc.actor.rests_arms = false
	await _two_seen()
	for kit: String in KITS:
		_both("TH1", kit, false)
	_both("TH2", "great_dane_axe", true)
	print("VIEW HEAVE: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(_bad)


## Both his fists on it are in the picture, at rest, ready and on guard.
func _two_seen() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	for kit: String in ["great_dane_axe", "lucerne_warhammer", "halberd", "bastard_longsword"]:
		var vm := ViewModel.new(null, pc.actor.rig.desc, null, null)
		root.add_child(vm)
		vm.attach_to_camera(cam, true)
		var w := GearHolds.make(kit)
		vm.set_weapon(w, w.get_meta(&"family", &"blade"))
		for i in 40:
			await process_frame
		for seen: bool in ([true, false] if kit == "great_dane_axe" else [true]):
			ViewModel.hands_seen = seen
			var out: Array = []
			var low := 0.0
			for state: StringName in ([&"relaxed", &"ready", &"block"] if kit != "bastard_longsword" else [&"ready", &"block"]):      # (at rest a sword sinks away, both fists with it)
				vm._cur = {}
				vm._cur_l = {}
				vm.update_pose(0.0, {}, state)
				await process_frame
				for arm: Node3D in [vm.arm_r, vm.arm_l]:
					var q := vm.camera.global_transform.affine_inverse() * (arm.get_node("Socket") as Node3D).global_position
					var at := Vector2(q.x / -q.z / ViewStances.TX * 0.5 + 0.5, 0.5 - q.y / -q.z / ViewStances.TY * 0.5)
					out.append(at.snappedf(0.01))
					low = maxf(low, maxf(at.y, at.x))
			_ok("TV", (low < 1.0) == seen, "%s%s: right and left fist in the picture (0..1), %sready, on guard: %s" % ["" if seen else "planted, ", kit, "at rest, " if kit != "bastard_longsword" else "", out])
		ViewModel.hands_seen = true
		vm.queue_free()
	cam.queue_free()


func _both(id: String, kit: String, planted: bool) -> void:
	var a := pc.actor
	pc.set_physics_process(false)
	a.set_physics_process(false)
	_arm(a, kit)
	a.rig.stowed = false
	a.anim.stowed = false
	var far: Array = []
	for how: Array in [["standing", 0.0, true], ["walking", 1.6, true], ["running", 4.8, true], ["in a jump", 3.0, false]]:
		var worst := 0.0
		for i in 90:
			a.anim.ready = false
			a.anim.speed = how[1]
			a.anim.local_vel = Vector3(0, 0, how[1])
			a.anim.on_floor = how[2]
			var pose := a.anim.evaluate(DT)
			if planted:
				pose[&"gear_ik"] = Vector3.ZERO
			a._pose(pose)
			if i > 50:
				var at := a.weapon.get_node_or_null(^"GripL") as Node3D
				worst = maxf(worst, (a.rig.sockets[&"weapon_l"] as Node3D).global_position.distance_to(at.global_position) if at != null else INF)
		far.append(roundf(worst * 1e3))
	_ok(id, (far.max() < HAND_M * 1e3) != planted, "%s%s: the left fist from its place on it, standing, walking, running, in a jump: %s mm" % ["planted, let go: " if planted else "", kit, far])
