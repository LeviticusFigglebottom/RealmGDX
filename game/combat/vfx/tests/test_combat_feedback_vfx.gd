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
	# Near the lens (first person): no burst cube is drawn inside NEAR_CULL_M, and none is larger than one
	# voxel per NEAR_VOXEL_STEP_M of distance. From a boom's length the same spark keeps its 3-voxel cubes.
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	await process_frame
	vfx.clear_all()
	var worst_frac := 0.0
	var too_near := 0
	var drawn := 0
	for dist: float in [0.4, 1.0, 1.4, 2.0]:
		vfx.spawn_block_spark(Vector3(0, 0, -dist), Vector3.UP, false, "near%.1f" % dist)
		vfx.spawn_hit(Vector3(0.1, 0, -dist), Vector3.UP, "flesh", "nearhit%.1f" % dist)
	for i in 30:
		vfx.step(1.0 / 60.0)
		for row: Dictionary in vfx.debug_drawn_cubes():
			if row["kind"] != "burst":
				continue
			var d := (row["pos"] as Vector3).length()
			drawn += 1
			if d < CombatFeedbackVfx.NEAR_CULL_M - 0.07:      # a cube snaps to the grid: allow one voxel
				too_near += 1
			worst_frac = maxf(worst_frac, float(row["size"]) / (2.0 * maxf(d, 0.01) * tan(deg_to_rad(cam.fov) * 0.5)))
	check(drawn > 0 and too_near == 0, "sparks thrown 0.4 to 2.0 m from the lens: none of %d drawn cubes is inside the near cull" % drawn)
	check(worst_frac <= 0.065, "and the largest covers %.1f%% of the screen height (limit 6.5%%; it was 19%%)" % (worst_frac * 100.0))
	vfx.clear_all()
	vfx.spawn_block_spark(Vector3(0, 0, -4.2), Vector3.UP, false, "far")
	vfx.step(1.0 / 60.0)
	var far_max := 0.0
	for row: Dictionary in vfx.debug_drawn_cubes():
		far_max = maxf(far_max, float(row["size"]))
	check(is_equal_approx(far_max, 4.0 * CombatFeedbackVfx.VOXEL), "from 4.2 m the contact flash is still 4 voxels across (%.3f m)" % far_max)
	# A dying cube cools to ember; it never darkens to brown.
	vfx.clear_all()
	vfx.spawn_block_spark(Vector3(0, 0, -6.0), Vector3.UP, false, "cool")
	var min_red := 1.0
	for i in 26:
		vfx.step(1.0 / 60.0)
		for row: Dictionary in vfx.debug_drawn_cubes():
			min_red = minf(min_red, (row["color"] as Color).r)
	check(min_red >= 0.75, "a spark's red channel never falls under 0.75 as it dies (%.2f)" % min_red)
	# The tell is one plaque: four boxes over the head, the fill never wider than its track.
	vfx.clear_all()
	vfx.set_telegraph("plaque", Vector3(0, 0, -3.0), 0.5, false)
	vfx.step(1.0 / 60.0)
	var parts := vfx.debug_drawn_cubes()
	var base := CombatFeedbackVfx.RING_CUBES * 2
	var slab: Vector3 = parts[base]["scale"]
	var fill: Vector3 = parts[base + 2]["scale"]
	check(is_equal_approx(slab.x, 10.0 * CombatFeedbackVfx.VOXEL) and is_equal_approx(fill.x, 4.0 * CombatFeedbackVfx.VOXEL),
		"half way through a windup the plaque is 10 voxels wide and its fill 4 of 8")
	cam.free()
	vfx.free()
	await process_frame
	print("COMBAT FEEDBACK VFX: %d checks, %d failed" % [checks, fails])
	quit(fails)
