extends SceneTree
## A brawl in the Flagon cost four times what the inn costs at rest: whoever pressed against a wall, a bench or another man tried a step
## of 1 to 4 voxels in vain, eight looks into the house's collision a tick. What spares the looks must never answer for them wrongly.
##   BR1  where RigActor._barred says no step is to be had, every height tried in full ends in something (many places, ways and lengths)
##   BR2  from where people really stand it says so nearly wherever that is true (or it saves nothing). From a place set into a table or
##        a wall, half of those asked here, the tried move is first pushed out: there it leaves the answer to the full look
##   BR3  where InnBubble._over_somebody sees nobody, there is nobody under his feet to slide off
##   BR4  the elbow's place in a swing (RigPoseKit._wrist_pole) is, bit for bit, the one the full look round its circle gives
##   BR5  ... and is found in less than half its time
## That a whole fight goes the same with it as without is held by tools/perf/inn_fight.gd (its PLACES, with old=1 and without).
## `--planted`: the held-in body made a hand wider than he is: BR1 must fail.
##   godot --headless --fixed-fps 60 --path game --script res://tests/world/test_brawl_cost.gd [-- --planted]

const S := 1.0 / 16.0

var fails := 0
var bubble: Object
var me: RigActor


func ok(id: String, good: bool, t: String) -> void:
	print("[%s] %s %s" % ["PASS" if good else "FAIL", id, t])
	fails += int(not good)


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("--planted"):
		RigActor.barred_in = -0.12
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _inn() -> Node:
	seed(7)
	var inn: Node = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	inn.set(&"saves_root", OS.get_user_data_dir().path_join("brawl_cost_saves"))
	inn.set(&"auto_save_timer_enabled", false)
	root.add_child(inn)
	for i in 3600:
		await process_frame
		bubble = inn.get(&"bubble")
		if bubble != null and inn.get(&"pc") != null and (bubble.get(&"npcs") as Dictionary).values().any(func(n: Object) -> bool: return n.call(&"is_present")) and (bubble.get(&"_to_place") as Dictionary).is_empty():
			break
	me = (inn.get(&"pc") as PlayerController).actor
	for i in 120:
		await physics_frame
	return inn


## Every height tried as RigActor._step_up tries them for one of the house: true when none lets him by.
func _in_vain(a: RigActor, from: Transform3D, step: Vector3, reach: int) -> bool:
	for h in range(1, reach + 1):
		var up := Vector3(0, h * S, 0)
		if a.test_move(from, up):
			return true
		if not a.test_move(Transform3D(from.basis, from.origin + up), step):
			return false
	return true


## RigPoseKit._wrist_pole as it was: all 72 places on the circle, each asked for the arm's depth and the face.
static func _all_places(dir: Vector3, side_axis: Vector3, hand: Basis, a: float, d: float, sh: Vector3, wrist: Vector3) -> Vector3:
	var radial := side_axis.cross(dir).normalized()      # where the authored elbow leaves the line
	var reach_out := RigPoseKit.UPPER * sin(a)
	if reach_out < 1e-4:
		return side_axis
	var along := RigPoseKit.UPPER * cos(a) - d                       # the elbow's place along the line, from the wrist
	var ortho := dir.cross(radial)
	if RigPoseKit.wrist_excess(hand, (dir * along + radial * reach_out) / RigPoseKit.LOWER) <= 0.0:
		return side_axis
	# The elbow may not be swung into the chest to save the wrist (test_arm_clear): a place is allowed only if the arm
	# lies no deeper in the torso than at the authored place, or than the gate's line limit.
	var room := maxf(RigPoseKit._arm_depth(sh, wrist, wrist + (dir * along + radial * reach_out)), RigPoseKit.ARM_DEPTH)
	var lat := absf((wrist + dir * along + radial * reach_out).x) - RigPoseKit.ELBOW_IN   # the elbow may come no nearer the midline
	var face := RigPoseKit._before_face(wrist + dir * along + radial * reach_out, wrist)      # nor the forearm further before the face
	var best_phi := 0.0
	var best_cost := INF
	var allowed := INF
	var allowed_phi := 0.0
	for i in 72:
		var phi := (float(i) - 36.0) * PI / 36.0
		var off := (radial * cos(phi) + ortho * sin(phi)) * reach_out
		var f := (dir * along + off) / RigPoseKit.LOWER
		var deep := maxf(0.0, RigPoseKit._arm_depth(sh, wrist, wrist + dir * along + off) - room) + RigPoseKit._medial(wrist + dir * along + off, lat) \
				+ maxf(0.0, RigPoseKit._before_face(wrist + dir * along + off, wrist) - face)
		var c := RigPoseKit.wrist_excess(hand, f) + deep
		if c < best_cost:
			best_cost = c
			best_phi = phi
		if c <= 0.0 and absf(phi) < allowed:
			allowed = absf(phi)
			allowed_phi = phi
	var phi := best_phi
	if allowed < INF:
		# Back toward the authored place as far as the limits let it go (bisection on the step to the next sample).
		var lo := allowed_phi
		var hi := allowed_phi - signf(allowed_phi) * PI / 36.0
		for k in 6:
			var mid := (lo + hi) * 0.5
			var om := (radial * cos(mid) + ortho * sin(mid)) * reach_out
			var fm := (dir * along + om) / RigPoseKit.LOWER
			if RigPoseKit.wrist_excess(hand, fm) <= 0.0 and RigPoseKit._arm_depth(sh, wrist, wrist + dir * along + om) <= room and RigPoseKit._medial(wrist + dir * along + om, lat) <= 0.0 \
					and RigPoseKit._before_face(wrist + dir * along + om, wrist) <= face:
				lo = mid
			else:
				hi = mid
		phi = lo
	var best := radial * cos(phi) + ortho * sin(phi)
	return dir.cross(best).normalized()


