extends SceneTree
## Projectiles land where the crosshair points (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 5.2).
##
## A wall stands 10 m and 30 m from the hero. For each view (first person; third person with the shoulder
## offset at -0.40, 0 and +0.40 m, and the 0.55 m aim shoulder), each camera pitch and each draw (minimum
## 28 m/s, full 58 m/s, and the staff bolt at 34 m/s under gravity 1.2), the aim point is where the camera's
## centre ray meets the wall (AimSolver.aim_point, a real physics ray), the arrow leaves the bow hand
## (AimSolver.launch_velocity) and flies by RangedArrowProjectile.step_ballistic at 60 Hz until it lodges.
## Gate: the lodge point is within one voxel (1/16 m) of the aim point, every case.
## Also: a held bow draw does not release by itself (3 s), and releases on release.
## Run: godot --headless --path game --script res://combat/tests/test_projectile_aim.gd   (exit = failed checks)

const VOXEL := 1.0 / 16.0

var fails := 0
var checks := 0
var worst := {10: 0.0, 30: 0.0}
var cases := {10: 0, 30: 0}
var _root3d: Node3D


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	_run.call_deferred()


func _wall(z: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80.0, 80.0, 1.0)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0.0, 0.0, z + 0.5)      # near face at z
	return body


func _shoot(space: PhysicsDirectSpaceState3D, cam_pos: Vector3, cam_fwd: Vector3, hero: Vector3, speed: float, grav: float) -> Dictionary:
	var chest := hero + Vector3(0.0, 1.20, 0.0)
	var no_rids: Array[RID] = []
	var ap := AimSolver.aim_point(space, cam_pos, cam_fwd, no_rids, chest)
	var muzzle := chest + Vector3(0.0, 0.12, 0.55)          # the hero faces +Z
	var vel := AimSolver.launch_velocity(muzzle, ap["point"] as Vector3, speed, grav)
	var proj := RangedArrowProjectile.create_launched(muzzle, vel, "arrow", "steel", 20.0, 0.2, 1)
	proj.gravity = grav
	proj.set_physics_process(false)
	_root3d.add_child(proj)
	var hit := false
	for i in 900:
		if proj.step_ballistic(1.0 / 60.0, space):
			hit = true
			break
	var at := proj.global_position
	if hit and proj.last_hit_info.has("position"):
		at = proj.last_hit_info["position"]
	var err := at.distance_to(ap["point"] as Vector3) if hit else INF
	proj.free()
	return {"hit": hit, "error": err, "aimed": bool(ap["hit"]), "aim_point": ap["point"]}


func _run() -> void:
	_root3d = Node3D.new()
	root.add_child(_root3d)
	var hero := Vector3(0.0, 0.0, 0.0)
	var views := [
		{"name": "first person", "pos": Vector3(0.0, 1.34, 0.0), "tp": false},
		{"name": "third person, shoulder -0.40", "shoulder": -0.40, "tp": true},
		{"name": "third person, centred", "shoulder": 0.0, "tp": true},
		{"name": "third person, shoulder +0.40", "shoulder": 0.40, "tp": true},
		{"name": "third person, aim shoulder 0.55", "shoulder": 0.55, "tp": true, "dist": 1.9, "pivot": 1.45},
	]
	var shots := [
		{"name": "bow, minimum draw", "speed": 28.0, "grav": RangedArrowProjectile.GRAVITY},
		{"name": "bow, full draw", "speed": 58.0, "grav": RangedArrowProjectile.GRAVITY},
		{"name": "staff bolt", "speed": 34.0, "grav": 1.2},
	]
	for dist: int in [10, 30]:
		print("== wall at %d m" % dist)
		var wall := _wall(float(dist))
		_root3d.add_child(wall)
		await physics_frame
		await physics_frame
		var space := _root3d.get_world_3d().direct_space_state
		for v: Dictionary in views:
			var view_worst := 0.0
			var n := 0
			var all_hit := true
			for pitch: float in [-0.30, -0.10, 0.0, 0.12, 0.30]:
				for yaw: float in [-0.20, 0.0, 0.15]:
					var fwd := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)).normalized()
					var cam_pos: Vector3
					if bool(v["tp"]):
						var right := Vector3(-cos(yaw), 0.0, sin(yaw))        # screen right for a camera looking along +Z
						cam_pos = hero + Vector3(0.0, float(v.get("pivot", PlayerController.TP_PIVOT_HEIGHT)), 0.0) \
							- fwd * float(v.get("dist", PlayerController.TP_DISTANCE)) + right * float(v["shoulder"])
					else:
						cam_pos = v["pos"]
					for s: Dictionary in shots:
						var r := _shoot(space, cam_pos, fwd, hero, float(s["speed"]), float(s["grav"]))
						if not bool(r["aimed"]):
							continue           # the ray left the wall (looking at the sky or the floor): no aim point to measure
						n += 1
						cases[dist] += 1
						all_hit = all_hit and bool(r["hit"])
						view_worst = maxf(view_worst, float(r["error"]))
						worst[dist] = maxf(float(worst[dist]), float(r["error"]))
			check(n > 0 and all_hit and view_worst <= VOXEL, "%s: %d shots, worst miss %.4f m (gate %.4f m)" % [v["name"], n, view_worst, VOXEL])
		_root3d.remove_child(wall)
		wall.free()
		await physics_frame
	print("      worst miss at 10 m: %.4f m over %d shots; at 30 m: %.4f m over %d shots" % [worst[10], cases[10], worst[30], cases[30]])
	check(float(worst[10]) <= VOXEL and float(worst[30]) <= VOXEL, "every shot within one voxel at 10 m and 30 m")

	print("== a post between the camera and the hero is not the target")
	var post := StaticBody3D.new()
	post.collision_layer = 1
	var pcs := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(0.3, 4.0, 0.3)
	pcs.shape = pbox
	post.add_child(pcs)
	post.position = Vector3(0.0, 2.0, -2.0)
	_root3d.add_child(post)
	var far_wall := _wall(10.0)
	_root3d.add_child(far_wall)
	await physics_frame
	await physics_frame
	var sp := _root3d.get_world_3d().direct_space_state
	var none: Array[RID] = []
	var apb := AimSolver.aim_point(sp, Vector3(0.0, 1.6, -4.0), Vector3(0.0, 0.0, 1.0), none, Vector3(0.0, 1.2, 0.0))
	check(bool(apb["hit"]) and absf((apb["point"] as Vector3).z - 10.0) < 0.01, "aim point is on the far wall (z %.2f), not the post behind the hero" % (apb["point"] as Vector3).z)

	print("== a held draw does not release by itself")
	var fsm := ActionFSM.new(RigWorld.style(&"default"))
	CombatProfiles.bind(fsm, "recurve_bow", &"tp")
	fsm.begin_attack(&"thrust", true)
	for i in 180:
		fsm.tick(ActionFSM.FRAME)
	check(fsm.state == ActionFSM.State.WINDUP and fsm.draw_amount() >= 0.99, "after 3 s held the bow is still drawn (draw %.2f)" % fsm.draw_amount())
	var swing := fsm.swing_id
	fsm.release_attack()
	for i in 4:
		fsm.tick(ActionFSM.FRAME)
	check(fsm.state == ActionFSM.State.ACTIVE or fsm.state == ActionFSM.State.RECOVER, "releasing looses the arrow (swing %d)" % swing)

	_root3d.queue_free()
	await process_frame
	print("PROJECTILE AIM: %d checks, %d failed" % [checks, fails])
	quit(fails)
