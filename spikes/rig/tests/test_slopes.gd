extends SceneTree
## Which voxel terrain gradients the RELEASE PlayerController climbs (and comes down) without jumping.
## A ramp of columns rising `rise` every `run` columns (a heightfield, as RegionBuilder's terrain is),
## between a flat bottom and a flat top, walked straight up and back down in each movement mode, along
## the grid and on the diagonal. Calibrates game/tools/walkability.gd's region rule (walk_rule.gd) against
## the controller: docs/WALKABILITY.md "Region checks".
## Run: godot --headless --fixed-fps 60 --path spikes/rig --script res://tests/test_slopes.gd -- [modes=walk,sprint] [oldrule]
## Exit code = rows whose result contradicts walk_rule.gd's verdict for the same ramp (0 = the rule agrees).

const S := 1.0 / 16.0
const WalkRule := preload("res://tools/walk_rule.gd")
# [rise, run]: rise voxels every run columns
const PROFILES := [[1, 1], [1, 2], [2, 3], [3, 4], [2, 2], [3, 3], [4, 4], [4, 5], [3, 2], [4, 3], [2, 1], [5, 4], [4, 2], [3, 1], [4, 1], [5, 2], [6, 3]]
var P: PlayerController
var world: Node3D
var mat := StandardMaterial3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _rel() -> void:
	for a in [&"move_forward", &"move_back", &"sprint", &"crouch", &"jump"]:
		Input.action_release(a)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var modes: Array = [&"walk", &"sprint"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("modes="):
			modes = Array(a.substr(6).split(",")).map(func(x: String) -> StringName: return StringName(x))
	WalkRule.LEGACY = "oldrule" in OS.get_cmdline_user_args()    # proto 0.2's rule: this test fails it
	var bad := 0
	for pr: Array in PROFILES:
		for diag: bool in [false, true]:
			var res := {}
			for mode: StringName in modes:
				res[mode] = await _ramp(pr[0], pr[1], diag, mode)
			# The rule's verdict on the same heightfield, centre line bottom -> top.
			var rule := _rule_verdict(pr[0], pr[1], diag)
			var all_ok := true
			for m: StringName in res:
				all_ok = all_ok and (res[m] as Dictionary).ok
			# The rule may be stricter than the controller (it must never pass what the controller cannot).
			var contra := rule and not all_ok
			if contra:
				bad += 1
			print("SLOPE %d/%d %s: %s | rule %s%s" % [pr[0], pr[1], "diag" if diag else "grid",
					"  ".join(res.keys().map(func(m: StringName) -> String: return "%s %s (mantles %d)" % [m, "up+down" if res[m].ok else res[m].why, res[m].mantles])),
					"passable" if rule else "blocked", "  CONTRADICTS the controller" if contra else ""])
	print("SLOPES %s: %d rows where walk_rule passes a ramp the controller cannot walk" % ["PASS" if bad == 0 else "FAIL", bad])
	quit(bad)


## Heightfield of the ramp: ground top (the y of the highest solid voxel) per column.
func _h(x: int, z: int, rise: int, run: int, diag: bool) -> int:
	var t := (x + z - 60) if diag else (x - 40)      # distance along the slope from its foot
	if diag:
		t = int(floor(t / 1.4142))
	t = clampi(t, 0, 10 * run)                        # 10 rises
	return 10 + (t / run) * rise


func _rule_verdict(rise: int, run: int, diag: bool) -> bool:
	var nx := 120
	var nz := 120 if diag else 40
	var gh := PackedInt32Array()
	gh.resize(nx * nz)
	for z in nz:
		for x in nx:
			gh[z * nx + x] = _h(x, z, rise, run, diag)
	var ball := PackedByteArray()
	ball.resize(nx * nz)
	var rest := WalkRule.rest_heights(gh, nx, nz)
	var feas := WalkRule.feasible(ball, gh, rest, nx, nz)
	# Straight up the line the controller walks: every centre feasible and every step allowed.
	var a := Vector2i(15, 15) if diag else Vector2i(20, 20)
	var d := Vector2i(1, 1) if diag else Vector2i(1, 0)
	var p := a
	while p.x < 100:
		if not WalkRule.can_step(feas, rest, nx, nz, p, p + d):
			return false
		p += d
	return true


func _ramp(rise: int, run: int, diag: bool, mode: StringName) -> Dictionary:
	var nx := 120
	var nz := 120 if diag else 40
	var vol := VoxelVolume.new()
	vol.create(Vector3i(nx, 10 * rise + 50, nz))
	var pal := VoxelPalette.new(&"town")
	pal.apply_to(vol)
	var dirt: int = pal.groups[&"dirt"][0]
	for z in nz:
		for x in nx:
			vol.fill_box(Vector3i(x, 0, z), Vector3i(x, _h(x, z, rise, run, diag), z), dirt)
	world = Node3D.new()
	root.add_child(world)
	RigWorld.add_collision(world, vol.build_collision(Vector2i(0, 0), Vector2i(nx, nz), S, Vector3.ZERO))
	await physics_frame
	await physics_frame
	var a := Vector2(15.5, 15.5) if diag else Vector2(20.5, 20.0)
	var b := Vector2(100.5, 100.5) if diag else Vector2(100.5, 20.0)
	P = RigWorld.spawn_player(world, Vector3(a.x, 11.2, a.y) * S, 0.0, mat, mat)
	for i in 15:
		await physics_frame
	var air0 := P.air_steps
	var up := await _go(b, mode, 900)
	var top := 10 + 10 * rise
	up = up and P.global_position.y / S > top - 1.0
	var dn := false
	if up:
		dn = await _go(a, mode, 900)
		dn = dn and P.global_position.y / S < 12.0
	var r := {ok = up and dn, why = "stuck going up at %s" % str((P.global_position / S).round()) if not up else ("stuck coming down at %s" % str((P.global_position / S).round()) if not dn else ""), mantles = P.air_steps - air0}
	# Mantles (the controller's automatic air step against a ledge) are reported, not failed: on terrain the
	# player still gets up without pressing jump. (Built stairs are held to walking only: test_houses.)
	world.queue_free()
	P = null
	await physics_frame
	await physics_frame
	return r


func _go(q: Vector2, mode: StringName, max_frames: int) -> bool:
	Input.action_press(&"move_forward")
	if mode == &"sprint":
		Input.action_press(&"sprint")
	elif mode == &"crouch":
		Input.action_press(&"crouch")
	var best := INF
	var since := 0
	for f in max_frames:
		var v := P.global_position / S
		var d := Vector2(q.x - v.x, q.y - v.z)
		if d.length() < 2.0 and P.is_on_floor():
			_rel()
			return true
		if d.length() < best - 0.3:
			best = d.length()
			since = 0
		else:
			since += 1
		if since > 60:
			break
		P.cam_yaw = atan2(-d.x, -d.y)
		await physics_frame
	_rel()
	return false
