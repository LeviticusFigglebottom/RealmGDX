extends SceneTree
## CombatFeedbackVfx budgets and lifetimes (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 6.1 and 6.3). Headless.
## Run: godot --headless --path game --script res://combat/vfx/tests/test_combat_feedback_vfx.gd   (exit = failed checks)

var fails := 0
var checks := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vfx := CombatFeedbackVfx.new()
	root.add_child(vfx)
	await process_frame
	# Telegraph: lasts exactly as long as it is refreshed.
	var floor_s := CombatProfiles.telegraph_min_sec()
	var frames := 0
	var t := 0.0
	var seen_strike := false
	while t < floor_s:
		vfx.set_telegraph("enc:bandit", Vector3(2, 0, 2), t / floor_s, false)
		vfx.step(1.0 / 60.0)
		frames += 1
		t += 1.0 / 60.0
		if vfx.telegraph_cube_count() != CombatFeedbackVfx.TELEGRAPH_CUBES:
			fails += 1
	check(frames >= 24 and vfx.has_telegraph("enc:bandit"), "a 0.40 s windup shows its telegraph for all %d frames (%d cubes each frame)" % [frames, CombatFeedbackVfx.TELEGRAPH_CUBES])
	vfx.step(1.0 / 60.0)
	vfx.step(1.0 / 60.0)
	check(not vfx.has_telegraph("enc:bandit") and vfx.telegraph_cube_count() == 0, "the tell is gone the frame after the enemy stops winding up")
	for i in 5:
		vfx.set_telegraph("e%d" % i, Vector3(float(i), 0, 0), 0.5, i % 2 == 0)
	vfx.step(1.0 / 60.0)
	check(vfx.telegraph_cube_count() == 5 * CombatFeedbackVfx.TELEGRAPH_CUBES and vfx.telegraph_cube_count() <= CombatFeedbackVfx.MAX_TELEGRAPH_CUBES and vfx.telegraph_count() == 5, "five enemies winding up at once: %d cubes, cap %d" % [vfx.telegraph_cube_count(), CombatFeedbackVfx.MAX_TELEGRAPH_CUBES])
	vfx.clear_all()
	# Bursts.
	var n_block := vfx.spawn_block_spark(Vector3(0, 1, 0), Vector3.UP, false, "a")
	check(n_block == CombatFeedbackVfx.BLOCK_SPARK_CUBES + 1 and vfx.live_cube_count() == n_block, "block spark: 6 cubes and a contact flash (%d)" % n_block)
	var n_parry := vfx.spawn_parry_spark(Vector3(0, 1, 0), Vector3.UP, "a")
	check(n_parry == 7, "parry spark: 6 cubes and a contact flash (%d)" % n_parry)
	var n_hit := vfx.spawn_hit(Vector3(0, 1, 0), Vector3.UP, "flesh", "a")
	check(n_hit == 4, "hit: 3 cubes and a contact flash (%d)" % n_hit)
	check(vfx.spawn_block_spark(Vector3.ZERO, Vector3.UP, false, "a") == 0 and vfx.events_dropped == 1, "a 4th event inside a second from one source is dropped")
	check(vfx.spawn_guard_break(Vector3.ZERO, "b") == 8, "guard break: 8 cubes, the most one event may throw")
	for i in 30:
		vfx.spawn_guard_break(Vector3.ZERO, "src%d" % i)
	check(vfx.live_cube_count() <= CombatFeedbackVfx.MAX_BURST_CUBES, "30 guard breaks at once: %d live cubes, cap %d" % [vfx.live_cube_count(), CombatFeedbackVfx.MAX_BURST_CUBES])
	for i in 40:
		vfx.step(1.0 / 60.0)
	check(vfx.live_cube_count() == 0, "every cube is gone 0.67 s later")
	# Same events, same sparks (no RNG).
	var a := CombatFeedbackVfx.new()
	var b := CombatFeedbackVfx.new()
	a.spawn_parry_spark(Vector3(1, 1, 1), Vector3(0.3, 0.8, 0.1), "x")
	b.spawn_parry_spark(Vector3(1, 1, 1), Vector3(0.3, 0.8, 0.1), "x")
	a.step(0.05)
	b.step(0.05)
	var same := a._cubes.size() == b._cubes.size()
	for i in a._cubes.size():
		same = same and (a._cubes[i]["pos"] as Vector3).is_equal_approx(b._cubes[i]["pos"] as Vector3)
	check(same, "two runs of the same event throw the same cubes")
	a.free()
	b.free()
	# Hit flash on a target's meshes, restored afterwards.
	var body := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	body.add_child(mi)
	root.add_child(body)
	check(vfx.flash_target(body) == 1 and mi.material_overlay != null, "hit flash overlays the target's meshes")
	for i in 8:
		vfx.step(1.0 / 60.0)
	check(mi.material_overlay == null, "and is taken off 0.09 s later")
	check(CombatFeedbackVfx.snap(Vector3(0.07, 0.10, -0.02)).is_equal_approx(Vector3(0.0625, 0.125, 0.0)), "cubes sit on the 1/16 m grid")
	body.free()
	vfx.free()
	await process_frame
	print("COMBAT FEEDBACK VFX: %d checks, %d failed" % [checks, fails])
	quit(fails)