func _elbows() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var arms: Array = []
	for i in 6000:
		# hands about the body as blows take them: before the chest, over the head, out to a side; the wrist any way round
		var sh := Vector3(RigPoseKit.SHOULDER.x * (-1.0 if i % 2 else 1.0), RigPoseKit.SHOULDER.y, RigPoseKit.SHOULDER.z) + Vector3(rng.randf(), rng.randf(), rng.randf()) * 0.5
		var to := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-0.4, 1)).normalized() * rng.randf_range(RigPoseKit.NEAREST, RigPoseKit.UPPER + RigPoseKit.LOWER - 0.01)
		var d := to.length()
		var a := acos(clampf((RigPoseKit.UPPER * RigPoseKit.UPPER + d * d - RigPoseKit.LOWER * RigPoseKit.LOWER) / (2.0 * RigPoseKit.UPPER * d), -1.0, 1.0))
		var side := to.normalized().cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 0.2), rng.randf_range(-1, 0.2)))
		if side.length_squared() < 1e-5:
			continue
		arms.append([to.normalized(), side.normalized(), Basis.from_euler(Vector3(rng.randf_range(-3, 3), rng.randf_range(-3, 3), rng.randf_range(-3, 3))), a, d, sh, sh + to])
	var other := 0
	var moved := 0
	var full := 0
	var short := 0
	for r: Array in arms:
		var t0 := Time.get_ticks_usec()
		var was := _all_places(r[0], r[1], r[2], r[3], r[4], r[5], r[6])
		var t1 := Time.get_ticks_usec()
		var now := RigPoseKit._wrist_pole(r[0], r[1], r[2], r[3], r[4], r[5], r[6])
		short += Time.get_ticks_usec() - t1
		full += t1 - t0
		other += int(var_to_bytes(was) != var_to_bytes(now))
		moved += int(was != r[1])
	ok("BR4", moved > arms.size() / 3 and other == 0, "%d arms, %d elbows moved for the wrist, %d of them to another place" % [arms.size(), moved, other])
	ok("BR5", short * 2 < full, "%.1f ms instead of %.1f for the lot" % [short / 1000.0, full / 1000.0])


func _run() -> void:
	_elbows()
	await _inn()
	var here: Array[RigActor] = [me]
	for n: RigActor in (bubble.get(&"npcs") as Dictionary).values():
		if n.call(&"is_present"):
			here.append(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# everybody is set on everybody: they press on tables, walls and each other
	for n: RigActor in here.slice(1):
		n.call(&"provoked", me)
	var asked := 0
	var barred := 0
	var vain := 0
	var stood := [0, 0]
	var wrong: Array[String] = []
	var unseen := 0
	var under := 0
	for round in 24:
		for i in 10:
			await physics_frame
		for a: RigActor in here:
			for way in 8:
				# where he stands, and where he would after a step or two that way: into the furniture as well
				var dir := Vector3(sin(TAU * way / 8.0 + rng.randf() * 0.7), 0.0, cos(TAU * way / 8.0 + rng.randf() * 0.7)).normalized()
				var from := a.global_position + dir * rng.randf_range(0.0, 0.8) * float(way % 2)
				var step := dir * (3.0 * S if way % 3 != 0 else rng.randf_range(0.19, 0.3))
				var reach := [RigActor.MAX_STEP, 6, 2][way % 3] as int
				asked += 1
				var no := _in_vain(a, Transform3D(a.global_transform.basis, from), step, reach)
				vain += int(no)
				stood[0] += int(no and way % 2 == 0)
				if bool(a.call(&"_barred", from, step, reach)):
					barred += 1
					stood[1] += int(way % 2 == 0)
					if not no:
						wrong.append("%s at %s by %s, %d high" % [a.name, from.snappedf(0.01), step.snappedf(0.01), reach])
			var kc := KinematicCollision3D.new()
			if a.test_move(a.global_transform, Vector3(0, -0.05, 0), kc) and kc.get_collider() is RigActor and a.global_position.y > (kc.get_collider() as RigActor).global_position.y + 0.6:
				under += 1
				unseen += int(not bool(bubble.call(&"_over_somebody", a)))
	# and put on heads on purpose
	for v: RigActor in here.slice(1):
		for k in 6:
			me.global_position = v.global_position + Vector3(rng.randf_range(-0.35, 0.35), v._capsule.height + rng.randf_range(-0.05, 0.04), rng.randf_range(-0.35, 0.35))
			await physics_frame
			var kc := KinematicCollision3D.new()
			if me.test_move(me.global_transform, Vector3(0, -0.05, 0), kc) and kc.get_collider() is RigActor and me.global_position.y > (kc.get_collider() as RigActor).global_position.y + 0.6:
				under += 1
				unseen += int(not bool(bubble.call(&"_over_somebody", me)))
	ok("BR1", asked > 1000 and wrong.is_empty(), "%d asked, %d barred, %d of them wrongly: %s" % [asked, barred, wrong.size(), wrong.slice(0, 4)])
	ok("BR2", stood[0] > 200 and stood[1] > stood[0] * 0.6, "%d in vain from where they stand, %d of them known beforehand (%d of %d with the places set into things)" % [stood[0], stood[1], barred, vain])
	ok("BR3", under > 0 and unseen == 0, "%d times on somebody, %d of them not seen" % [under, unseen])
	print("RESULT %d failed" % fails)
	quit(1 if fails > 0 else 0)
